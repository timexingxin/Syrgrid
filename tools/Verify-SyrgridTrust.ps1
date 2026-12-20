<#
.SYNOPSIS
    Standalone, MIT-licensed, strictly read-only release artifact, content-level PE/metadata zero-driver, host hygiene, and PresentMon A-B-A benchmark integrity verifier for Syrgrid (CoreForge Studio).

.DESCRIPTION
    Performs strictly read-only verification checks. Audited release files are parsed as bytes in memory:
    they are never extracted to disk, executed, or loaded into the CLR (zero Assembly.Load).
    Note: the embedded C# auditor below is compiled with Add-Type. On Windows PowerShell 5.1 the C# compiler
    writes its own temporary build files under %TEMP%; PowerShell 7+ compiles it in memory.
    Compatible with Windows PowerShell 5.1 (.NET Framework 4.8) and PowerShell 7+ (.NET 8+).

    Scope limits (static analysis): encrypted or packed payloads (for example an encrypted embedded WebUI pack)
    cannot be inspected and are listed as opaque resources; runtime dynamic loading (LoadLibrary/GetProcAddress,
    NativeLibrary.Load, launching external tools) is invisible to a static audit. Pair with ProcMon for runtime checks.

    Checks performed:
      1. Release Artifact & SHA256SUMS.txt Integrity (with strict path-traversal rejection),
         Honest Authenticode Status, and Fail-Closed Pro HardwareWorker Pin Cross-Check
      2. Syrgrid Lite Content-Level Zero-Driver & Zero-Injection Audit (pure in-memory PE header,
         .NET Single-File Bundle extraction, ECMA-335 ManifestResource byte scan, and P/Invoke ImplMap
         audit — cannot be bypassed by renaming files or embedded resources; zero temp files, zero CLR load)
      3. Host Machine Legacy Vulnerable-Driver Service Check (read-only; conservative path attribution)
      4. Optional PresentMon A-B-A Benchmark Proof (.proof.json) & Raw CSV SHA-256 Integrity Verification
         (unkeyed integrity digest verifying report-to-CSV consistency)

.PARAMETER ArtifactsDir
    Path to the directory containing release artifacts and SHA256SUMS.txt (defaults to "artifacts").

.PARAMETER BenchmarkProofJson
    Optional path to a .proof.json file exported by Syrgrid's CommunityBenchmarkProofBuilder.

.PARAMETER CsvPaths
    Optional list of raw PresentMon .csv file paths (or directories containing .csv files) to verify against the run digests inside -BenchmarkProofJson.

.PARAMETER JsonOutput
    Emits a structured machine-readable JSON verification report to stdout instead of console text.

.PARAMETER AllowMissingSignedManifest
    Only for releases published before v1.8.8, which shipped without release-manifest.syrgm1.
    By default a missing signed manifest fails verification, so deleting the manifest cannot skip the signature check.
#>
[CmdletBinding()]
param(
    [string]$ArtifactsDir = "artifacts",
    [string]$BenchmarkProofJson = "",
    [string[]]$CsvPaths = @(),
    [switch]$JsonOutput,
    [switch]$AllowMissingSignedManifest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch {
    # Non-interactive host without console handle
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

# ==============================================================================
# Pure In-Memory Static PE / .NET Single-File Bundle / ECMA-335 Metadata Auditor
# Zero temp files written to disk; ZERO Assembly.Load / CLR execution of audited files.
# ==============================================================================
$StaticPeAuditorSource = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Security.Cryptography.Pkcs;
using System.Security.Cryptography.X509Certificates;
using System.Text;

namespace SyrgridTrustAudit
{
    public sealed class EmbeddedResourceInfo
    {
        public string Name;
        public int ByteLength;
        public bool IsPe;
        public ushort PeSubsystem;
        public string Sha256;
        public string HeadHex;
        public string[] NativeImportDlls;
        public bool HasKernelDriverImports;
        public string ParseError;
    }

    public sealed class PeInspectionResult
    {
        public bool IsPe;
        public bool IsPe64;
        public ushort Subsystem;
        public bool IsManaged;
        public string PublicKeyToken;
        public string[] NativeImportDlls;
        public string[] NativeImportFunctions;
        public string[] PInvokeModules;
        public string[] PInvokeFunctions;
        public EmbeddedResourceInfo[] EmbeddedResources;
        public bool HasKernelDriverImports;
        public string ParseError;
    }

    public sealed class BundleEntryInfo
    {
        public string RelativePath;
        public long UncompressedSize;
        public PeInspectionResult Pe;
        public string Error;
    }

    public sealed class BundleAuditResult
    {
        public bool BundleFound;
        public uint MajorVersion;
        public uint MinorVersion;
        public int FileCount;
        public BundleEntryInfo[] Entries;
        public bool FoundCoreForgeEngine;
        public bool FoundCoreForgeHost;
        public bool HostContainsWorkerPin;
        public string Error;
    }

    public static class StaticPeAuditor
    {
        private static readonly HashSet<string> KernelDriverDlls = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "ntoskrnl.exe", "hal.dll", "ndis.sys", "fltmgr.sys", "wdfldr.sys", "wdflib.sys", "classpnp.sys", "netio.sys", "fwpkclnt.sys"
        };

        private static readonly byte[] SingleFileBundleSig = new byte[]
        {
            0x8b, 0x12, 0x02, 0xb9, 0x6a, 0x61, 0x20, 0x38,
            0x72, 0x7b, 0x93, 0x02, 0x14, 0xd7, 0xa0, 0x32,
            0x13, 0xf5, 0xb9, 0xe6, 0xef, 0xae, 0x33, 0x18,
            0xee, 0x3b, 0x2d, 0xce, 0x24, 0xb3, 0x6a, 0xae
        };

        private struct SectionHeader
        {
            public uint VirtualSize;
            public uint VirtualAddress;
            public uint SizeOfRawData;
            public uint PointerToRawData;
        }

        // Inflates a bundle entry without letting the output grow past the size the bundle header declares
        // (a crafted entry could otherwise expand far beyond its declared size and exhaust memory).
        private static byte[] InflateBounded(byte[] src, int offset, int count, long expectedSize)
        {
            if (expectedSize < 0 || expectedSize > int.MaxValue) throw new InvalidDataException("Declared bundle entry size out of range");
            using (var cmp = new MemoryStream(src, offset, count, false))
            using (var def = new DeflateStream(cmp, CompressionMode.Decompress))
            using (var outMs = new MemoryStream((int)expectedSize))
            {
                var buf = new byte[81920];
                long total = 0;
                int read;
                while ((read = def.Read(buf, 0, buf.Length)) > 0)
                {
                    total += read;
                    if (total > expectedSize) throw new InvalidDataException("Compressed bundle entry inflates beyond its declared size (fail-closed)");
                    outMs.Write(buf, 0, read);
                }
                if (total != expectedSize) throw new InvalidDataException("Compressed bundle entry inflated size differs from its declared size (fail-closed)");
                return outMs.ToArray();
            }
        }

        private static string ComputeSha256Hex(byte[] data, int offset, int count)
        {
            using (var sha = SHA256.Create())
            {
                var hash = sha.ComputeHash(data, offset, count);
                var sb = new StringBuilder(64);
                for (int i = 0; i < hash.Length; i++) sb.Append(hash[i].ToString("x2"));
                return sb.ToString();
            }
        }

        private static ushort ReadU16(byte[] b, int off)
        {
            if (off < 0 || off + 2 > b.Length) return 0;
            return (ushort)(b[off] | (b[off + 1] << 8));
        }

        private static uint ReadU32(byte[] b, int off)
        {
            if (off < 0 || off + 4 > b.Length) return 0;
            return (uint)(b[off] | (b[off + 1] << 8) | (b[off + 2] << 16) | (b[off + 3] << 24));
        }

        private static ulong ReadU64(byte[] b, int off)
        {
            if (off < 0 || off + 8 > b.Length) return 0;
            uint lo = ReadU32(b, off);
            uint hi = ReadU32(b, off + 4);
            return ((ulong)hi << 32) | lo;
        }

        private static int RvaToOffset(uint rva, SectionHeader[] sections)
        {
            if (rva == 0) return -1;
            for (int i = 0; i < sections.Length; i++)
            {
                uint rawSize = sections[i].SizeOfRawData;
                if (rawSize > 0 && rva >= sections[i].VirtualAddress && rva < sections[i].VirtualAddress + rawSize)
                {
                    long off = (long)sections[i].PointerToRawData + (rva - sections[i].VirtualAddress);
                    if (off >= 0 && off <= int.MaxValue) return (int)off;
                }
            }
            return -1;
        }

        private static string ComputePublicKeyTokenHex(byte[] blob, int offset, int length)
        {
            if (blob == null || offset < 0 || length <= 0 || offset + length > blob.Length) return "";
            using (var sha1 = SHA1.Create())
            {
                var hash = sha1.ComputeHash(blob, offset, length);
                if (hash.Length < 8) return "";
                var sb = new StringBuilder(16);
                for (int i = hash.Length - 1; i >= hash.Length - 8; i--)
                    sb.Append(hash[i].ToString("x2"));
                return sb.ToString();
            }
        }

        private static int ReadCompressedUInt(byte[] b, ref int pos, int maxEnd)
        {
            if (pos >= maxEnd || pos >= b.Length) return -1;
            byte first = b[pos++];
            if ((first & 0x80) == 0) return first;
            if ((first & 0xC0) == 0x80)
            {
                if (pos >= maxEnd || pos >= b.Length) return -1;
                return ((first & 0x3F) << 8) | b[pos++];
            }
            if ((first & 0xE0) == 0xC0)
            {
                if (pos + 2 >= maxEnd || pos + 2 >= b.Length) return -1;
                int v = ((first & 0x1F) << 24) | (b[pos] << 16) | (b[pos + 1] << 8) | b[pos + 2];
                pos += 3;
                return v;
            }
            return -1;
        }

        private static string ReadAsciiZ(byte[] b, int off, int maxLen)
        {
            if (off < 0 || off >= b.Length) return string.Empty;
            int end = off;
            int limit = Math.Min(b.Length, off + maxLen);
            while (end < limit && b[end] != 0) end++;
            return Encoding.ASCII.GetString(b, off, end - off);
        }

        private static string ReadUtf8Z(byte[] b, int off, int maxEnd)
        {
            if (off < 0 || off >= b.Length || off >= maxEnd) return string.Empty;
            int end = off;
            int limit = Math.Min(b.Length, maxEnd);
            while (end < limit && b[end] != 0) end++;
            return Encoding.UTF8.GetString(b, off, end - off);
        }

        public static PeInspectionResult InspectPe(byte[] data, bool inspectResources)
        {
            var result = new PeInspectionResult
            {
                PublicKeyToken = "",
                NativeImportDlls = new string[0],
                NativeImportFunctions = new string[0],
                PInvokeModules = new string[0],
                PInvokeFunctions = new string[0],
                EmbeddedResources = new EmbeddedResourceInfo[0]
            };

            if (data == null || data.Length < 64) return result;
            if (data[0] != 0x4D || data[1] != 0x5A) return result; // MZ

            uint peOffU = ReadU32(data, 0x3C);
            if (peOffU > (uint)(data.Length - 24)) return result;
            int peOff = (int)peOffU;
            if (data[peOff] != 0x50 || data[peOff + 1] != 0x45 || data[peOff + 2] != 0 || data[peOff + 3] != 0)
                return result; // PE\0\0

            result.IsPe = true;
            try
            {
                ushort numSections = ReadU16(data, peOff + 6);
                ushort optSize = ReadU16(data, peOff + 20);
                int optOff = peOff + 24;
                if (optOff + optSize > data.Length || optSize < 0x60)
                {
                    result.ParseError = "Truncated PE optional header";
                    return result;
                }

                ushort magic = ReadU16(data, optOff);
                bool is64 = (magic == 0x20B);
                if (magic != 0x10B && magic != 0x20B)
                {
                    result.ParseError = "Unknown PE optional header magic";
                    return result;
                }
                result.IsPe64 = is64;
                result.Subsystem = ReadU16(data, optOff + 0x44);

                int ddOff = optOff + (is64 ? 0x70 : 0x60);
                uint numDd = ReadU32(data, ddOff - 4);
                if (numDd > 16) numDd = 16;

                int secOff = optOff + optSize;
                if (secOff + numSections * 40 > data.Length)
                {
                    result.ParseError = "Truncated PE section table";
                    return result;
                }
                var sections = new SectionHeader[numSections];
                for (int i = 0; i < numSections; i++)
                {
                    int s = secOff + i * 40;
                    sections[i] = new SectionHeader
                    {
                        VirtualSize = ReadU32(data, s + 8),
                        VirtualAddress = ReadU32(data, s + 12),
                        SizeOfRawData = ReadU32(data, s + 16),
                        PointerToRawData = ReadU32(data, s + 20)
                    };
                }

                // 1. Native Import Directory (DataDirectory[1])
                var importDlls = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                var importFuncs = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                if (numDd > 1 && ddOff + 16 <= optOff + optSize)
                {
                    uint impRva = ReadU32(data, ddOff + 8);
                    uint impSize = ReadU32(data, ddOff + 12);
                    int impOff = RvaToOffset(impRva, sections);
                    if (impRva != 0 && impSize >= 20 && impOff >= 0)
                    {
                        for (int pos = impOff; pos + 20 <= data.Length; pos += 20)
                        {
                            uint origFirstThunk = ReadU32(data, pos);
                            uint nameRva = ReadU32(data, pos + 12);
                            uint firstThunk = ReadU32(data, pos + 16);
                            if (origFirstThunk == 0 && nameRva == 0 && firstThunk == 0) break;

                            int nameOff = RvaToOffset(nameRva, sections);
                            string dllName = ReadAsciiZ(data, nameOff, 260);
                            if (!string.IsNullOrEmpty(dllName))
                            {
                                importDlls.Add(dllName);
                                if (KernelDriverDlls.Contains(dllName)) result.HasKernelDriverImports = true;
                            }

                            uint thunkRva = origFirstThunk != 0 ? origFirstThunk : firstThunk;
                            int thunkOff = RvaToOffset(thunkRva, sections);
                            if (thunkOff >= 0)
                            {
                                int step = is64 ? 8 : 4;
                                for (int t = thunkOff; t + step <= data.Length; t += step)
                                {
                                    ulong entry = is64 ? ReadU64(data, t) : ReadU32(data, t);
                                    if (entry == 0) break;
                                    bool isOrdinal = is64 ? ((entry & 0x8000000000000000UL) != 0) : ((entry & 0x80000000UL) != 0);
                                    if (!isOrdinal)
                                    {
                                        int hintNameOff = RvaToOffset((uint)(entry & 0x7FFFFFFFUL), sections);
                                        if (hintNameOff >= 0 && hintNameOff + 2 < data.Length)
                                        {
                                            string fn = ReadAsciiZ(data, hintNameOff + 2, 260);
                                            if (!string.IsNullOrEmpty(fn)) importFuncs.Add(fn);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                result.NativeImportDlls = ToArray(importDlls);
                result.NativeImportFunctions = ToArray(importFuncs);

                // 2. CLR Runtime Header (DataDirectory[14]) -> ECMA-335 Metadata (#~, #Strings, ModuleRef, ImplMap, ManifestResource)
                if (numDd > 14 && ddOff + 15 * 8 <= optOff + optSize)
                {
                    uint clrRva = ReadU32(data, ddOff + 14 * 8);
                    uint clrSize = ReadU32(data, ddOff + 14 * 8 + 4);
                    int clrOff = RvaToOffset(clrRva, sections);
                    if (clrRva != 0 && clrSize >= 72 && clrOff >= 0 && clrOff + 72 <= data.Length)
                    {
                        result.IsManaged = true;
                        uint mdRva = ReadU32(data, clrOff + 8);
                        uint mdSize = ReadU32(data, clrOff + 12);
                        uint resRva = ReadU32(data, clrOff + 24);
                        uint resSize = ReadU32(data, clrOff + 28);
                        int mdOff = RvaToOffset(mdRva, sections);
                        int resOff = RvaToOffset(resRva, sections);
                        if (mdOff >= 0 && mdSize > 16 && mdOff + (int)mdSize <= data.Length)
                        {
                            ParseCliMetadata(data, mdOff, (int)mdSize, resOff, (int)resSize, inspectResources, result);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                result.ParseError = ex.Message;
            }
            return result;
        }

        private static string[] ToArray(HashSet<string> set)
        {
            var arr = new string[set.Count];
            set.CopyTo(arr);
            Array.Sort(arr, StringComparer.OrdinalIgnoreCase);
            return arr;
        }

        private static int CodedIndexSize(uint[] counts, int tagBits, params int[] tables)
        {
            uint maxRows = 0;
            for (int i = 0; i < tables.Length; i++)
            {
                int t = tables[i];
                if (t >= 0 && t < counts.Length && counts[t] > maxRows) maxRows = counts[t];
            }
            return (maxRows < (1u << (16 - tagBits))) ? 2 : 4;
        }

        private static int TableIndexSize(uint[] counts, int table)
        {
            return (table >= 0 && table < counts.Length && counts[table] < 65536u) ? 2 : 4;
        }

        private static void ParseCliMetadata(byte[] data, int mdOff, int mdSize, int resOff, int resSize, bool inspectResources, PeInspectionResult result)
        {
            if (ReadU32(data, mdOff) != 0x424A5342u) return; // BSJB
            uint verLen = ReadU32(data, mdOff + 12);
            int p = mdOff + 16 + (int)verLen;
            if (p + 4 > mdOff + mdSize) return;
            p += 2; // Flags
            ushort numStreams = ReadU16(data, p);
            p += 2;

            int tablesOff = -1, tablesSize = 0;
            int stringsOff = -1, stringsSize = 0;
            int blobOff = -1, blobSize = 0;

            for (int i = 0; i < numStreams && p + 8 <= mdOff + mdSize; i++)
            {
                uint sOff = ReadU32(data, p);
                uint sSize = ReadU32(data, p + 4);
                p += 8;
                int nameStart = p;
                while (p < mdOff + mdSize && data[p] != 0) p++;
                string sName = Encoding.ASCII.GetString(data, nameStart, p - nameStart);
                p++; // null
                int pad = (p - mdOff) & 3;
                if (pad != 0) p += (4 - pad);

                if (sName == "#~" || sName == "#-")
                {
                    tablesOff = mdOff + (int)sOff;
                    tablesSize = (int)sSize;
                }
                else if (sName == "#Strings")
                {
                    stringsOff = mdOff + (int)sOff;
                    stringsSize = (int)sSize;
                }
                else if (sName == "#Blob")
                {
                    blobOff = mdOff + (int)sOff;
                    blobSize = (int)sSize;
                }
            }

            if (tablesOff < 0 || stringsOff < 0 || tablesOff + 24 > data.Length) return;

            byte heapSizes = data[tablesOff + 6];
            int strIdx = ((heapSizes & 0x01) != 0) ? 4 : 2;
            int guidIdx = ((heapSizes & 0x02) != 0) ? 4 : 2;
            int blobIdx = ((heapSizes & 0x04) != 0) ? 4 : 2;

            ulong validMask = ReadU64(data, tablesOff + 8);
            int tp = tablesOff + 24;
            uint[] counts = new uint[64];
            for (int t = 0; t < 64; t++)
            {
                if (((validMask >> t) & 1UL) != 0)
                {
                    if (tp + 4 > data.Length) return;
                    counts[t] = ReadU32(data, tp);
                    tp += 4;
                }
            }

            // Compute exact ECMA-335 row sizes for tables 0x00..0x28
            int ciTypeDefOrRef = CodedIndexSize(counts, 2, 0x02, 0x01, 0x1B);
            int ciHasConstant = CodedIndexSize(counts, 2, 0x04, 0x08, 0x17);
            int ciHasCustomAttr = CodedIndexSize(counts, 5, 0x06, 0x04, 0x01, 0x02, 0x08, 0x09, 0x0A, 0x00, 0x0E, 0x17, 0x14, 0x11, 0x1A, 0x1B, 0x20, 0x23, 0x26, 0x27, 0x28, 0x2A, 0x2C, 0x2B);
            int ciHasFieldMarshal = CodedIndexSize(counts, 1, 0x04, 0x08);
            int ciHasDeclSecurity = CodedIndexSize(counts, 2, 0x02, 0x06, 0x20);
            int ciMemberRefParent = CodedIndexSize(counts, 3, 0x02, 0x01, 0x1A, 0x06, 0x1B);
            int ciHasSemantics = CodedIndexSize(counts, 1, 0x14, 0x17);
            int ciMethodDefOrRef = CodedIndexSize(counts, 1, 0x06, 0x0A);
            int ciMemberForwarded = CodedIndexSize(counts, 1, 0x04, 0x06);
            int ciImplementation = CodedIndexSize(counts, 2, 0x26, 0x23, 0x27);
            int ciCustomAttrType = CodedIndexSize(counts, 3, 0x06, 0x0A);
            int ciResolutionScope = CodedIndexSize(counts, 2, 0x00, 0x1A, 0x23, 0x01);

            int[] rowSizes = new int[0x29];
            rowSizes[0x00] = 2 + strIdx + guidIdx * 3; // Module
            rowSizes[0x01] = ciResolutionScope + strIdx * 2; // TypeRef
            rowSizes[0x02] = 4 + strIdx * 2 + ciTypeDefOrRef + TableIndexSize(counts, 0x04) + TableIndexSize(counts, 0x06); // TypeDef
            rowSizes[0x03] = TableIndexSize(counts, 0x04); // FieldPtr
            rowSizes[0x04] = 2 + strIdx + blobIdx; // Field
            rowSizes[0x05] = TableIndexSize(counts, 0x06); // MethodPtr
            rowSizes[0x06] = 4 + 2 + 2 + strIdx + blobIdx + TableIndexSize(counts, 0x08); // MethodDef
            rowSizes[0x07] = TableIndexSize(counts, 0x08); // ParamPtr
            rowSizes[0x08] = 2 + 2 + strIdx; // Param
            rowSizes[0x09] = TableIndexSize(counts, 0x02) + ciTypeDefOrRef; // InterfaceImpl
            rowSizes[0x0A] = ciMemberRefParent + strIdx + blobIdx; // MemberRef
            rowSizes[0x0B] = 2 + ciHasConstant + blobIdx; // Constant
            rowSizes[0x0C] = ciHasCustomAttr + ciCustomAttrType + blobIdx; // CustomAttribute
            rowSizes[0x0D] = ciHasFieldMarshal + blobIdx; // FieldMarshal
            rowSizes[0x0E] = 2 + ciHasDeclSecurity + blobIdx; // DeclSecurity
            rowSizes[0x0F] = 2 + 4 + TableIndexSize(counts, 0x02); // ClassLayout
            rowSizes[0x10] = 4 + TableIndexSize(counts, 0x04); // FieldLayout
            rowSizes[0x11] = blobIdx; // StandAloneSig
            rowSizes[0x12] = TableIndexSize(counts, 0x02) + TableIndexSize(counts, 0x14); // EventMap
            rowSizes[0x13] = TableIndexSize(counts, 0x14); // EventPtr
            rowSizes[0x14] = 2 + strIdx + ciTypeDefOrRef; // Event
            rowSizes[0x15] = TableIndexSize(counts, 0x02) + TableIndexSize(counts, 0x17); // PropertyMap
            rowSizes[0x16] = TableIndexSize(counts, 0x17); // PropertyPtr
            rowSizes[0x17] = 2 + strIdx + blobIdx; // Property
            rowSizes[0x18] = 2 + TableIndexSize(counts, 0x06) + ciHasSemantics; // MethodSemantics
            rowSizes[0x19] = TableIndexSize(counts, 0x02) + ciMethodDefOrRef * 2; // MethodImpl
            rowSizes[0x1A] = strIdx; // ModuleRef
            rowSizes[0x1B] = blobIdx; // TypeSpec
            rowSizes[0x1C] = 2 + ciMemberForwarded + strIdx + TableIndexSize(counts, 0x1A); // ImplMap
            rowSizes[0x1D] = 4 + TableIndexSize(counts, 0x04); // FieldRVA
            rowSizes[0x1E] = 4 + 4; // ENCLog
            rowSizes[0x1F] = 4; // ENCMap
            rowSizes[0x20] = 4 + 2 * 4 + 4 + blobIdx + strIdx * 2; // Assembly
            rowSizes[0x21] = 4; // AssemblyProcessor
            rowSizes[0x22] = 12; // AssemblyOS
            rowSizes[0x23] = 2 * 4 + 4 + blobIdx * 2 + strIdx * 2; // AssemblyRef
            rowSizes[0x24] = 4 + TableIndexSize(counts, 0x23); // AssemblyRefProcessor
            rowSizes[0x25] = 12 + TableIndexSize(counts, 0x23); // AssemblyRefOS
            rowSizes[0x26] = 4 + strIdx + blobIdx; // File
            rowSizes[0x27] = 4 + 4 + strIdx * 2 + ciImplementation; // ExportedType
            rowSizes[0x28] = 4 + 4 + strIdx + ciImplementation; // ManifestResource

            int[] tableStart = new int[0x29];
            int cur = tp;
            for (int t = 0; t <= 0x28; t++)
            {
                tableStart[t] = cur;
                if (counts[t] > 0)
                {
                    long advance = (long)counts[t] * rowSizes[t];
                    if (cur + advance > tablesOff + tablesSize || cur + advance > data.Length) return;
                    cur += (int)advance;
                }
            }

            int stringsEnd = Math.Min(data.Length, stringsOff + stringsSize);
            Func<int, string> readStr = (int rowPos) =>
            {
                uint idx = (strIdx == 4) ? ReadU32(data, rowPos) : ReadU16(data, rowPos);
                if (idx == 0) return string.Empty;
                return ReadUtf8Z(data, stringsOff + (int)idx, stringsEnd);
            };

            // Read Assembly (0x20) PublicKeyToken from #Blob heap
            if (counts[0x20] >= 1 && blobOff >= 0 && blobSize > 0)
            {
                int asmRow = tableStart[0x20];
                uint pkIdx = (blobIdx == 4) ? ReadU32(data, asmRow + 16) : ReadU16(data, asmRow + 16);
                if (pkIdx > 0 && pkIdx < (uint)blobSize)
                {
                    int bPos = blobOff + (int)pkIdx;
                    int blobEnd = Math.Min(data.Length, blobOff + blobSize);
                    int pkLen = ReadCompressedUInt(data, ref bPos, blobEnd);
                    if (pkLen > 0 && bPos + pkLen <= blobEnd)
                    {
                        result.PublicKeyToken = ComputePublicKeyTokenHex(data, bPos, pkLen);
                    }
                }
            }

            // Read ModuleRef (0x1A) names (1-based)
            string[] moduleRefs = new string[counts[0x1A] + 1];
            for (uint i = 1; i <= counts[0x1A]; i++)
            {
                int rp = tableStart[0x1A] + (int)((i - 1) * rowSizes[0x1A]);
                moduleRefs[i] = readStr(rp);
            }

            // Read ImplMap (0x1C) P/Invoke declarations
            var pModules = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var pFuncs = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            int modRefIdxSize = TableIndexSize(counts, 0x1A);
            for (uint i = 0; i < counts[0x1C]; i++)
            {
                int rp = tableStart[0x1C] + (int)(i * rowSizes[0x1C]);
                string fnName = readStr(rp + 2 + ciMemberForwarded);
                int modOff = rp + 2 + ciMemberForwarded + strIdx;
                uint modIdx = (modRefIdxSize == 4) ? ReadU32(data, modOff) : ReadU16(data, modOff);
                string modName = (modIdx >= 1 && modIdx < moduleRefs.Length) ? (moduleRefs[modIdx] ?? "") : "";
                if (!string.IsNullOrEmpty(modName)) pModules.Add(modName);
                if (!string.IsNullOrEmpty(fnName)) pFuncs.Add(fnName);
            }
            result.PInvokeModules = ToArray(pModules);
            result.PInvokeFunctions = ToArray(pFuncs);

            // Read ManifestResource (0x28)
            var resList = new List<EmbeddedResourceInfo>();
            for (uint i = 0; i < counts[0x28]; i++)
            {
                int rp = tableStart[0x28] + (int)(i * rowSizes[0x28]);
                uint offset = ReadU32(data, rp);
                string rName = readStr(rp + 8);
                uint impl = (ciImplementation == 4) ? ReadU32(data, rp + 8 + strIdx) : ReadU16(data, rp + 8 + strIdx);

                var info = new EmbeddedResourceInfo
                {
                    Name = rName,
                    ByteLength = 0,
                    IsPe = false,
                    PeSubsystem = 0,
                    Sha256 = "",
                    HeadHex = "",
                    NativeImportDlls = new string[0],
                    HasKernelDriverImports = false
                };

                if (impl == 0 && resOff >= 0 && resSize > 4 && (long)offset + 4 <= resSize)
                {
                    int blobStart = resOff + (int)offset;
                    if (blobStart >= 0 && blobStart + 4 <= data.Length)
                    {
                        uint len = ReadU32(data, blobStart);
                        int contentStart = blobStart + 4;
                        if (len <= (uint)(data.Length - contentStart))
                        {
                            info.ByteLength = (int)len;
                            if (inspectResources && len > 0)
                            {
                                info.Sha256 = ComputeSha256Hex(data, contentStart, (int)len);
                                var head = new StringBuilder(8);
                                for (int h = 0; h < 4 && h < (int)len; h++) head.Append(data[contentStart + h].ToString("x2"));
                                info.HeadHex = head.ToString();
                                if (len >= 64 && data[contentStart] == 0x4D && data[contentStart + 1] == 0x5A)
                                {
                                    byte[] sub = new byte[len];
                                    Buffer.BlockCopy(data, contentStart, sub, 0, (int)len);
                                    var subPe = InspectPe(sub, false);
                                    info.IsPe = subPe.IsPe;
                                    info.PeSubsystem = subPe.Subsystem;
                                    info.NativeImportDlls = subPe.NativeImportDlls;
                                    info.HasKernelDriverImports = subPe.HasKernelDriverImports;
                                    info.ParseError = subPe.ParseError;
                                }
                            }
                        }
                    }
                }
                resList.Add(info);
            }
            result.EmbeddedResources = resList.ToArray();
        }

        private static bool ContainsAsciiOrUtf16Marker(byte[] buf, string asciiText)
        {
            if (buf == null || string.IsNullOrEmpty(asciiText)) return false;
            byte[] utf8 = Encoding.ASCII.GetBytes(asciiText);
            if (IndexOfBytes(buf, utf8) >= 0) return true;
            byte[] utf16 = Encoding.Unicode.GetBytes(asciiText);
            if (IndexOfBytes(buf, utf16) >= 0) return true;
            return false;
        }

        private static int IndexOfBytes(byte[] haystack, byte[] needle)
        {
            if (needle.Length == 0 || haystack.Length < needle.Length) return -1;
            int limit = haystack.Length - needle.Length;
            byte first = needle[0];
            for (int i = 0; i <= limit; i++)
            {
                if (haystack[i] != first) continue;
                bool ok = true;
                for (int j = 1; j < needle.Length; j++)
                {
                    if (haystack[i + j] != needle[j]) { ok = false; break; }
                }
                if (ok) return i;
            }
            return -1;
        }

        public static BundleAuditResult AuditSingleFileBundle(byte[] exeBytes, string expectedWorkerPinHex)
        {
            var res = new BundleAuditResult { Entries = new BundleEntryInfo[0] };
            if (exeBytes == null || exeBytes.Length < 64)
            {
                res.Error = "Executable buffer too small";
                return res;
            }

            long bundleOffset = -1;
            int sigIdx = IndexOfBytes(exeBytes, SingleFileBundleSig);
            if (sigIdx >= 8)
            {
                long cand = BitConverter.ToInt64(exeBytes, sigIdx - 8);
                if (cand > 0 && cand < exeBytes.Length - 20) bundleOffset = cand;
            }

            if (bundleOffset <= 0)
            {
                res.BundleFound = false;
                res.Error = "Single-file bundle signature not found";
                return res;
            }

            res.BundleFound = true;
            var entries = new List<BundleEntryInfo>();
            string pinLower = string.IsNullOrEmpty(expectedWorkerPinHex) ? "" : expectedWorkerPinHex.Trim().ToLowerInvariant();
            string pinUpper = string.IsNullOrEmpty(expectedWorkerPinHex) ? "" : expectedWorkerPinHex.Trim().ToUpperInvariant();

            try
            {
            using (var ms = new MemoryStream(exeBytes, false))
            using (var br = new BinaryReader(ms, Encoding.UTF8, true))
            {
                ms.Position = bundleOffset;
                res.MajorVersion = br.ReadUInt32();
                res.MinorVersion = br.ReadUInt32();
                res.FileCount = br.ReadInt32();
                br.ReadString(); // bundle ID
                if (res.MajorVersion >= 2)
                {
                    br.ReadInt64();
                    br.ReadInt64();
                    br.ReadInt64();
                    br.ReadInt64();
                    br.ReadUInt64();
                }

                for (int i = 0; i < res.FileCount; i++)
                {
                    long offset = br.ReadInt64();
                    long size = br.ReadInt64();
                    long compressedSize = (res.MajorVersion >= 6) ? br.ReadInt64() : 0L;
                    br.ReadByte(); // type
                    string relPath = br.ReadString();
                    string leaf = Path.GetFileName(relPath);

                    var entryInfo = new BundleEntryInfo
                    {
                        RelativePath = relPath,
                        UncompressedSize = size
                    };

                    if (string.Equals(leaf, "CoreForge.Engine.dll", StringComparison.OrdinalIgnoreCase))
                        res.FoundCoreForgeEngine = true;
                    if (string.Equals(leaf, "CoreForge.Host.dll", StringComparison.OrdinalIgnoreCase))
                        res.FoundCoreForgeHost = true;

                    try
                    {
                        if (size > 128L * 1024L * 1024L || size < 0 || offset < 0)
                        {
                            entryInfo.Error = "Bundle entry size or offset out of safe audit bounds (max 128 MB, fail-closed)";
                        }
                        else if (size > 0)
                        {
                            byte[] raw = null;
                            if (compressedSize > 0)
                            {
                                if (offset + compressedSize <= exeBytes.Length)
                                {
                                    raw = InflateBounded(exeBytes, (int)offset, (int)compressedSize, size);
                                }
                                else
                                {
                                    entryInfo.Error = "Truncated compressed bundle entry";
                                }
                            }
                            else if (offset + size <= exeBytes.Length)
                            {
                                raw = new byte[size];
                                Buffer.BlockCopy(exeBytes, (int)offset, raw, 0, (int)size);
                            }
                            else
                            {
                                entryInfo.Error = "Truncated uncompressed bundle entry";
                            }

                            if (raw != null)
                            {
                                // Inspect embedded resources on EVERY bundle PE regardless of assembly filename (prevents rename bypass)
                                entryInfo.Pe = InspectPe(raw, true);

                                if (!string.IsNullOrEmpty(pinLower) &&
                                    (string.Equals(leaf, "CoreForge.Host.dll", StringComparison.OrdinalIgnoreCase) ||
                                     string.Equals(leaf, "CoreForge.Engine.dll", StringComparison.OrdinalIgnoreCase)))
                                {
                                    if (ContainsAsciiOrUtf16Marker(raw, pinLower) || ContainsAsciiOrUtf16Marker(raw, pinUpper))
                                        res.HostContainsWorkerPin = true;
                                }
                            }
                        }
                    }
                    catch (Exception ex)
                    {
                        entryInfo.Error = ex.Message;
                    }

                    entries.Add(entryInfo);
                }
            }
            }
            catch (Exception ex)
            {
                // A truncated or malformed bundle header is reported as a structured failure instead of aborting the whole run
                res.Error = "Malformed single-file bundle header or manifest (fail-closed): " + ex.Message;
            }

            res.Entries = entries.ToArray();
            return res;
        }

        public static byte[] ExtractEmbeddedResourceFromBundle(byte[] exeBytes, string assemblyLeafName, string resourceNameSuffix)
        {
            if (exeBytes == null || exeBytes.Length < 64) return null;
            int sigIdx = IndexOfBytes(exeBytes, SingleFileBundleSig);
            if (sigIdx < 8) return null;
            long bundleOffset = BitConverter.ToInt64(exeBytes, sigIdx - 8);
            if (bundleOffset <= 0 || bundleOffset >= exeBytes.Length - 20) return null;

            var candidateAsms = new List<byte[]>();
            try
            {
            using (var ms = new MemoryStream(exeBytes, false))
            using (var br = new BinaryReader(ms, Encoding.UTF8, true))
            {
                ms.Position = bundleOffset;
                uint major = br.ReadUInt32();
                br.ReadUInt32();
                int count = br.ReadInt32();
                br.ReadString();
                if (major >= 2)
                {
                    br.ReadInt64(); br.ReadInt64(); br.ReadInt64(); br.ReadInt64(); br.ReadUInt64();
                }

                for (int i = 0; i < count; i++)
                {
                    long offset = br.ReadInt64();
                    long size = br.ReadInt64();
                    long compressedSize = (major >= 6) ? br.ReadInt64() : 0L;
                    br.ReadByte();
                    string relPath = br.ReadString();
                    string leaf = Path.GetFileName(relPath);
                    bool nameMatch = string.IsNullOrEmpty(assemblyLeafName)
                        ? (leaf.EndsWith(".dll", StringComparison.OrdinalIgnoreCase) && size >= 1024L * 1024L)
                        : string.Equals(leaf, assemblyLeafName, StringComparison.OrdinalIgnoreCase);
                    if (!nameMatch) continue;
                    if (size <= 0 || size > 320L * 1024L * 1024L || offset < 0) continue;
                    byte[] asmBytes = null;
                    if (compressedSize > 0)
                    {
                        if (offset + compressedSize > exeBytes.Length) continue;
                        asmBytes = InflateBounded(exeBytes, (int)offset, (int)compressedSize, size);
                    }
                    else
                    {
                        if (offset + size > exeBytes.Length) continue;
                        asmBytes = new byte[size];
                        Buffer.BlockCopy(exeBytes, (int)offset, asmBytes, 0, (int)size);
                    }
                    if (asmBytes != null) candidateAsms.Add(asmBytes);
                }
            }
            }
            catch (Exception)
            {
                // Malformed bundle: caller treats a null result as a fail-closed "payload missing" failure
                return null;
            }

            foreach (var asmBytes in candidateAsms)
            {
                byte[] found = null;
                try { found = TryExtractManagedResource(asmBytes, resourceNameSuffix); }
                catch (Exception) { found = null; }
                if (found != null) return found;
            }
            return null;
        }

        private static byte[] TryExtractManagedResource(byte[] asmBytes, string resourceNameSuffix)
        {
            if (asmBytes == null || asmBytes.Length < 64) return null;
            if (asmBytes[0] != 0x4D || asmBytes[1] != 0x5A) return null;
            uint peOffU = ReadU32(asmBytes, 0x3C);
            if (peOffU > (uint)(asmBytes.Length - 24)) return null;
            int peOff = (int)peOffU;
            if (asmBytes[peOff] != 0x50 || asmBytes[peOff + 1] != 0x45 || asmBytes[peOff + 2] != 0 || asmBytes[peOff + 3] != 0) return null;

            ushort numSections = ReadU16(asmBytes, peOff + 6);
            ushort optSize = ReadU16(asmBytes, peOff + 20);
            int optOff = peOff + 24;
            ushort magic = ReadU16(asmBytes, optOff);
            bool is64 = (magic == 0x20B);
            int ddOff = optOff + (is64 ? 0x70 : 0x60);
            int secOff = optOff + optSize;
            var sections = new SectionHeader[numSections];
            for (int i = 0; i < numSections; i++)
            {
                int s = secOff + i * 40;
                sections[i] = new SectionHeader
                {
                    VirtualSize = ReadU32(asmBytes, s + 8),
                    VirtualAddress = ReadU32(asmBytes, s + 12),
                    SizeOfRawData = ReadU32(asmBytes, s + 16),
                    PointerToRawData = ReadU32(asmBytes, s + 20)
                };
            }

            uint clrRva = ReadU32(asmBytes, ddOff + 14 * 8);
            int clrOff = RvaToOffset(clrRva, sections);
            if (clrOff < 0 || clrOff + 72 > asmBytes.Length) return null;
            uint mdRva = ReadU32(asmBytes, clrOff + 8);
            uint mdSize = ReadU32(asmBytes, clrOff + 12);
            uint resRva = ReadU32(asmBytes, clrOff + 24);
            uint resSize = ReadU32(asmBytes, clrOff + 28);
            int mdOff = RvaToOffset(mdRva, sections);
            int resOff = RvaToOffset(resRva, sections);
            if (mdOff < 0 || resOff < 0 || resSize < 4) return null;
            if (ReadU32(asmBytes, mdOff) != 0x424A5342u) return null;

            uint verLen = ReadU32(asmBytes, mdOff + 12);
            int p = mdOff + 16 + (int)verLen + 2;
            ushort numStreams = ReadU16(asmBytes, p);
            p += 2;
            int tablesOff = -1, tablesSize = 0, stringsOff = -1, stringsSize = 0;
            for (int i = 0; i < numStreams && p + 8 <= mdOff + (int)mdSize; i++)
            {
                uint sOff = ReadU32(asmBytes, p);
                uint sSize = ReadU32(asmBytes, p + 4);
                p += 8;
                int nameStart = p;
                while (p < mdOff + (int)mdSize && asmBytes[p] != 0) p++;
                string sName = Encoding.ASCII.GetString(asmBytes, nameStart, p - nameStart);
                p++;
                int pad = (p - mdOff) & 3;
                if (pad != 0) p += (4 - pad);
                if (sName == "#~" || sName == "#-") { tablesOff = mdOff + (int)sOff; tablesSize = (int)sSize; }
                else if (sName == "#Strings") { stringsOff = mdOff + (int)sOff; stringsSize = (int)sSize; }
            }
            if (tablesOff < 0 || stringsOff < 0) return null;

            byte heapSizes = asmBytes[tablesOff + 6];
            int strIdx = ((heapSizes & 0x01) != 0) ? 4 : 2;
            int guidIdx = ((heapSizes & 0x02) != 0) ? 4 : 2;
            int blobIdx = ((heapSizes & 0x04) != 0) ? 4 : 2;
            ulong validMask = ReadU64(asmBytes, tablesOff + 8);
            int tp = tablesOff + 24;
            uint[] counts = new uint[64];
            for (int t = 0; t < 64; t++)
            {
                if (((validMask >> t) & 1UL) != 0) { counts[t] = ReadU32(asmBytes, tp); tp += 4; }
            }

            int ciTypeDefOrRef = CodedIndexSize(counts, 2, 0x02, 0x01, 0x1B);
            int ciHasConstant = CodedIndexSize(counts, 2, 0x04, 0x08, 0x17);
            int ciHasCustomAttr = CodedIndexSize(counts, 5, 0x06, 0x04, 0x01, 0x02, 0x08, 0x09, 0x0A, 0x00, 0x0E, 0x17, 0x14, 0x11, 0x1A, 0x1B, 0x20, 0x23, 0x26, 0x27, 0x28, 0x2A, 0x2C, 0x2B);
            int ciHasFieldMarshal = CodedIndexSize(counts, 1, 0x04, 0x08);
            int ciHasDeclSecurity = CodedIndexSize(counts, 2, 0x02, 0x06, 0x20);
            int ciMemberRefParent = CodedIndexSize(counts, 3, 0x02, 0x01, 0x1A, 0x06, 0x1B);
            int ciHasSemantics = CodedIndexSize(counts, 1, 0x14, 0x17);
            int ciMethodDefOrRef = CodedIndexSize(counts, 1, 0x06, 0x0A);
            int ciMemberForwarded = CodedIndexSize(counts, 1, 0x04, 0x06);
            int ciImplementation = CodedIndexSize(counts, 2, 0x26, 0x23, 0x27);
            int ciCustomAttrType = CodedIndexSize(counts, 3, 0x06, 0x0A);
            int ciResolutionScope = CodedIndexSize(counts, 2, 0x00, 0x1A, 0x23, 0x01);

            int[] rowSizes = new int[0x29];
            rowSizes[0x00] = 2 + strIdx + guidIdx * 3;
            rowSizes[0x01] = ciResolutionScope + strIdx * 2;
            rowSizes[0x02] = 4 + strIdx * 2 + ciTypeDefOrRef + TableIndexSize(counts, 0x04) + TableIndexSize(counts, 0x06);
            rowSizes[0x03] = TableIndexSize(counts, 0x04);
            rowSizes[0x04] = 2 + strIdx + blobIdx;
            rowSizes[0x05] = TableIndexSize(counts, 0x06);
            rowSizes[0x06] = 4 + 2 + 2 + strIdx + blobIdx + TableIndexSize(counts, 0x08);
            rowSizes[0x07] = TableIndexSize(counts, 0x08);
            rowSizes[0x08] = 2 + 2 + strIdx;
            rowSizes[0x09] = TableIndexSize(counts, 0x02) + ciTypeDefOrRef;
            rowSizes[0x0A] = ciMemberRefParent + strIdx + blobIdx;
            rowSizes[0x0B] = 2 + ciHasConstant + blobIdx;
            rowSizes[0x0C] = ciHasCustomAttr + ciCustomAttrType + blobIdx;
            rowSizes[0x0D] = ciHasFieldMarshal + blobIdx;
            rowSizes[0x0E] = 2 + ciHasDeclSecurity + blobIdx;
            rowSizes[0x0F] = 2 + 4 + TableIndexSize(counts, 0x02);
            rowSizes[0x10] = 4 + TableIndexSize(counts, 0x04);
            rowSizes[0x11] = blobIdx;
            rowSizes[0x12] = TableIndexSize(counts, 0x02) + TableIndexSize(counts, 0x14);
            rowSizes[0x13] = TableIndexSize(counts, 0x14);
            rowSizes[0x14] = 2 + strIdx + ciTypeDefOrRef;
            rowSizes[0x15] = TableIndexSize(counts, 0x02) + TableIndexSize(counts, 0x17);
            rowSizes[0x16] = TableIndexSize(counts, 0x17);
            rowSizes[0x17] = 2 + strIdx + blobIdx;
            rowSizes[0x18] = 2 + TableIndexSize(counts, 0x06) + ciHasSemantics;
            rowSizes[0x19] = TableIndexSize(counts, 0x02) + ciMethodDefOrRef * 2;
            rowSizes[0x1A] = strIdx;
            rowSizes[0x1B] = blobIdx;
            rowSizes[0x1C] = 2 + ciMemberForwarded + strIdx + TableIndexSize(counts, 0x1A);
            rowSizes[0x1D] = 4 + TableIndexSize(counts, 0x04);
            rowSizes[0x1E] = 4 + 4;
            rowSizes[0x1F] = 4;
            rowSizes[0x20] = 4 + 2 * 4 + 4 + blobIdx + strIdx * 2;
            rowSizes[0x21] = 4;
            rowSizes[0x22] = 12;
            rowSizes[0x23] = 2 * 4 + 4 + blobIdx * 2 + strIdx * 2;
            rowSizes[0x24] = 4 + TableIndexSize(counts, 0x23);
            rowSizes[0x25] = 12 + TableIndexSize(counts, 0x23);
            rowSizes[0x26] = 4 + strIdx + blobIdx;
            rowSizes[0x27] = 4 + 4 + strIdx * 2 + ciImplementation;
            rowSizes[0x28] = 4 + 4 + strIdx + ciImplementation;

            int cur = tp;
            for (int t = 0; t < 0x28; t++)
            {
                if (counts[t] > 0) cur += (int)((long)counts[t] * rowSizes[t]);
            }

            int stringsEnd = Math.Min(asmBytes.Length, stringsOff + stringsSize);
            for (uint i = 0; i < counts[0x28]; i++)
            {
                int rp = cur + (int)(i * rowSizes[0x28]);
                uint offset = ReadU32(asmBytes, rp);
                uint nameIdx = (strIdx == 4) ? ReadU32(asmBytes, rp + 8) : ReadU16(asmBytes, rp + 8);
                string rName = (nameIdx == 0) ? "" : ReadUtf8Z(asmBytes, stringsOff + (int)nameIdx, stringsEnd);
                uint impl = (ciImplementation == 4) ? ReadU32(asmBytes, rp + 8 + strIdx) : ReadU16(asmBytes, rp + 8 + strIdx);
                if (impl == 0 && rName.EndsWith(resourceNameSuffix, StringComparison.OrdinalIgnoreCase))
                {
                    int blobStart = resOff + (int)offset;
                    if (blobStart >= 0 && blobStart + 4 <= asmBytes.Length)
                    {
                        uint len = ReadU32(asmBytes, blobStart);
                        int contentStart = blobStart + 4;
                        if (len > 0 && len <= (uint)(asmBytes.Length - contentStart))
                        {
                            var outBytes = new byte[len];
                            Buffer.BlockCopy(asmBytes, contentStart, outBytes, 0, (int)len);
                            return outBytes;
                        }
                    }
                }
            }
            return null;
        }
    }

    public sealed class AuthenticodeResult
    {
        public bool HasCertificateTable;
        public bool DigestMatches;
        public bool SignatureValid;
        public bool ChainsToPinnedMicrosoftRoot;
        public bool HasCodeSigningEku;
        public bool SignerIsMicrosoft;
        public string DigestAlgorithm;
        public string SignerSubject;
        public string RootThumbprint;
        public string Error;

        public bool IsMicrosoftSigned
        {
            get
            {
                return Error == null && HasCertificateTable && DigestMatches && SignatureValid &&
                       ChainsToPinnedMicrosoftRoot && HasCodeSigningEku && SignerIsMicrosoft;
            }
        }
    }

    // Pure in-memory Authenticode verification of a PE image: recomputes the PE image digest, checks it against the
    // SpcIndirectDataContent in the embedded PKCS#7 SignedData, verifies the signer's signature, and builds the
    // certificate chain to one of two pinned Microsoft root CAs that are embedded below (no Windows trust store,
    // no disk writes, works the same on Windows PowerShell 5.1 and PowerShell 7 on any OS).
    // Revocation is not checked (offline), and certificate expiry is ignored because signed binaries stay valid
    // after their signing certificate expires (Authenticode timestamps).
    public static class AuthenticodeVerifier
    {
        // Microsoft Root Certificate Authority 2011 (SHA-1 thumbprint 8F43288AD272F3103B6FB1428485EA3014C0BCFE)
        private const string MicrosoftRoot2011B64 = "MIIF7TCCA9WgAwIBAgIQP4vItfyfspZDtWnWbELhRDANBgkqhkiG9w0BAQsFADCBiDELMAkGA1UEBhMCVVMxEzARBgNVBAgTCldhc2hpbmd0b24xEDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29mdCBDb3Jwb3JhdGlvbjEyMDAGA1UEAxMpTWljcm9zb2Z0IFJvb3QgQ2VydGlmaWNhdGUgQXV0aG9yaXR5IDIwMTEwHhcNMTEwMzIyMjIwNTI4WhcNMzYwMzIyMjIxMzA0WjCBiDELMAkGA1UEBhMCVVMxEzARBgNVBAgTCldhc2hpbmd0b24xEDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29mdCBDb3Jwb3JhdGlvbjEyMDAGA1UEAxMpTWljcm9zb2Z0IFJvb3QgQ2VydGlmaWNhdGUgQXV0aG9yaXR5IDIwMTEwggIiMA0GCSqGSIb3DQEBAQUAA4ICDwAwggIKAoICAQCygEGqNThNE3IyaCJNuLLx/9VSvGzH9dJKjDbu0cJcfoyKrq8TKG/Ac+M6ztAlqFo6be+ouFmrEyNozQwph9FvgFyPRH9dkAFSWKxRxV8qh9zc2AodwQO5e7BW6KPeZGHCnvjzfLnsDbVU/ky2ZU+I8JxImQxCCwl8MVkXeQZ4KI2JOkwDJb5xalwL54RgpJki49KvhKSn+9GY7Qyp3pSJ4Q6g3MDOmT3qCFK7VnnkH4S6Hri0xElcTzFLh93dBWcmmYDgcRGjuKVB4qRTufcyKYMME782XgSzS0NHL2vikR7TmE/dQgfI6B0S/Jmpaz6SfsjWaTr8ZL22CZ3K/QwLopt3YEsDlKQwaRLWQi3BQUzK3Kr9j1uDRprZ/LHR47PJf0h6zSTwQY9cdNCssBAgBkm3xy0hyFfj0IbzA2j70M5xwYmZSmQBbP3sMJHPQTySx+W6hh1hhMdfgzlirrSSL0fzC/hV66AfWdC7dJse0Hbm8ukG1xDo+mTeacY1logC8Ea4PyeZb8txiSk190gWAjWP1Xl8TQLPX+uKg09FcYj5qQ1OcunCnAfPSRtOBA5jUYxe2ADBVSy2xuDCZU7JNDn1nLPEfuhhbhNfFcRf2X7tHc7uROzLLoax7Dj2cO2rXBPB2Q8Nx4CyVe0096yb5MPa50c8prWPMd/FS6/r8QIDAQABo1EwTzALBgNVHQ8EBAMCAYYwDwYDVR0TAQH/BAUwAwEB/zAdBgNVHQ4EFgQUci06AjGQQ7kUBU7h6qfHMdEjiTQwEAYJKwYBBAGCNxUBBAMCAQAwDQYJKoZIhvcNAQELBQADggIBAH9yzw+3xRXbm8BJyiZb/p4T5tPw0tuXX/JLP02zrhmu7deXoKzvqTqjwkGw5biRnhOBJAPmCf0/V0A5ISRW0RAvS0CpNoZLtFNXmvvxfomPEf4YbFGq6O0JlbXlccmh6Yd1phV/yX43VF50k8XDZ8wNT2uoFwxtCJJ+i92Bqi1wIcM9BhS7vyRep4TXPw8hIr1LAAbblxzYXtTFC1yHblCk6MM4pPvLLMWSZpuFXst6bJN8gClYW1e1QGm6CHmmZGIVnYeWRbVmIyADixxzoNOieTPgUFmG2y/lAiXqcyqfABTINseSO+lOAOzYVgm5M0kS0lQLAausR7aRKX1MtHWAUgHoyoL2n8ysnI8X6i8msKtyrAv+nlEex0NVZ09Rs1fWtuzuUrc66U7h14GIvE+OdbtLqPA1qibUZ2dJsnBMO5PcHd94kIZysjik0dySTclY6ysSXNQ7roxrsIPlAT/4CTL2kzU0Iq/dNw13CYArzUgA8YyZGUcFAenRv9FO0OYoQzeZpApKCNmacXPSqs0xE2N2oTdvkjgefRI8ZjLny23h/FKJ3crWZgWalmG+oijHHKOnNlA8OqTfSm7mhzvO6/DggTedEzxSjr25HTTGHdUKaj2YKXCMiSrRq4IQSB/c9O+lxbtVGjhjhE63bK2VVOxlIhBJF7jAHscPrFRH";
        // Microsoft Root Certificate Authority 2010 (SHA-1 thumbprint 3B1EFD3A66EA28B16697394703A72CA340A05BD5)
        private const string MicrosoftRoot2010B64 = "MIIF7TCCA9WgAwIBAgIQKMw6Jb+6RKxEmptYa0M5qjANBgkqhkiG9w0BAQsFADCBiDELMAkGA1UEBhMCVVMxEzARBgNVBAgTCldhc2hpbmd0b24xEDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29mdCBDb3Jwb3JhdGlvbjEyMDAGA1UEAxMpTWljcm9zb2Z0IFJvb3QgQ2VydGlmaWNhdGUgQXV0aG9yaXR5IDIwMTAwHhcNMTAwNjIzMjE1NzI0WhcNMzUwNjIzMjIwNDAxWjCBiDELMAkGA1UEBhMCVVMxEzARBgNVBAgTCldhc2hpbmd0b24xEDAOBgNVBAcTB1JlZG1vbmQxHjAcBgNVBAoTFU1pY3Jvc29mdCBDb3Jwb3JhdGlvbjEyMDAGA1UEAxMpTWljcm9zb2Z0IFJvb3QgQ2VydGlmaWNhdGUgQXV0aG9yaXR5IDIwMTAwggIiMA0GCSqGSIb3DQEBAQUAA4ICDwAwggIKAoICAQC5CJ4o5OTsBk5QaLNBxXvrrraOr4G6IkQfZTRpTL5wQBfyFnvief2G7Q059BuorZKQHss9do9a2bWREC48BY2KbSRU5x/tVq2DtFCcFaUXdIhZIPwIxYR202jUbyh4zly481CQRP/jY1++oZoslhUE1gf+HoQh4EIxEcQoNpTPUKRinsnWq3EAslsM5pbUCiSW9f/G1bcb18u3IWKvEtyhXTfjGvsaRpjAm8DnYx8qCJMCfh5qjvKfGInkIoWisYRXQP/1DthvnO3iRTEBzRfpf7CBReOqIUAmoXKqp088AQV+7oNYsV4GY5likXiCtw2TDCRqtBvbJ+xflQQ/k0ow9ZcYs6f5GaeTMx0ByNsiUlzXJclG+aL7h1lDvptisY0thkQaRqx4YX4wCfquicRBKiJmA5E5RZzHiwyoyg0v+1LqDPdjMyOd/rAfrWfWp1ADxgRwY7UssYZaQ7f7rvluKW4hIUEmBozJw+6wwoWTobmF2eYybEtMP9Zdo+W1nXfDnMBVt3QA47g4q4OXUOGaQiQdxsCjMNEaWshSNPdz8ccYHzOteuzLQWDzI5QgwkhFrFxRxi6AwuJ3Fb2Fh+02nZaR7gC1o3Dsn+ONgGiDdrqvXXBSIhbiZvu6s8XC9z4vd6bK3sGmxkhMwzdRI9Mn17hOcJbwoUR2r3jPmuFmEwIDAQABo1EwTzALBgNVHQ8EBAMCAYYwDwYDVR0TAQH/BAUwAwEB/zAdBgNVHQ4EFgQU1fZWy4/oolxiaNE9lJBb186aGMQwEAYJKwYBBAGCNxUBBAMCAQAwDQYJKoZIhvcNAQELBQADggIBAKylloy/u66m9tdxh0MxVoj9HDJxWzW31PCR8q834hTx8wImBT4WFH8UurhP+4mysufUCcxtuVs7ZGVwZrfysVrfGgLz9VG4Z215879We+SEuSsem0CcJjT5RxiYadgc17bRv49hwmfEte9gQ44QGzZJ5CDKrafBsSdlCfjN9Vsq0IQz8+8f8vWcC1iTN6B1oN5y3mx1KmYi9YwGMFafQLkwqkB3FYLXi+zA07K9g8V3DB6urxlToE15cZ8PrzDOZ/nWLMwiQXoH8pdCGM5ZeRBV3m8Q5Ljag2ZAFgloI1uXLiaaArtXjMW4umliMoCJnqH9wJJ8eyszGYQqY8UAaGL6n0eNmXpFOqfp7e5pQrXzgZtHVhB7/HA2hBhz6u/5l02eMyPdJgu6Krc/RNyDJ/+9YVkrEbfKT9vFiwwcMa4y+Pi5Qvd/3GGadrFaBOERPWZFtxhxvskkhdbz1LpBNF0SLSW5jaYTSG1LsAd9mZMJYYF0VyaKq2nj5NnHiMwk2OxSJFwevJEU4pbe6wrant1fs1vb1ILsxiBQhyVAOvvH7s3+M+Vuw4QJVQMlOcDpNV1lMaj2v6AJzSnHszYyLtyV84PBWs+LjfbqsyH4pO0eMQ62TBGrYAukEiMiF6M2ZIKRBBLgq28ey1AFYbRA/1mGcdHVM2l8qXOKONdkDPFp";

        private static readonly string[] PinnedRootThumbprints = new string[]
        {
            "8F43288AD272F3103B6FB1428485EA3014C0BCFE",
            "3B1EFD3A66EA28B16697394703A72CA340A05BD5"
        };

        private const string SpcIndirectDataOid = "1.3.6.1.4.1.311.2.1.4";
        private const string SpcPeImageDataOid = "1.3.6.1.4.1.311.2.1.15";
        private const string CodeSigningEkuOid = "1.3.6.1.5.5.7.3.3";

        private static uint U32(byte[] b, int off)
        {
            if (off < 0 || off + 4 > b.Length) throw new InvalidDataException("Read beyond end of PE image");
            return (uint)(b[off] | (b[off + 1] << 8) | (b[off + 2] << 16) | (b[off + 3] << 24));
        }

        private static ushort U16(byte[] b, int off)
        {
            if (off < 0 || off + 2 > b.Length) throw new InvalidDataException("Read beyond end of PE image");
            return (ushort)(b[off] | (b[off + 1] << 8));
        }

        // Reads a DER tag + definite length at pos; returns the content start, and outputs the content length.
        private static int ReadDerHeader(byte[] b, int pos, int end, out int contentLength)
        {
            contentLength = -1;
            if (pos + 2 > end) throw new InvalidDataException("Truncated DER header");
            int p = pos + 1;
            int first = b[p++];
            if (first < 0x80)
            {
                contentLength = first;
            }
            else
            {
                int n = first & 0x7F;
                if (n == 0 || n > 4 || p + n > end) throw new InvalidDataException("Unsupported DER length");
                int len = 0;
                for (int i = 0; i < n; i++) len = (len << 8) + b[p++];
                if (len < 0) throw new InvalidDataException("Negative DER length");
                contentLength = len;
            }
            if (p + contentLength > end) throw new InvalidDataException("DER length exceeds buffer");
            return p;
        }

        private static string DecodeOid(byte[] b, int start, int len)
        {
            var sb = new StringBuilder();
            long value = 0;
            bool firstDone = false;
            for (int i = start; i < start + len; i++)
            {
                value = (value << 7) + (b[i] & 0x7F);
                if ((b[i] & 0x80) == 0)
                {
                    if (!firstDone)
                    {
                        long f = value < 80 ? value / 40 : 2;
                        sb.Append(f).Append('.').Append(value - f * 40);
                        firstDone = true;
                    }
                    else
                    {
                        sb.Append('.').Append(value);
                    }
                    value = 0;
                }
            }
            return sb.ToString();
        }

        private static HashAlgorithm CreateHash(string oid, out string name)
        {
            switch (oid)
            {
                case "1.3.14.3.2.26": name = "SHA1"; return SHA1.Create();
                case "2.16.840.1.101.3.4.2.1": name = "SHA256"; return SHA256.Create();
                case "2.16.840.1.101.3.4.2.2": name = "SHA384"; return SHA384.Create();
                case "2.16.840.1.101.3.4.2.3": name = "SHA512"; return SHA512.Create();
                default: name = oid; return null;
            }
        }

        // The byte[] constructor is marked obsolete on .NET 9+ but X509CertificateLoader does not exist on .NET Framework;
        // creating the instance via Activator works on both runtimes without an obsolete-API compile warning.
        private static X509Certificate2 LoadCertificate(string base64)
        {
            return (X509Certificate2)Activator.CreateInstance(typeof(X509Certificate2), new object[] { Convert.FromBase64String(base64) });
        }

        public static AuthenticodeResult Verify(byte[] pe)
        {
            var r = new AuthenticodeResult { DigestAlgorithm = "", SignerSubject = "", RootThumbprint = "" };
            try
            {
                if (pe == null || pe.Length < 64 || pe[0] != 0x4D || pe[1] != 0x5A) { r.Error = "Not a PE image"; return r; }
                int peOff = (int)U32(pe, 0x3C);
                if (peOff < 0 || peOff > pe.Length - 24 || U32(pe, peOff) != 0x00004550u) { r.Error = "Invalid PE signature"; return r; }
                ushort optSize = U16(pe, peOff + 20);
                int optOff = peOff + 24;
                ushort magic = U16(pe, optOff);
                if (magic != 0x10B && magic != 0x20B) { r.Error = "Unknown PE optional header magic"; return r; }
                int ddOff = optOff + (magic == 0x20B ? 0x70 : 0x60);
                uint numDd = U32(pe, ddOff - 4);
                int checksumOff = optOff + 64;
                int certDirOff = ddOff + 4 * 8;
                if (numDd < 5 || certDirOff + 8 > optOff + optSize) { r.Error = "No certificate table directory"; return r; }

                uint certOffU = U32(pe, certDirOff);
                uint certSizeU = U32(pe, certDirOff + 4);
                if (certOffU == 0 || certSizeU < 8) { r.Error = "No Authenticode certificate table"; return r; }
                if ((long)certOffU + certSizeU > pe.Length || certOffU < (uint)(optOff + optSize))
                {
                    r.Error = "Certificate table lies outside the PE image";
                    return r;
                }
                r.HasCertificateTable = true;
                int certOff = (int)certOffU;
                int certSize = (int)certSizeU;

                uint winCertLen = U32(pe, certOff);
                ushort revision = U16(pe, certOff + 4);
                ushort certType = U16(pe, certOff + 6);
                if (certType != 0x0002 || (revision != 0x0200 && revision != 0x0100) || winCertLen < 8 || winCertLen > (uint)certSize)
                {
                    r.Error = "Certificate table entry is not a PKCS#7 SignedData WIN_CERTIFICATE";
                    return r;
                }
                int pkcsStart = certOff + 8;
                int pkcsEnd = certOff + (int)winCertLen;
                if (pe[pkcsStart] != 0x30) { r.Error = "PKCS#7 blob is not a DER SEQUENCE"; return r; }
                int outerLen;
                int outerContent = ReadDerHeader(pe, pkcsStart, pkcsEnd, out outerLen);
                int pkcsLen = (outerContent - pkcsStart) + outerLen; // trim WIN_CERTIFICATE padding
                var pkcs7 = new byte[pkcsLen];
                Buffer.BlockCopy(pe, pkcsStart, pkcs7, 0, pkcsLen);

                var cms = new SignedCms();
                cms.Decode(pkcs7);
                if (cms.ContentInfo.ContentType.Value != SpcIndirectDataOid) { r.Error = "Signed content is not SpcIndirectDataContent"; return r; }

                // SpcIndirectDataContent ::= SEQUENCE { data SpcAttributeTypeAndOptionalValue, messageDigest DigestInfo }
                // Runtimes differ in whether ContentInfo.Content keeps the outer SEQUENCE header, so both layouts are
                // tried and the data element must carry the SPC_PE_IMAGE_DATA type OID.
                byte[] content = cms.ContentInfo.Content;
                int cEnd = content.Length;
                int cStart = 0;
                int len;
                if (cEnd > 2 && content[0] == 0x04) { cStart = ReadDerHeader(content, 0, cEnd, out len); cEnd = cStart + len; }
                string digestOid = null;
                byte[] expectedDigest = null;
                for (int layout = 0; layout < 2 && expectedDigest == null; layout++)
                {
                    try
                    {
                        int seqStart = cStart, seqEnd = cEnd;
                        if (layout == 0)
                        {
                            if (content[cStart] != 0x30) continue;
                            seqStart = ReadDerHeader(content, cStart, cEnd, out len);
                            seqEnd = seqStart + len;
                            if (seqEnd != cEnd) continue;
                        }
                        if (content[seqStart] != 0x30) continue;
                        int dataStart = ReadDerHeader(content, seqStart, seqEnd, out len);      // SpcAttributeTypeAndOptionalValue
                        int dataEnd = dataStart + len;
                        if (content[dataStart] != 0x06) continue;
                        int tLen;
                        int tStart = ReadDerHeader(content, dataStart, dataEnd, out tLen);
                        if (DecodeOid(content, tStart, tLen) != SpcPeImageDataOid) continue;
                        if (content[dataEnd] != 0x30) continue;
                        int diStart = ReadDerHeader(content, dataEnd, seqEnd, out len);          // DigestInfo
                        int diEnd = diStart + len;
                        if (content[diStart] != 0x30) continue;
                        int algStart = ReadDerHeader(content, diStart, diEnd, out len);          // AlgorithmIdentifier
                        int algEnd = algStart + len;
                        if (content[algStart] != 0x06) continue;
                        int oidLen;
                        int oidStart = ReadDerHeader(content, algStart, algEnd, out oidLen);
                        if (content[algEnd] != 0x04) continue;
                        int dLen;
                        int dStart = ReadDerHeader(content, algEnd, diEnd, out dLen);
                        digestOid = DecodeOid(content, oidStart, oidLen);
                        expectedDigest = new byte[dLen];
                        Buffer.BlockCopy(content, dStart, expectedDigest, 0, dLen);
                    }
                    catch (InvalidDataException)
                    {
                        // try the other layout
                    }
                }
                if (expectedDigest == null) { r.Error = "Malformed SpcIndirectDataContent"; return r; }

                // Authenticode PE image hash: whole file except the CheckSum field, the certificate-table directory
                // entry, and the certificate table itself.
                string algName;
                using (HashAlgorithm h = CreateHash(digestOid, out algName))
                {
                    r.DigestAlgorithm = algName;
                    if (h == null) { r.Error = "Unsupported Authenticode digest algorithm " + algName; return r; }
                    h.TransformBlock(pe, 0, checksumOff, null, 0);
                    h.TransformBlock(pe, checksumOff + 4, certDirOff - (checksumOff + 4), null, 0);
                    h.TransformBlock(pe, certDirOff + 8, certOff - (certDirOff + 8), null, 0);
                    int tail = certOff + certSize;
                    h.TransformFinalBlock(pe, tail, pe.Length - tail);
                    byte[] actual = h.Hash;
                    bool same = actual.Length == expectedDigest.Length;
                    for (int i = 0; same && i < actual.Length; i++) same = actual[i] == expectedDigest[i];
                    r.DigestMatches = same;
                }

                // Signer signature over the signed attributes (and the content's messageDigest attribute)
                if (cms.SignerInfos.Count < 1) { r.Error = "No SignerInfo"; return r; }
                try
                {
                    cms.SignerInfos[0].CheckSignature(true);
                    r.SignatureValid = true;
                }
                catch (CryptographicException ex)
                {
                    r.SignatureValid = false;
                    r.Error = "Signer signature invalid: " + ex.Message;
                    return r;
                }

                X509Certificate2 signer = cms.SignerInfos[0].Certificate;
                if (signer == null) { r.Error = "Signer certificate not present"; return r; }
                r.SignerSubject = signer.Subject;
                // One RDN per line (Format(true)), so a comma inside another attribute value cannot fake an O= match
                foreach (string rdn in signer.SubjectName.Format(true).Split(new char[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
                {
                    if (string.Equals(rdn.Trim(), "O=Microsoft Corporation", StringComparison.Ordinal)) r.SignerIsMicrosoft = true;
                }
                foreach (X509Extension ext in signer.Extensions)
                {
                    var eku = ext as X509EnhancedKeyUsageExtension;
                    if (eku == null) continue;
                    foreach (Oid o in eku.EnhancedKeyUsages)
                    {
                        if (o.Value == CodeSigningEkuOid) r.HasCodeSigningEku = true;
                    }
                }

                using (var chain = new X509Chain())
                {
                    chain.ChainPolicy.RevocationMode = X509RevocationMode.NoCheck;
                    chain.ChainPolicy.VerificationFlags = X509VerificationFlags.AllowUnknownCertificateAuthority |
                                                          X509VerificationFlags.IgnoreNotTimeValid |
                                                          X509VerificationFlags.IgnoreCtlNotTimeValid;
                    foreach (X509Certificate2 c in cms.Certificates) chain.ChainPolicy.ExtraStore.Add(c);
                    chain.ChainPolicy.ExtraStore.Add(LoadCertificate(MicrosoftRoot2011B64));
                    chain.ChainPolicy.ExtraStore.Add(LoadCertificate(MicrosoftRoot2010B64));
                    chain.Build(signer);

                    int n = chain.ChainElements.Count;
                    if (n < 2) { r.Error = "Certificate chain too short"; return r; }
                    // Every element must be cryptographically sound; only "root not in this machine's trust store",
                    // expiry, and offline revocation conditions are tolerated (the root itself is pinned below).
                    X509ChainStatusFlags tolerated = X509ChainStatusFlags.UntrustedRoot | X509ChainStatusFlags.NotTimeValid |
                                                     X509ChainStatusFlags.NotTimeNested | X509ChainStatusFlags.RevocationStatusUnknown |
                                                     X509ChainStatusFlags.OfflineRevocation | X509ChainStatusFlags.CtlNotTimeValid;
                    for (int i = 0; i < n; i++)
                    {
                        foreach (X509ChainStatus st in chain.ChainElements[i].ChainElementStatus)
                        {
                            if ((st.Status & ~tolerated) != 0)
                            {
                                r.Error = "Certificate chain error at '" + chain.ChainElements[i].Certificate.Subject + "': " + st.Status;
                                return r;
                            }
                        }
                    }
                    X509Certificate2 root = chain.ChainElements[n - 1].Certificate;
                    r.RootThumbprint = root.Thumbprint;
                    bool pinned = false;
                    foreach (string t in PinnedRootThumbprints)
                    {
                        if (string.Equals(t, root.Thumbprint, StringComparison.OrdinalIgnoreCase)) pinned = true;
                    }
                    r.ChainsToPinnedMicrosoftRoot = pinned;
                }
            }
            catch (Exception ex)
            {
                r.Error = "Authenticode verification error: " + ex.Message;
            }
            return r;
        }
    }
}
'@

if (-not ("SyrgridTrustAudit.StaticPeAuditor" -as [type])) {
    # SignedCms (PKCS#7) and X509Chain are needed for the in-memory Authenticode verifier
    $AuditorReferences = if ($PSVersionTable.PSEdition -eq "Desktop") {
        @("System", "System.Security")
    } else {
        @("System.Runtime", "System.Collections", "System.IO.Compression", "System.Security.Cryptography", "System.Security.Cryptography.Pkcs", "System.Collections.NonGeneric")
    }
    Add-Type -TypeDefinition $StaticPeAuditorSource -Language CSharp -ReferencedAssemblies $AuditorReferences
}

$Inv = [System.Globalization.CultureInfo]::InvariantCulture
$Failures = New-Object System.Collections.Generic.List[string]
$Warnings = New-Object System.Collections.Generic.List[string]

# Known SHA-256 of official signed MicrosoftEdgeWebview2Setup.exe (ONLY permitted embedded PE inside Lite app assemblies)
$AllowedWebView2SetupSha256 = "32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4"

# Forbidden game-injection / driver-installation APIs (checked statically across ALL Lite ZIP & Bundle PEs — both A/W suffixed and unsuffixed C# ImplMap default names)
$ForbiddenLiteApis = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
foreach ($api in @(
    "ReadProcessMemory", "WriteProcessMemory", "VirtualAllocEx",
    "CreateRemoteThread", "CreateRemoteThreadEx",
    "SetWindowsHookEx", "SetWindowsHookExW", "SetWindowsHookExA",
    "CreateService", "CreateServiceW", "CreateServiceA",
    "DeviceIoControl", "NtLoadDriver", "ZwLoadDriver",
    "NtReadVirtualMemory", "NtWriteVirtualMemory",
    "ZwReadVirtualMemory", "ZwWriteVirtualMemory",
    "NtCreateThreadEx", "ZwCreateThreadEx", "RtlCreateUserThread", "NtQueueApcThread",
    "SetupDiCallClassInstaller", "UpdateDriverForPlugAndPlayDevicesW", "UpdateDriverForPlugAndPlayDevicesA",
    "DiInstallDriverW", "DiInstallDriverA", "FilterLoad"
)) { [void]$ForbiddenLiteApis.Add($api) }

# PE subsystems that indicate kernel-mode or firmware code: 1 = NATIVE (kernel driver), 10-13 = EFI application/drivers
$KernelOrFirmwareSubsystems = @(1, 10, 11, 12, 13)

# Official Microsoft .NET 8 / WPF / WinForms strong-name PublicKeyTokens (verified statically from ECMA-335 Assembly table #Blob)
$MicrosoftFrameworkPublicKeyTokens = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
foreach ($pkt in @(
    "7cec85d7bea7798e", # .NET CoreLib / BCL
    "b77a5c561934e089", # .NET Framework / WinForms / WindowsBase
    "b03f5f7f11d50a3a", # Microsoft / System.* / UIAutomation
    "31bf3856ad364e35", # WPF / Presentation* / WindowsBase
    "cc7b13ffcd2ddd51"  # .NET Standard / Extensions
)) { [void]$MicrosoftFrameworkPublicKeyTokens.Add($pkt) }

# Exact minimal per-assembly exemption ONLY for Microsoft strong-named runtime infrastructure DLLs (any renamed or non-Microsoft DLL is strictly audited with zero exemptions)
$AllowedFrameworkApiMap = @{
    "System.Private.CoreLib.dll"             = @("DeviceIoControl")
    "System.Windows.Forms.Primitives.dll"    = @("SetWindowsHookExW")
    "UIAutomationClientSideProviders.dll"    = @("ReadProcessMemory", "VirtualAllocEx", "WriteProcessMemory")
    "WindowsBase.dll"                        = @("SetWindowsHookExW")
}

# Microsoft-signed native WPF runtime DLLs shipped next to SyrgridLite.exe (top level of the Lite ZIP).
# An exemption applies ONLY when the file carries a valid Authenticode signature from Microsoft Corporation.
$AllowedSignedNativeRuntimeApiMap = @{
    "D3DCompiler_47_cor3.dll" = @("DeviceIoControl")
    "PenImc_cor3.dll"         = @("SetWindowsHookExW")
}
$AuthenticodeResultCache = @{}

function Get-InMemoryAuthenticodeResult {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    # Pure in-memory PE Authenticode check (image digest + PKCS#7 signer signature + chain to a pinned Microsoft root),
    # implemented in the C# auditor above; it never touches disk and does not depend on Get-AuthenticodeSignature.
    $key = Get-BytesSha256Hex -Bytes $Bytes
    if (-not $AuthenticodeResultCache.ContainsKey($key)) {
        $AuthenticodeResultCache[$key] = [SyrgridTrustAudit.AuthenticodeVerifier]::Verify($Bytes)
    }
    return $AuthenticodeResultCache[$key]
}

function Test-IsExemptMicrosoftFrameworkApi {
    param(
        [Parameter(Mandatory = $true)][string]$AssemblyLeafName,
        [AllowNull()][AllowEmptyString()][string]$PublicKeyToken,
        [Parameter(Mandatory = $true)][string]$ApiName
    )
    if ([string]::IsNullOrWhiteSpace($PublicKeyToken)) { return $false }
    if (-not $MicrosoftFrameworkPublicKeyTokens.Contains($PublicKeyToken)) { return $false }
    foreach ($k in $AllowedFrameworkApiMap.Keys) {
        if ($k -ieq $AssemblyLeafName) {
            foreach ($allowed in $AllowedFrameworkApiMap[$k]) {
                if ($allowed -ieq $ApiName) { return $true }
            }
        }
    }
    return $false
}

function Get-JsonProp {
    param(
        [Parameter(Mandatory = $false)]$Object,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $false)]$Default = $null
    )
    if ($null -eq $Object) { return $Default }
    $prop = $Object.PSObject.Properties[$Name]
    if ($null -ne $prop -and $null -ne $prop.Value) { return $prop.Value }
    return $Default
}

function Test-ValidSha256Hex {
    param([AllowNull()][AllowEmptyString()][string]$Candidate)
    if ([string]::IsNullOrWhiteSpace($Candidate)) { return $false }
    $trimmed = $Candidate.Trim()
    if ($trimmed -notmatch '^[0-9a-fA-F]{64}$') { return $false }
    if ($trimmed -match '^0{64}$') { return $false }
    return $true
}

function Test-ConstantTimeHexEquals {
    param([AllowNull()][AllowEmptyString()][string]$Left, [AllowNull()][AllowEmptyString()][string]$Right)
    if ($null -eq $Left -or $null -eq $Right) { return $false }
    $a = [System.Text.Encoding]::ASCII.GetBytes($Left.Trim().ToLowerInvariant())
    $b = [System.Text.Encoding]::ASCII.GetBytes($Right.Trim().ToLowerInvariant())
    if ($a.Length -ne $b.Length) { return $false }
    $diff = 0
    for ($i = 0; $i -lt $a.Length; $i++) { $diff = $diff -bor ($a[$i] -bxor $b[$i]) }
    return ($diff -eq 0)
}

function Get-BytesSha256Hex {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-StreamSha256Hex {
    param([Parameter(Mandatory = $true)][System.IO.Stream]$Stream)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($Stream))).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-FileSha256Lower {
    param([Parameter(Mandatory = $true)][string]$LiteralPath)
    return (Get-FileHash -LiteralPath $LiteralPath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Test-SafeRelativeArtifactPath {
    param(
        [Parameter(Mandatory = $true)][string]$BaseDir,
        [Parameter(Mandatory = $true)][string]$RelativeName
    )
    if ([string]::IsNullOrWhiteSpace($RelativeName)) { return $null }
    if ($RelativeName.IndexOf([char]0) -ge 0) { return $null }
    if ([System.IO.Path]::IsPathRooted($RelativeName)) { return $null }
    if ($RelativeName -match '^[A-Za-z]:' -or $RelativeName -match '^[/\\]') { return $null }
    $segments = $RelativeName.Replace('\', '/').Split('/')
    foreach ($seg in $segments) {
        if ($seg -eq ".." -or $seg -eq "." -or [string]::IsNullOrWhiteSpace($seg)) { return $null }
    }
    $baseFull = [System.IO.Path]::GetFullPath($BaseDir).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    $candidateFull = [System.IO.Path]::GetFullPath((Join-Path $BaseDir $RelativeName))
    if (-not $candidateFull.StartsWith($baseFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $null
    }
    return $candidateFull
}

function Format-CanonicalTimestamp {
    param([Parameter(Mandatory = $true)]$Value)
    if ($Value -is [DateTimeOffset]) { return $Value.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv) }
    if ($Value -is [DateTime]) {
        $utcDt = if ($Value.Kind -eq [System.DateTimeKind]::Unspecified) { [System.DateTime]::SpecifyKind($Value, [System.DateTimeKind]::Utc) } else { $Value.ToUniversalTime() }
        return $utcDt.ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv)
    }
    $dto = [System.DateTimeOffset]::Parse([string]$Value, $Inv, [System.Globalization.DateTimeStyles]::RoundtripKind)
    return $dto.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv)
}

function Format-CanonicalDouble {
    param([Parameter(Mandatory = $true)][double]$Value)
    if ([double]::IsNaN($Value) -or [double]::IsInfinity($Value)) { return "NaN" }
    $normalized = if ([Math]::Abs($Value) -lt 1e-12) { [double]0.0 } else { $Value }
    return $normalized.ToString("0.########", $Inv)
}

function Format-CanonicalNullableDouble {
    param([Parameter(Mandatory = $false)]$Value)
    if ($null -eq $Value) { return "null" }
    if ($Value -is [string] -and [string]::IsNullOrWhiteSpace($Value)) { return "null" }
    return (Format-CanonicalDouble -Value ([double]$Value))
}

function Format-FormFactorToken {
    param([Parameter(Mandatory = $false)]$Value)
    if ($null -eq $Value) { return "" }
    $str = [string]$Value
    if ($str -eq "0") { return "Desktop" }
    if ($str -eq "1") { return "Laptop" }
    return $str
}

function Get-BenchmarkProofCanonicalSeal {
    param([Parameter(Mandatory = $true)]$Pack)
    $hw = Get-JsonProp -Object $Pack -Name "hardwareProfile"
    $rep = Get-JsonProp -Object $Pack -Name "reproducibility"
    $runsRaw = Get-JsonProp -Object $Pack -Name "runs"
    if ($null -eq $hw -or $null -eq $rep -or $null -eq $runsRaw) {
        throw "Proof pack is missing hardwareProfile, reproducibility, or runs."
    }
    $runs = @($runsRaw)
    $lf = [char]10
    $sb = New-Object System.Text.StringBuilder 1024

    $schemaVer = ([int](Get-JsonProp -Object $Pack -Name "schemaVersion" -Default 1)).ToString($Inv)
    $genStr = Format-CanonicalTimestamp -Value (Get-JsonProp -Object $Pack -Name "generatedAtUtc")
    [void]$sb.Append("SYRGRID-BENCH-PROOF-V").Append($schemaVer).Append($lf)
    [void]$sb.Append("gen=").Append($genStr).Append($lf)
    [void]$sb.Append("app=").Append([string](Get-JsonProp -Object $Pack -Name "appVersion" -Default "")).Append("|pm=").Append([string](Get-JsonProp -Object $Pack -Name "presentMonVersion" -Default "")).Append($lf)
    [void]$sb.Append("exe=").Append([string](Get-JsonProp -Object $Pack -Name "gameExe" -Default "")).Append("|base=").Append([string](Get-JsonProp -Object $Pack -Name "baselineModeTag" -Default "")).Append("|tuned=").Append([string](Get-JsonProp -Object $Pack -Name "tunedModeTag" -Default "")).Append("|note=").Append([string](Get-JsonProp -Object $Pack -Name "sceneNote" -Default "")).Append($lf)

    $physCoresProp = Get-JsonProp -Object $hw -Name "physicalCores"
    $logProcsProp = Get-JsonProp -Object $hw -Name "logicalProcessors"
    $ccdCountProp = Get-JsonProp -Object $hw -Name "ccdCount"
    $flexObj = Get-JsonProp -Object $hw -Name "flexCore"
    $standbyObj = Get-JsonProp -Object $hw -Name "standbyPurge"
    $cpuTuneObj = Get-JsonProp -Object $hw -Name "cpuTuning"
    $gpuOcObj = Get-JsonProp -Object $hw -Name "gpuOc"
    $memObj = Get-JsonProp -Object $hw -Name "memoryAnalysis"

    [void]$sb.Append("hw=")
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "matrixSlotId" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "cpuTier" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "cpuSubArchitecture" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "gpuTier" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "memoryTier" -Default "")).Append('|')
    [void]$sb.Append((Format-FormFactorToken -Value (Get-JsonProp -Object $hw -Name "formFactor"))).Append('|')
    [void]$sb.Append($(if ($null -ne $physCoresProp) { ([int]$physCoresProp).ToString($Inv) } else { "" })).Append('|')
    [void]$sb.Append($(if ($null -ne $logProcsProp) { ([int]$logProcsProp).ToString($Inv) } else { "" })).Append('|')
    [void]$sb.Append($(if ($null -ne $ccdCountProp) { ([int]$ccdCountProp).ToString($Inv) } else { "" })).Append('|')
    [void]$sb.Append($(if ([bool](Get-JsonProp -Object $hw -Name "isX3D" -Default $false)) { "1" } else { "0" })).Append('|')
    [void]$sb.Append($(if ([bool](Get-JsonProp -Object $hw -Name "isHybrid" -Default $false)) { "1" } else { "0" })).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "cpuBrandDisplay" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "gpuNameDisplay" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "gpuDriverVersionDisplay" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "memorySummaryDisplay" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $hw -Name "osVersionDisplay" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $flexObj -Name "level" -Default "")).Append(':').Append([string](Get-JsonProp -Object $flexObj -Name "behaviorCode" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $standbyObj -Name "level" -Default "")).Append(':').Append([string](Get-JsonProp -Object $standbyObj -Name "behaviorCode" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $cpuTuneObj -Name "level" -Default "")).Append(':').Append([string](Get-JsonProp -Object $cpuTuneObj -Name "behaviorCode" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $gpuOcObj -Name "level" -Default "")).Append(':').Append([string](Get-JsonProp -Object $gpuOcObj -Name "behaviorCode" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $memObj -Name "level" -Default "")).Append(':').Append([string](Get-JsonProp -Object $memObj -Name "behaviorCode" -Default ""))
    [void]$sb.Append($lf)

    [void]$sb.Append("gate=")
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "verdict" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "baselineModeTag" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "tunedModeTag" -Default "")).Append('|')
    [void]$sb.Append($(if ([bool](Get-JsonProp -Object $rep -Name "hasAbaSandwich" -Default $false)) { "1" } else { "0" })).Append('|')
    [void]$sb.Append(([int](Get-JsonProp -Object $rep -Name "baselineRunCount" -Default 0)).ToString($Inv)).Append('|')
    [void]$sb.Append(([int](Get-JsonProp -Object $rep -Name "tunedRunCount" -Default 0)).ToString($Inv)).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "avgFpsDriftPercent" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "p99LowDriftPercent" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "baselineMeanAvgFps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "baselineMeanOnePercentLowP99Fps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "baselineMeanPointOnePercentLowFps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "baselineMeanP99FrameTimeMs" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "baselineMeanStutterOver25Ms" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "tunedMeanAvgFps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "tunedMeanOnePercentLowP99Fps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "tunedMeanPointOnePercentLowFps" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "tunedMeanP99FrameTimeMs" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "tunedMeanStutterOver25Ms" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "avgFpsDeltaPct" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "onePercentLowP99DeltaPct" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "pointOnePercentLowDeltaPct" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "p99FrameTimeDeltaPct" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $rep -Name "stutterFrameReductionCount" -Default 0.0)))).Append('|')
    [void]$sb.Append((Format-CanonicalNullableDouble -Value (Get-JsonProp -Object $rep -Name "maxCoreForgeCpuOverheadPct"))).Append('|')
    [void]$sb.Append((Format-CanonicalNullableDouble -Value (Get-JsonProp -Object $rep -Name "avgCoreForgeWorkingSetMb")))
    [void]$sb.Append($lf)

    [void]$sb.Append("runs=").Append($runs.Count.ToString($Inv)).Append($lf)
    foreach ($run in $runs) {
        $csvSha = ([string](Get-JsonProp -Object $run -Name "csvSha256" -Default "")).Trim().ToLowerInvariant()
        [void]$sb.Append("run=")
        [void]$sb.Append(([int](Get-JsonProp -Object $run -Name "orderIndex" -Default 0)).ToString($Inv)).Append('|')
        [void]$sb.Append([string](Get-JsonProp -Object $run -Name "fileName" -Default "")).Append('|')
        [void]$sb.Append((Format-CanonicalTimestamp -Value (Get-JsonProp -Object $run -Name "capturedAtUtc"))).Append('|')
        [void]$sb.Append([string](Get-JsonProp -Object $run -Name "modeTag" -Default "")).Append('|')
        [void]$sb.Append(([int](Get-JsonProp -Object $run -Name "frames" -Default 0)).ToString($Inv)).Append('|')
        [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $run -Name "durationSeconds" -Default 0.0)))).Append('|')
        [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $run -Name "avgFps" -Default 0.0)))).Append('|')
        [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $run -Name "onePercentLowP99Fps" -Default 0.0)))).Append('|')
        [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $run -Name "pointOnePercentLowFps" -Default 0.0)))).Append('|')
        [void]$sb.Append((Format-CanonicalDouble -Value ([double](Get-JsonProp -Object $run -Name "p99FrameTimeMs" -Default 0.0)))).Append('|')
        [void]$sb.Append(([int](Get-JsonProp -Object $run -Name "stutterOver25MsCount" -Default 0)).ToString($Inv)).Append('|')
        [void]$sb.Append((Format-CanonicalNullableDouble -Value (Get-JsonProp -Object $run -Name "coreForgeTotalAvgCpuPct"))).Append('|')
        [void]$sb.Append($csvSha)
        [void]$sb.Append($lf)
    }

    return (Get-BytesSha256Hex -Bytes ([System.Text.Encoding]::UTF8.GetBytes($sb.ToString())))
}

function Get-AuthenticodeReport {
    param([Parameter(Mandatory = $true)][string]$Label, [Parameter(Mandatory = $true)][string]$LiteralPath)
    if ($null -eq (Get-Command Get-AuthenticodeSignature -ErrorAction SilentlyContinue)) {
        # Non-Windows PowerShell has no Get-AuthenticodeSignature: report it instead of failing
        return [ordered]@{
            target             = $Label
            status             = "UnavailableOnThisPlatform"
            isSignedValid      = $false
            signerSubject      = $null
            timeStamperSubject = $null
        }
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $LiteralPath
    $signer = if ($null -ne $sig.SignerCertificate) { [string]$sig.SignerCertificate.Subject } else { $null }
    $timestamper = if ($null -ne $sig.TimeStamperCertificate) { [string]$sig.TimeStamperCertificate.Subject } else { $null }
    return [ordered]@{
        target             = $Label
        status             = [string]$sig.Status
        isSignedValid      = ($sig.Status -eq [System.Management.Automation.SignatureStatus]::Valid)
        signerSubject      = $signer
        timeStamperSubject = $timestamper
    }
}

# Resolve repository root and ArtifactsDir
$ScriptRoot = if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Definition }
$RepoRoot = Split-Path -Parent $ScriptRoot

$ResolvedArtifactsDir = $null
$ArtifactsExplicit = $PSBoundParameters.ContainsKey("ArtifactsDir")
if (-not [string]::IsNullOrWhiteSpace($ArtifactsDir)) {
    if (Test-Path -LiteralPath $ArtifactsDir -PathType Container) {
        $ResolvedArtifactsDir = (Resolve-Path -LiteralPath $ArtifactsDir).ProviderPath
    } elseif (-not [System.IO.Path]::IsPathRooted($ArtifactsDir)) {
        $repoCandidate = Join-Path $RepoRoot $ArtifactsDir
        if (Test-Path -LiteralPath $repoCandidate -PathType Container) {
            $ResolvedArtifactsDir = (Resolve-Path -LiteralPath $repoCandidate).ProviderPath
        }
    }
}

$ShouldRunArtifactChecks = $true
if ($null -eq $ResolvedArtifactsDir) {
    if (-not $ArtifactsExplicit -and -not [string]::IsNullOrWhiteSpace($BenchmarkProofJson)) {
        $ShouldRunArtifactChecks = $false
    } else {
        $Failures.Add("Artifacts directory not found: '$ArtifactsDir'.")
        $ShouldRunArtifactChecks = $false
    }
}

# ==============================================================================
# Check 1: Release Artifact & SHA256SUMS.txt Integrity + Authenticode + Fail-Closed Pro Pin
# ==============================================================================
$ArtifactsReport = [ordered]@{
    status                 = "SKIPPED"
    artifactsDir           = $ResolvedArtifactsDir
    sha256SumsPath         = $null
    files                  = @()
    authenticode           = @()
    workerPinVerified      = $null
    workerPinFoundInHost   = $null
    setupPayloadVerified   = $null
    signedManifestVerified = $null
    provenanceNote         = "build-provenance.json is publisher-generated metadata (auxiliary check, not an independent third-party trust root)."
}

if ($ShouldRunArtifactChecks -and $null -ne $ResolvedArtifactsDir) {
    $shaSumsPath = Join-Path $ResolvedArtifactsDir "SHA256SUMS.txt"
    $ArtifactsReport.sha256SumsPath = $shaSumsPath

    if (-not (Test-Path -LiteralPath $shaSumsPath -PathType Leaf)) {
        $ArtifactsReport.status = "FAILED"
        $Failures.Add("SHA256SUMS.txt is missing in '$ResolvedArtifactsDir'.")
    } else {
        $rawLines = @(Get-Content -LiteralPath $shaSumsPath -Encoding UTF8)
        $fileChecks = New-Object System.Collections.Generic.List[object]
        $authChecks = New-Object System.Collections.Generic.List[object]
        $check1Failed = $false
        $parsedCount = 0

        foreach ($line in $rawLines) {
            $trimmed = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) { continue }
            if ($trimmed -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                $check1Failed = $true
                $Failures.Add("Malformed line in SHA256SUMS.txt: '$trimmed'.")
                continue
            }

            $parsedCount++
            $expectedHash = $Matches[1].ToLowerInvariant()
            $relName = $Matches[2].Trim()
            $targetPath = Test-SafeRelativeArtifactPath -BaseDir $ResolvedArtifactsDir -RelativeName $relName
            if ($null -eq $targetPath) {
                $check1Failed = $true
                $Failures.Add("Unsafe or path-traversal filename rejected in SHA256SUMS.txt: '$relName'.")
                continue
            }

            if (-not (Test-Path -LiteralPath $targetPath -PathType Leaf)) {
                $check1Failed = $true
                $Failures.Add("Artifact listed in SHA256SUMS.txt is missing on disk: '$relName'.")
                $fileChecks.Add([ordered]@{ file = $relName; exists = $false; expectedSha256 = $expectedHash; actualSha256 = $null; hashMatched = $false })
                continue
            }

            $actualHash = Get-FileSha256Lower -LiteralPath $targetPath
            $matched = Test-ConstantTimeHexEquals -Left $expectedHash -Right $actualHash
            if (-not $matched) {
                $check1Failed = $true
                $Failures.Add("SHA-256 mismatch for '$relName': expected $expectedHash, actual $actualHash.")
            }

            $fileInf = Get-Item -LiteralPath $targetPath
            $fileChecks.Add([ordered]@{ file = $relName; exists = $true; sizeBytes = [int64]$fileInf.Length; expectedSha256 = $expectedHash; actualSha256 = $actualHash; hashMatched = $matched })

            $ext = [System.IO.Path]::GetExtension($relName).ToLowerInvariant()
            if ($ext -in @(".exe", ".dll", ".msi", ".sys", ".ps1")) {
                $authChecks.Add((Get-AuthenticodeReport -Label $relName -LiteralPath $targetPath))
            }
        }

        if ($parsedCount -eq 0) {
            $check1Failed = $true
            $Failures.Add("SHA256SUMS.txt contains zero checksum entries.")
        }

        foreach ($extraExe in @(
            "CoreForgeStudio-win-x64\CoreForge.Host.exe",
            "CoreForgeStudio-win-x64\worker\CoreForge.HardwareWorker.exe",
            "SyrgridLite-win-x64\SyrgridLite.exe"
        )) {
            $extraPath = Join-Path $ResolvedArtifactsDir $extraExe
            if (Test-Path -LiteralPath $extraPath -PathType Leaf) {
                $authChecks.Add((Get-AuthenticodeReport -Label $extraExe -LiteralPath $extraPath))
            }
        }

        # Fail-Closed Pro ZIP verification: build-provenance.json + HardwareWorker.exe + CoreForge.Host.exe binary pin cross-check
        $proZipPath = Join-Path $ResolvedArtifactsDir "Syrgrid-Portable-win-x64.zip"
        $verifiedProWorkerSha = $null
        if (Test-Path -LiteralPath $proZipPath -PathType Leaf) {
            $proZip = [System.IO.Compression.ZipFile]::OpenRead($proZipPath)
            try {
                $proEntries = @($proZip.Entries)
                $proProvEntry = $proEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "build-provenance.json" } | Select-Object -First 1
                $proWorkerEntry = $proEntries | Where-Object { $_.FullName.Replace('\', '/') -imatch '(^|/)worker/CoreForge\.HardwareWorker\.exe$' } | Select-Object -First 1
                $proHostEntry = $proEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "CoreForge.Host.exe" } | Select-Object -First 1

                if ($null -eq $proProvEntry) {
                    $check1Failed = $true
                    $ArtifactsReport.workerPinVerified = $false
                    $Failures.Add("Pro ZIP is missing required build-provenance.json (fail-closed).")
                } elseif ($null -eq $proWorkerEntry) {
                    $check1Failed = $true
                    $ArtifactsReport.workerPinVerified = $false
                    $Failures.Add("Pro ZIP is missing required worker/CoreForge.HardwareWorker.exe (fail-closed).")
                } elseif ($null -eq $proHostEntry) {
                    $check1Failed = $true
                    $ArtifactsReport.workerPinVerified = $false
                    $ArtifactsReport.workerPinFoundInHost = $false
                    $Failures.Add("Pro ZIP is missing required CoreForge.Host.exe (fail-closed).")
                } else {
                    $provStream = $proProvEntry.Open()
                    $provReader = New-Object System.IO.StreamReader($provStream, [System.Text.Encoding]::UTF8)
                    try { $proProvJson = $provReader.ReadToEnd() } finally { $provReader.Dispose(); $provStream.Dispose() }
                    $proProvObj = $proProvJson | ConvertFrom-Json
                    $pinnedWorkerSha = [string](Get-JsonProp -Object $proProvObj -Name "workerSha256PinnedInHost" -Default "")

                    if (-not (Test-ValidSha256Hex -Candidate $pinnedWorkerSha)) {
                        $check1Failed = $true
                        $ArtifactsReport.workerPinVerified = $false
                        $Failures.Add("Pro build-provenance.json is missing a valid workerSha256PinnedInHost SHA-256 (fail-closed).")
                    } else {
                        $workerStream = $proWorkerEntry.Open()
                        try { $actualWorkerSha = Get-StreamSha256Hex -Stream $workerStream } finally { $workerStream.Dispose() }
                        $pinOk = Test-ConstantTimeHexEquals -Left $pinnedWorkerSha -Right $actualWorkerSha
                        $ArtifactsReport.workerPinVerified = $pinOk
                        if ($pinOk) { $verifiedProWorkerSha = $actualWorkerSha }
                        if (-not $pinOk) {
                            $check1Failed = $true
                            $Failures.Add("Pro ZIP HardwareWorker SHA-256 ($actualWorkerSha) does not match workerSha256PinnedInHost ($pinnedWorkerSha).")
                        }

                        # Cross-verify that the exact worker pin hex string is compiled into CoreForge.Host.exe bundle
                        $hostStream = $proHostEntry.Open()
                        $hostMs = New-Object System.IO.MemoryStream
                        try { $hostStream.CopyTo($hostMs); $hostBytes = $hostMs.ToArray() } finally { $hostMs.Dispose(); $hostStream.Dispose() }
                        $hostBundle = [SyrgridTrustAudit.StaticPeAuditor]::AuditSingleFileBundle($hostBytes, $actualWorkerSha)
                        $ArtifactsReport.workerPinFoundInHost = $hostBundle.HostContainsWorkerPin
                        if (-not $hostBundle.HostContainsWorkerPin) {
                            $Warnings.Add("workerSha256PinnedInHost was matched against build-provenance.json, but literal hex was not matched in uncompressed CoreForge.Host.dll (expected if IL obfuscation transformed string literals).")
                        }
                    }
                }
            } finally {
                $proZip.Dispose()
            }
        }

        # Pure in-memory audit of Syrgrid-Setup-win-x64.exe embedded payload.zip (fail-closed if present)
        $setupExePath = Join-Path $ResolvedArtifactsDir "Syrgrid-Setup-win-x64.exe"
        if (Test-Path -LiteralPath $setupExePath -PathType Leaf) {
            $setupBytes = [System.IO.File]::ReadAllBytes($setupExePath)
            $payloadZipBytes = [SyrgridTrustAudit.StaticPeAuditor]::ExtractEmbeddedResourceFromBundle($setupBytes, "", "payload.zip")
            if ($null -eq $payloadZipBytes -or $payloadZipBytes.Length -lt 64) {
                $check1Failed = $true
                $ArtifactsReport.setupPayloadVerified = $false
                $Failures.Add("Syrgrid-Setup-win-x64.exe is missing extractable embedded payload.zip resource (fail-closed).")
            } else {
                $pMs = New-Object System.IO.MemoryStream(,$payloadZipBytes)
                $pZip = New-Object System.IO.Compression.ZipArchive($pMs, [System.IO.Compression.ZipArchiveMode]::Read, $false)
                try {
                    $pEntries = @($pZip.Entries)
                    $pHasLicense = $null -ne ($pEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "LICENSE" } | Select-Object -First 1)
                    $pHasNotices = $null -ne ($pEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "THIRD-PARTY-NOTICES.md" } | Select-Object -First 1)
                    $pHost = $pEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "CoreForge.Host.exe" } | Select-Object -First 1
                    $pWorker = $pEntries | Where-Object { $_.FullName.Replace('\', '/') -imatch '(^|/)worker/CoreForge\.HardwareWorker\.exe$' } | Select-Object -First 1

                    $setupOk = $true
                    if (-not $pHasLicense) { $setupOk = $false; $Failures.Add("Setup embedded payload.zip is missing LICENSE.") }
                    if (-not $pHasNotices) { $setupOk = $false; $Failures.Add("Setup embedded payload.zip is missing THIRD-PARTY-NOTICES.md.") }
                    if ($null -eq $pHost) { $setupOk = $false; $Failures.Add("Setup embedded payload.zip is missing CoreForge.Host.exe.") }
                    if ($null -eq $pWorker) {
                        $setupOk = $false; $Failures.Add("Setup embedded payload.zip is missing worker/CoreForge.HardwareWorker.exe.")
                    } elseif (-not [string]::IsNullOrWhiteSpace($verifiedProWorkerSha)) {
                        $pwStream = $pWorker.Open()
                        try { $setupWorkerSha = Get-StreamSha256Hex -Stream $pwStream } finally { $pwStream.Dispose() }
                        if (-not (Test-ConstantTimeHexEquals -Left $verifiedProWorkerSha -Right $setupWorkerSha)) {
                            $setupOk = $false
                            $Failures.Add("Setup payload.zip HardwareWorker SHA-256 ($setupWorkerSha) differs from Pro Portable ZIP ($verifiedProWorkerSha).")
                        }
                    }

                    $ArtifactsReport.setupPayloadVerified = $setupOk
                    if (-not $setupOk) { $check1Failed = $true }
                } finally {
                    $pZip.Dispose()
                    $pMs.Dispose()
                }
            }
        }

        # Pure in-memory ES256 release-manifest.syrgm1 verification (fail-closed; required since v1.8.8)
        $manifestPath = Join-Path $ResolvedArtifactsDir "release-manifest.syrgm1"
        if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
            if ($AllowMissingSignedManifest) {
                $Warnings.Add("release-manifest.syrgm1 is missing; signature check skipped because -AllowMissingSignedManifest was given (only valid for releases before v1.8.8).")
            } else {
                $check1Failed = $true
                $ArtifactsReport.signedManifestVerified = $false
                $Failures.Add("release-manifest.syrgm1 is missing in '$ResolvedArtifactsDir' (fail-closed). Download it from the same GitHub Release, or pass -AllowMissingSignedManifest for releases before v1.8.8.")
            }
        } else {
            $manifestVerified = $false
            try {
                $embeddedManifestKeys = @{
                    "syrgrid-release-2026-v1" = @"
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEeg+1MBiVf92HmXs5lozATHk9EJOd
Zu+Np037emY4ppiEtMrqMhO8fzjP5qjE8FMSCvpttXNnOARxgbrcG4R7qA==
-----END PUBLIC KEY-----
"@
                }
                $manifestToken = (Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8).Trim()
                $mParts = $manifestToken.Split('.')
                if ($mParts.Length -ne 3 -or ($mParts[0] -cne "SYRGM1")) {
                    throw "Malformed SYRGM1 envelope."
                }
                $padB64Url = {
                    param([string]$s)
                    $b = $s.Replace('-', '+').Replace('_', '/')
                    while (($b.Length % 4) -ne 0) { $b += '=' }
                    return [Convert]::FromBase64String($b)
                }
                $payloadBytes = & $padB64Url $mParts[1]
                $sigBytes = & $padB64Url $mParts[2]
                if ($sigBytes.Length -ne 64) {
                    throw "Expected 64-byte P1363 ES256 signature, got $($sigBytes.Length)."
                }
                $payloadJson = [System.Text.Encoding]::UTF8.GetString($payloadBytes)
                $payloadObj = $payloadJson | ConvertFrom-Json
                if ([int]$payloadObj.schemaVersion -ne 1) {
                    throw "Unsupported schemaVersion: $($payloadObj.schemaVersion)"
                }
                $mKeyId = [string]$payloadObj.keyId
                if (-not $embeddedManifestKeys.ContainsKey($mKeyId)) {
                    throw "Unknown keyId '$mKeyId'."
                }
                $pemLines = $embeddedManifestKeys[$mKeyId] -split "`r?`n" | Where-Object {
                    $t = $_.Trim()
                    (-not [string]::IsNullOrWhiteSpace($t)) -and (-not $t.StartsWith("-----"))
                }
                $spki = [Convert]::FromBase64String(($pemLines -join ""))
                if ($spki.Length -ne 91 -or $spki[26] -ne 0x04) {
                    throw "Unexpected P-256 SPKI key encoding."
                }
                # Cross-platform ES256 verification (.NET Framework 4.7+ for Windows PowerShell 5.1, and .NET 6+ for PowerShell 7):
                # P-256 public point Q = SPKI bytes 27..58 (X) and 59..90 (Y); signature is 64-byte IEEE P1363 (r || s).
                $ecParams = New-Object System.Security.Cryptography.ECParameters
                $ecParams.Curve = [System.Security.Cryptography.ECCurve+NamedCurves]::nistP256
                $ecPoint = New-Object System.Security.Cryptography.ECPoint
                $qx = New-Object byte[] 32
                $qy = New-Object byte[] 32
                [Array]::Copy($spki, 27, $qx, 0, 32)
                [Array]::Copy($spki, 59, $qy, 0, 32)
                $ecPoint.X = $qx
                $ecPoint.Y = $qy
                $ecParams.Q = $ecPoint
                $sigValid = $false
                $ecdsa = [System.Security.Cryptography.ECDsa]::Create($ecParams)
                try {
                    $signingInput = [System.Text.Encoding]::ASCII.GetBytes("$($mParts[0]).$($mParts[1])")
                    $sigValid = $ecdsa.VerifyData($signingInput, $sigBytes, [System.Security.Cryptography.HashAlgorithmName]::SHA256)
                } finally {
                    $ecdsa.Dispose()
                }
                if (-not $sigValid) {
                    throw "ES256 signature verification failed."
                }

                $assetProps = @($payloadObj.assets.PSObject.Properties)
                if ($assetProps.Count -eq 0) {
                    throw "Manifest binds zero assets."
                }
                foreach ($ap in $assetProps) {
                    $aName = [string]$ap.Name
                    $aSha = ([string]$ap.Value).ToLowerInvariant()
                    $safePath = Test-SafeRelativeArtifactPath -BaseDir $ResolvedArtifactsDir -RelativeName $aName
                    if ($null -eq $safePath -or -not (Test-Path -LiteralPath $safePath -PathType Leaf)) {
                        throw "Manifest asset missing or unsafe path: '$aName'."
                    }
                    $diskSha = Get-FileSha256Lower -LiteralPath $safePath
                    if (-not (Test-ConstantTimeHexEquals -Left $aSha -Right $diskSha)) {
                        throw "Manifest SHA-256 mismatch for '$aName': manifest=$aSha disk=$diskSha."
                    }
                }
                $manifestVerified = $true
            }
            catch {
                $manifestVerified = $false
                $check1Failed = $true
                $Failures.Add("Signed release manifest verification failed (release-manifest.syrgm1): $($_.Exception.Message)")
            }
            $ArtifactsReport.signedManifestVerified = $manifestVerified
        }

        $ArtifactsReport.files = $fileChecks.ToArray()
        $ArtifactsReport.authenticode = $authChecks.ToArray()
        $ArtifactsReport.status = if ($check1Failed) { "FAILED" } else { "PASSED" }
    }
}

# ==============================================================================
# Check 2: Syrgrid Lite Content-Level Zero-Driver & Zero-Injection Audit (Pure In-Memory)
# ==============================================================================
$LiteAuditReport = [ordered]@{
    status                      = "SKIPPED"
    zipPath                     = $null
    entryCount                  = 0
    peFilesAudited              = 0
    bundleEntriesAudited        = 0
    embeddedResourcesAudited    = 0
    allBundlePInvokeAudited     = 0
    topLevelPeApisAudited       = 0
    zeroKernelDriverProvenance  = $false
    auditedFilesNeverWrittenOrLoaded = $true
    staticAuditScopeNote        = "Audits the imports and P/Invokes of EVERY top-level ZIP PE and single-file bundle entry, plus every unencrypted embedded resource. Exemptions: 4 Microsoft .NET/WPF runtime assemblies (matched by file name plus the PublicKeyToken declared in their own metadata, which is not cryptographically verified) and 2 native WPF runtime DLLs (only when their embedded Authenticode signature verifies in memory: PE image digest, PKCS#7 signer signature, code-signing EKU, and a chain to a pinned Microsoft Root Certificate Authority 2010/2011; revocation is not checked and certificate expiry is ignored because signatures are timestamped). Encrypted or packed resources are listed under opaqueResources because their contents cannot be inspected. Static analysis does not cover runtime dynamic loading (e.g., GetProcAddress/NativeLibrary.Load) or launched external tools; pair with Sysinternals ProcMon/TCPView for dynamic verification."
    opaqueResources             = @()
    exemptionsAuthenticodeVerified = @()
    violations                  = @()
}

if ($ShouldRunArtifactChecks -and $null -ne $ResolvedArtifactsDir) {
    $liteZipPath = Join-Path $ResolvedArtifactsDir "SyrgridLite-Portable-win-x64.zip"
    $LiteAuditReport.zipPath = $liteZipPath

    if (-not (Test-Path -LiteralPath $liteZipPath -PathType Leaf)) {
        $LiteAuditReport.status = "FAILED"
        $Failures.Add("SyrgridLite-Portable-win-x64.zip is missing in '$ResolvedArtifactsDir'.")
    } else {
        $violations = New-Object System.Collections.Generic.List[string]
        $zip = [System.IO.Compression.ZipFile]::OpenRead($liteZipPath)
        try {
            $entries = @($zip.Entries)
            $LiteAuditReport.entryCount = $entries.Count
            if ($entries.Count -eq 0) {
                $violations.Add("SyrgridLite-Portable-win-x64.zip contains zero entries.")
            }

            $foundLiteExe = $false
            $foundEngineInBundle = $false
            $topLevelPInvokeCount = 0
            $verifiedRuntimeSignatures = New-Object System.Collections.Generic.List[object]
            $opaqueResources = New-Object System.Collections.Generic.List[object]
            # Resource formats whose container is understood: .resources (CE CA EF BE), .ico (00 00 01 00), .png (89 50 4E 47)
            $KnownResourceHeads = @("cecaefbe", "00000100", "89504e47")
            $peAuditedCount = 0
            $bundleEntryCount = 0
            $embResCount = 0
            $appPInvokeCount = 0
            $bundleForbiddenPatterns = @("*HardwareWorker*", "*PawnIO*", "*WinRing0*", "RTCore64*", "*.sys", "EasyRCV3*", "IntelMSR*", "RyzenSMU*", "AMDFamily17*", "smu-co-table*", "os-catalog.json", "*.pdb", "*.map")

            foreach ($entry in $entries) {
                $fullName = $entry.FullName.Replace('\', '/')
                $leafName = [System.IO.Path]::GetFileName($fullName)
                if ([string]::IsNullOrEmpty($leafName)) { continue }

                if ($leafName -ieq "SyrgridLite.exe") { $foundLiteExe = $true }

                # Filename & directory denylist (defense-in-depth)
                if ($fullName -imatch '(^|/)worker(/|$)' -or $fullName -imatch '(^|/)wwwroot(/|$)') { $violations.Add("Forbidden directory entry in Lite ZIP: '$fullName'") }
                if ($leafName -imatch 'HardwareWorker|PawnIO|WinRing0|RTCore64|IntelMSR|RyzenSMU|AMDFamily17|smu-co-table|EasyRCV3') { $violations.Add("Forbidden hardware/driver artifact in Lite ZIP: '$fullName'") }
                if ($leafName -imatch '\.(sys|pdb|map)$' -or $leafName -ieq 'os-catalog.json') { $violations.Add("Forbidden file type in Lite ZIP: '$fullName'") }

                # Content-level PE & single-file bundle audit on EVERY file inside Lite ZIP (regardless of extension/name!)
                $inStream = $entry.Open()
                $entryMs = New-Object System.IO.MemoryStream
                try { $inStream.CopyTo($entryMs); $entryBytes = $entryMs.ToArray() } finally { $entryMs.Dispose(); $inStream.Dispose() }

                $pe = [SyrgridTrustAudit.StaticPeAuditor]::InspectPe($entryBytes, $true)
                if ($pe.IsPe) {
                    $peAuditedCount++
                    # Fail-closed: a PE that the static auditor could not fully parse means resource/P-Invoke checks were skipped
                    if (-not [string]::IsNullOrEmpty($pe.ParseError)) {
                        $violations.Add("PE parse error (fail-closed) in '$fullName': $($pe.ParseError)")
                    }
                    if ($pe.Subsystem -eq 1) {
                        $violations.Add("Content-level PE audit detected Windows kernel driver (Subsystem=NATIVE) disguised as '$fullName'.")
                    }
                    if ($pe.HasKernelDriverImports) {
                        $violations.Add("Content-level PE audit detected kernel-mode driver imports ($($pe.NativeImportDlls -join ', ')) in '$fullName'.")
                    }
                    if ($pe.Subsystem -ne 1 -and $KernelOrFirmwareSubsystems -contains [int]$pe.Subsystem) {
                        $violations.Add("Content-level PE audit detected EFI/firmware image (Subsystem=$($pe.Subsystem)) disguised as '$fullName'.")
                    }

                    # Forbidden-API audit on EVERY top-level PE in the ZIP (not only single-file bundle entries)
                    $topLevelPInvokeCount++
                    foreach ($fn in @($pe.PInvokeFunctions) + @($pe.NativeImportFunctions)) {
                        if (-not $ForbiddenLiteApis.Contains($fn)) { continue }
                        if ($pe.IsManaged -and (Test-IsExemptMicrosoftFrameworkApi -AssemblyLeafName $leafName -PublicKeyToken $pe.PublicKeyToken -ApiName $fn)) { continue }

                        $nativeAllowed = $false
                        foreach ($k in $AllowedSignedNativeRuntimeApiMap.Keys) {
                            if ($k -ieq $leafName -and (@($AllowedSignedNativeRuntimeApiMap[$k]) -icontains $fn)) { $nativeAllowed = $true }
                        }
                        $authNote = ""
                        if ($nativeAllowed) {
                            # Fail-closed: the exemption needs a fully verified Microsoft Authenticode signature; a merely
                            # non-empty certificate directory, an unverifiable signature, or any verification error is a violation.
                            $auth = Get-InMemoryAuthenticodeResult -Bytes $entryBytes
                            if ($auth.IsMicrosoftSigned) {
                                if (-not ($verifiedRuntimeSignatures | Where-Object { $_.file -eq $fullName -and $_.api -eq $fn })) {
                                    $verifiedRuntimeSignatures.Add([ordered]@{ file = $fullName; api = $fn; digestAlgorithm = $auth.DigestAlgorithm; signer = $auth.SignerSubject; pinnedRootThumbprint = $auth.RootThumbprint })
                                }
                                continue
                            }
                            $authNote = " Authenticode check failed: digestMatches=$($auth.DigestMatches), signatureValid=$($auth.SignatureValid), chainsToPinnedMicrosoftRoot=$($auth.ChainsToPinnedMicrosoftRoot), codeSigningEku=$($auth.HasCodeSigningEku), signer='$($auth.SignerSubject)', error='$($auth.Error)'."
                        }
                        $violations.Add("Forbidden API '$fn' imported by top-level Lite ZIP PE '$fullName' (only Microsoft-signed WPF runtime DLLs have exact-API exemptions).$authNote")
                    }
                    foreach ($r in $pe.EmbeddedResources) {
                        $embResCount++
                        if ($r.IsPe -and -not [string]::IsNullOrEmpty($r.ParseError)) {
                            $violations.Add("Embedded PE resource parse error (fail-closed) '$($r.Name)' inside '$fullName': $($r.ParseError)")
                        }
                        if ($r.Name -ilike '*PawnIO*' -or $r.Name -ilike '*.sys' -or $r.Name -ilike '*WinRing0*' -or $r.Name -ilike '*RTCore64*' -or $r.Name -ilike '*HardwareWorker*') {
                            $violations.Add("Forbidden embedded resource name '$($r.Name)' inside '$fullName'.")
                        }
                        if ($r.IsPe -and ($r.PeSubsystem -eq 1 -or $r.HasKernelDriverImports)) {
                            $violations.Add("Embedded resource '$($r.Name)' inside '$fullName' contains a Windows kernel driver PE (Subsystem=$($r.PeSubsystem)).")
                        } elseif ($r.IsPe -and ($KernelOrFirmwareSubsystems -contains [int]$r.PeSubsystem)) {
                            $violations.Add("Embedded resource '$($r.Name)' inside '$fullName' contains an EFI/firmware PE (Subsystem=$($r.PeSubsystem)).")
                        }
                        if ($r.IsPe -and (-not (Test-ConstantTimeHexEquals -Left $r.Sha256 -Right $AllowedWebView2SetupSha256))) {
                            $violations.Add("Unexpected embedded PE executable '$($r.Name)' (SHA-256 $($r.Sha256)) inside '$fullName' (only official WebView2Setup.exe is permitted).")
                        }
                        # Inventory resources the static auditor cannot see into (encrypted/packed blobs) in non-Microsoft assemblies
                        if (-not $r.IsPe -and $r.ByteLength -ge 65536 -and -not $MicrosoftFrameworkPublicKeyTokens.Contains([string]$pe.PublicKeyToken) -and
                            -not ($KnownResourceHeads -contains [string]$r.HeadHex)) {
                            $opaqueResources.Add([ordered]@{ assembly = $fullName; resource = $r.Name; sizeBytes = $r.ByteLength; sha256 = $r.Sha256 })
                        }
                    }

                    # Audit .NET Single-File Bundle if present (works on any PE regardless of filename)
                    $bundle = [SyrgridTrustAudit.StaticPeAuditor]::AuditSingleFileBundle($entryBytes, "")
                    if ($bundle.BundleFound -and -not [string]::IsNullOrWhiteSpace($bundle.Error)) {
                        $violations.Add("Single-file bundle inside '$fullName' could not be fully parsed: $($bundle.Error)")
                    }
                    if ($bundle.BundleFound) {
                        if ($bundle.FoundCoreForgeEngine) { $foundEngineInBundle = $true }
                        foreach ($be in $bundle.Entries) {
                            $bundleEntryCount++
                            $bLeaf = [System.IO.Path]::GetFileName($be.RelativePath)
                            foreach ($pat in $bundleForbiddenPatterns) {
                                if ($bLeaf -ilike $pat) { $violations.Add("Forbidden bundled entry inside '$fullName': '$($be.RelativePath)'") }
                            }
                            if (-not [string]::IsNullOrWhiteSpace($be.Error)) {
                                $violations.Add("Bundle entry extraction error for '$($be.RelativePath)' inside '$fullName': $($be.Error)")
                                continue
                            }
                            $bPe = $be.Pe
                            if ($null -ne $bPe -and $bPe.IsPe) {
                                $peAuditedCount++
                                if (-not [string]::IsNullOrEmpty($bPe.ParseError)) {
                                    $violations.Add("Bundled PE parse error (fail-closed) at '$($be.RelativePath)' inside '$fullName': $($bPe.ParseError)")
                                }
                                if ($bPe.Subsystem -eq 1) {
                                    $violations.Add("Content-level bundle audit detected Windows kernel driver (Subsystem=NATIVE) at '$($be.RelativePath)' inside '$fullName'.")
                                }
                                if ($bPe.HasKernelDriverImports) {
                                    $violations.Add("Content-level bundle audit detected kernel-mode imports ($($bPe.NativeImportDlls -join ', ')) at '$($be.RelativePath)' inside '$fullName'.")
                                }
                                if ($bPe.Subsystem -ne 1 -and $KernelOrFirmwareSubsystems -contains [int]$bPe.Subsystem) {
                                    $violations.Add("Content-level bundle audit detected EFI/firmware image (Subsystem=$($bPe.Subsystem)) at '$($be.RelativePath)' inside '$fullName'.")
                                }

                                # Audit P/Invoke & Native Imports on EVERY bundled PE regardless of assembly name (prevents rename bypass!)
                                $appPInvokeCount++
                                foreach ($fn in $bPe.PInvokeFunctions) {
                                    if ($ForbiddenLiteApis.Contains($fn) -and (-not (Test-IsExemptMicrosoftFrameworkApi -AssemblyLeafName $bLeaf -PublicKeyToken $bPe.PublicKeyToken -ApiName $fn))) {
                                        $violations.Add("Forbidden P/Invoke '$fn' detected in Lite bundle PE '$($be.RelativePath)' (PublicKeyToken='$($bPe.PublicKeyToken)').")
                                    }
                                }
                                foreach ($fn in $bPe.NativeImportFunctions) {
                                    if ($ForbiddenLiteApis.Contains($fn) -and (-not (Test-IsExemptMicrosoftFrameworkApi -AssemblyLeafName $bLeaf -PublicKeyToken $bPe.PublicKeyToken -ApiName $fn))) {
                                        $violations.Add("Forbidden native PE import '$fn' detected in Lite bundle PE '$($be.RelativePath)' (PublicKeyToken='$($bPe.PublicKeyToken)').")
                                    }
                                }

                                foreach ($r in $bPe.EmbeddedResources) {
                                    $embResCount++
                                    if ($r.IsPe -and -not [string]::IsNullOrEmpty($r.ParseError)) {
                                        $violations.Add("Embedded PE resource parse error (fail-closed) '$($r.Name)' inside bundled '$($be.RelativePath)': $($r.ParseError)")
                                    }
                                    if ($r.Name -ilike '*PawnIO*' -or $r.Name -ilike '*.sys' -or $r.Name -ilike '*WinRing0*' -or $r.Name -ilike '*RTCore64*' -or $r.Name -ilike '*HardwareWorker*' -or $r.Name -ilike '*IntelMSR*' -or $r.Name -ilike '*RyzenSMU*') {
                                        $violations.Add("Forbidden embedded resource name '$($r.Name)' inside bundled '$($be.RelativePath)'.")
                                    }
                                    if ($r.IsPe -and ($r.PeSubsystem -eq 1 -or $r.HasKernelDriverImports)) {
                                        $violations.Add("Content-level scan detected embedded kernel driver PE in resource '$($r.Name)' inside bundled '$($be.RelativePath)'.")
                                    } elseif ($r.IsPe -and ($KernelOrFirmwareSubsystems -contains [int]$r.PeSubsystem)) {
                                        $violations.Add("Content-level scan detected embedded EFI/firmware PE in resource '$($r.Name)' inside bundled '$($be.RelativePath)'.")
                                    }
                                    # Inventory resources the static auditor cannot see into (encrypted/packed blobs) in non-Microsoft assemblies
                                    if (-not $r.IsPe -and $r.ByteLength -ge 65536 -and -not $MicrosoftFrameworkPublicKeyTokens.Contains([string]$bPe.PublicKeyToken) -and
                                        -not ($KnownResourceHeads -contains [string]$r.HeadHex)) {
                                        $opaqueResources.Add([ordered]@{ assembly = $be.RelativePath; resource = $r.Name; sizeBytes = $r.ByteLength; sha256 = $r.Sha256 })
                                    }
                                    if ($r.IsPe -and (-not (Test-ConstantTimeHexEquals -Left $r.Sha256 -Right $AllowedWebView2SetupSha256))) {
                                        $violations.Add("Unexpected embedded PE executable in resource '$($r.Name)' (SHA-256 $($r.Sha256)) inside bundled '$($be.RelativePath)' (only official WebView2Setup.exe is permitted).")
                                    }
                                }
                            }
                        }
                    } elseif ($leafName -ieq "SyrgridLite.exe") {
                        $violations.Add("Failed to locate .NET single-file bundle inside '$fullName': $($bundle.Error)")
                    }
                }
            }

            $LiteAuditReport.peFilesAudited = $peAuditedCount
            $LiteAuditReport.bundleEntriesAudited = $bundleEntryCount
            $LiteAuditReport.embeddedResourcesAudited = $embResCount
            $LiteAuditReport.allBundlePInvokeAudited = $appPInvokeCount
            $LiteAuditReport.topLevelPeApisAudited = $topLevelPInvokeCount
            $LiteAuditReport.opaqueResources = $opaqueResources.ToArray()
            $LiteAuditReport.exemptionsAuthenticodeVerified = $verifiedRuntimeSignatures.ToArray()
            foreach ($o in $opaqueResources) {
                $Warnings.Add("Opaque (encrypted/packed) resource not inspectable by static audit: '$($o.resource)' in '$($o.assembly)' ($($o.sizeBytes) bytes, SHA-256 $($o.sha256)).")
            }

            if (-not $foundLiteExe) {
                $violations.Add("Expected SyrgridLite.exe was not found inside SyrgridLite-Portable-win-x64.zip.")
            } elseif (-not $foundEngineInBundle) {
                $violations.Add("CoreForge.Engine.dll was not found inside SyrgridLite.exe single-file bundle (fail-closed).")
            }

            # Fail-Closed build-provenance.json check (missing = FAILED)
            $provEntry = $entries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "build-provenance.json" } | Select-Object -First 1
            if ($null -eq $provEntry) {
                $violations.Add("Lite ZIP is missing required build-provenance.json (fail-closed).")
            } else {
                $stream = $provEntry.Open()
                $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
                try { $liteProvJson = $reader.ReadToEnd() } finally { $reader.Dispose(); $stream.Dispose() }
                $liteProv = $liteProvJson | ConvertFrom-Json
                $ed = [string](Get-JsonProp -Object $liteProv -Name "edition" -Default "")
                $zeroDrv = [bool](Get-JsonProp -Object $liteProv -Name "zeroKernelDriver" -Default $false)
                $workerBundled = [bool](Get-JsonProp -Object $liteProv -Name "hardwareWorkerBundled" -Default $true)
                $pawnBundled = [bool](Get-JsonProp -Object $liteProv -Name "pawnIoBundled" -Default $true)

                $LiteAuditReport.zeroKernelDriverProvenance = ($ed -eq "Lite" -and $zeroDrv -and (-not $workerBundled) -and (-not $pawnBundled))
                if (-not $LiteAuditReport.zeroKernelDriverProvenance) {
                    $violations.Add("Lite build-provenance.json metadata flags failed zero-driver check.")
                }
            }
        } finally {
            $zip.Dispose()
        }

        $LiteAuditReport.violations = $violations.ToArray()
        if ($violations.Count -gt 0) {
            $LiteAuditReport.status = "FAILED"
            foreach ($v in $violations) { $Failures.Add($v) }
        } else {
            $LiteAuditReport.status = "PASSED"
        }
    }
}

# ==============================================================================
# Check 3: Host Machine Legacy Vulnerable-Driver Service Check (Read-Only)
# ==============================================================================
$LegacyDriverNames = @("WinRing0_1_2_0", "WinRing0", "RTCore64", "InpOutx64")
$DetectedDriverServices = New-Object System.Collections.Generic.List[object]
$HostDriverFailed = $false
# Windows services only exist on Windows; on other platforms this host check is reported as skipped
$HostServiceQuerySupported = $null -ne (Get-Command Get-Service -ErrorAction SilentlyContinue)

foreach ($svcName in $(if ($HostServiceQuerySupported) { $LegacyDriverNames } else { @() })) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($null -ne $svc) {
        foreach ($s in @($svc)) {
            $imgPath = $null
            $regKey = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)"
            if (Test-Path -LiteralPath $regKey) {
                $regProps = Get-ItemProperty -LiteralPath $regKey -ErrorAction SilentlyContinue
                if ($null -ne $regProps -and $null -ne $regProps.PSObject.Properties["ImagePath"]) {
                    $imgPath = [string]$regProps.ImagePath
                }
            }

            $linkedToSyrgrid = ($null -ne $imgPath -and $imgPath -imatch 'Syrgrid|CoreForge')
            $DetectedDriverServices.Add([ordered]@{
                name            = [string]$s.Name
                displayName     = [string]$s.DisplayName
                status          = [string]$s.Status
                imagePath       = $imgPath
                linkedToSyrgrid = $linkedToSyrgrid
            })

            if ($linkedToSyrgrid) {
                $HostDriverFailed = $true
                $Failures.Add("Legacy vulnerable driver service '$($s.Name)' references a Syrgrid/CoreForge path: '$imgPath'.")
            } else {
                $Warnings.Add("Legacy driver service '$($s.Name)' is registered on this host (Status=$($s.Status), ImagePath='$imgPath'); ImagePath does not reference Syrgrid/CoreForge (manual verification recommended).")
            }
        }
    }
}

$HostDriverReport = [ordered]@{
    status           = if (-not $HostServiceQuerySupported) { "SKIPPED_NOT_WINDOWS" } elseif ($HostDriverFailed) { "FAILED" } elseif ($DetectedDriverServices.Count -gt 0) { "WARN_NON_SYRGRID_PATH_PRESENT" } else { "PASSED" }
    queriedServices  = $LegacyDriverNames
    detectedServices = $DetectedDriverServices.ToArray()
}

# ==============================================================================
# Check 4: Optional PresentMon Benchmark Proof & Raw CSV SHA-256 Integrity Check
# ==============================================================================
$ProofReport = [ordered]@{
    status             = "SKIPPED"
    integrityScopeNote = "ProofSealSha256 is an unkeyed SHA-256 digest verifying report-to-CSV consistency (not a cryptographic anti-forgery signature)."
    proofPath          = $null
    sealValid          = $null
    expectedSealSha256 = $null
    actualSealSha256   = $null
    verdict            = $null
    hasAbaSandwich     = $null
    avgFpsDriftPercent = $null
    p99LowDriftPercent = $null
    csvFilesVerified   = @()
}

$NormalizedCsvInputs = New-Object System.Collections.Generic.List[string]
foreach ($rawCsvArg in @($CsvPaths)) {
    if ([string]::IsNullOrWhiteSpace($rawCsvArg)) { continue }
    if ((Test-Path -LiteralPath $rawCsvArg) -or ($rawCsvArg.IndexOf(',') -lt 0)) {
        $NormalizedCsvInputs.Add($rawCsvArg.Trim())
    } else {
        foreach ($part in $rawCsvArg.Split(',')) {
            if (-not [string]::IsNullOrWhiteSpace($part)) { $NormalizedCsvInputs.Add($part.Trim()) }
        }
    }
}

if ([string]::IsNullOrWhiteSpace($BenchmarkProofJson)) {
    if ($NormalizedCsvInputs.Count -gt 0) {
        $ProofReport.status = "FAILED"
        $Failures.Add("-CsvPaths was provided without -BenchmarkProofJson.")
    }
} else {
    if (-not (Test-Path -LiteralPath $BenchmarkProofJson -PathType Leaf)) {
        $ProofReport.status = "FAILED"
        $ProofReport.proofPath = $BenchmarkProofJson
        $Failures.Add("Benchmark proof JSON file not found: '$BenchmarkProofJson'.")
    } else {
        $resolvedProofPath = (Resolve-Path -LiteralPath $BenchmarkProofJson).ProviderPath
        $ProofReport.proofPath = $resolvedProofPath
        $proofFailed = $false

        $rawProofJson = Get-Content -LiteralPath $resolvedProofPath -Raw -Encoding UTF8
        $pack = $rawProofJson | ConvertFrom-Json

        $actualSeal = ([string](Get-JsonProp -Object $pack -Name "proofSealSha256" -Default "")).Trim().ToLowerInvariant()
        $ProofReport.actualSealSha256 = $actualSeal

        if (-not (Test-ValidSha256Hex -Candidate $actualSeal)) {
            $proofFailed = $true
            $ProofReport.sealValid = $false
            $Failures.Add("Benchmark proof pack contains missing or malformed proofSealSha256.")
        } else {
            $expectedSeal = Get-BenchmarkProofCanonicalSeal -Pack $pack
            $ProofReport.expectedSealSha256 = $expectedSeal
            $sealMatches = Test-ConstantTimeHexEquals -Left $expectedSeal -Right $actualSeal
            $ProofReport.sealValid = $sealMatches
            if (-not $sealMatches) {
                $proofFailed = $true
                $Failures.Add("ProofSealSha256 mismatch (expected $expectedSeal, actual $actualSeal). Report differs from canonical fields.")
            }
        }

        $rep = Get-JsonProp -Object $pack -Name "reproducibility"
        $runs = @(Get-JsonProp -Object $pack -Name "runs" -Default @())
        $verdict = [string](Get-JsonProp -Object $rep -Name "verdict" -Default "")
        $hasAba = [bool](Get-JsonProp -Object $rep -Name "hasAbaSandwich" -Default $false)
        $repAvgDrift = [double](Get-JsonProp -Object $rep -Name "avgFpsDriftPercent" -Default 999.0)
        $repLowDrift = [double](Get-JsonProp -Object $rep -Name "p99LowDriftPercent" -Default 999.0)

        $ProofReport.verdict = $verdict
        $ProofReport.hasAbaSandwich = $hasAba
        $ProofReport.avgFpsDriftPercent = $repAvgDrift
        $ProofReport.p99LowDriftPercent = $repLowDrift

        if ($verdict -ne "VerifiedReproducible") { $proofFailed = $true; $Failures.Add("Benchmark proof verdict is '$verdict' (expected 'VerifiedReproducible').") }
        if (-not $hasAba) { $proofFailed = $true; $Failures.Add("Benchmark proof pack does not form a valid A-B-A baseline sandwich (hasAbaSandwich=false).") }
        if ($repAvgDrift -gt 5.0 -or $repLowDrift -gt 5.0) { $proofFailed = $true; $Failures.Add(("Reported A-B-A baseline drift exceeds 5.0% gate (AvgFpsDrift={0:F2}%, P99LowDrift={1:F2}%)." -f $repAvgDrift, $repLowDrift)) }

        $baseTag = ([string](Get-JsonProp -Object $pack -Name "baselineModeTag" -Default "off")).Trim()
        $tunedTag = ([string](Get-JsonProp -Object $pack -Name "tunedModeTag" -Default "")).Trim()
        $baseIndices = New-Object System.Collections.Generic.List[int]
        $tunedIndices = New-Object System.Collections.Generic.List[int]
        $baseRuns = New-Object System.Collections.Generic.List[object]
        $seenRunShas = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

        for ($idx = 0; $idx -lt $runs.Count; $idx++) {
            $r = $runs[$idx]
            $rSha = ([string](Get-JsonProp -Object $r -Name "csvSha256" -Default "")).Trim().ToLowerInvariant()
            $rName = [string](Get-JsonProp -Object $r -Name "fileName" -Default "run-$idx.csv")
            if (-not (Test-ValidSha256Hex -Candidate $rSha)) {
                $proofFailed = $true; $Failures.Add("Run '$rName' inside proof pack has an invalid csvSha256.")
            } elseif (-not $seenRunShas.Add($rSha)) {
                $proofFailed = $true; $Failures.Add("Duplicate csvSha256 detected across runs in proof pack: $rSha.")
            }
            $rTag = ([string](Get-JsonProp -Object $r -Name "modeTag" -Default "")).Trim()
            if ($rTag -ieq $baseTag) { $baseIndices.Add($idx); $baseRuns.Add($r) }
            elseif ($rTag -ieq $tunedTag) { $tunedIndices.Add($idx) }
        }

        if ($baseRuns.Count -lt 2 -or $tunedIndices.Count -lt 1 -or $baseIndices[0] -ge $tunedIndices[0] -or $baseIndices[$baseIndices.Count - 1] -le $tunedIndices[$tunedIndices.Count - 1]) {
            $proofFailed = $true
            $Failures.Add("Independent run-sequence check failed: runs do not form an A1 -> B -> A2 baseline sandwich.")
        } else {
            $sumAvg = 0.0; $sumLow = 0.0
            $minAvg = [double]::PositiveInfinity; $maxAvg = [double]::NegativeInfinity
            $minLow = [double]::PositiveInfinity; $maxLow = [double]::NegativeInfinity
            foreach ($br in $baseRuns) {
                $a = [double](Get-JsonProp -Object $br -Name "avgFps" -Default 0.0)
                $l = [double](Get-JsonProp -Object $br -Name "onePercentLowP99Fps" -Default 0.0)
                $sumAvg += $a; $sumLow += $l
                if ($a -lt $minAvg) { $minAvg = $a }; if ($a -gt $maxAvg) { $maxAvg = $a }
                if ($l -lt $minLow) { $minLow = $l }; if ($l -gt $maxLow) { $maxLow = $l }
            }
            $meanAvg = $sumAvg / $baseRuns.Count
            $meanLow = $sumLow / $baseRuns.Count
            $calcAvgDrift = if ($meanAvg -gt 1e-9) { ($maxAvg - $minAvg) / $meanAvg * 100.0 } else { 999.0 }
            $calcLowDrift = if ($meanLow -gt 1e-9) { ($maxLow - $minLow) / $meanLow * 100.0 } else { 999.0 }
            if ($calcAvgDrift -gt 5.0001 -or $calcLowDrift -gt 5.0001) {
                $proofFailed = $true
                $Failures.Add(("Recomputed A1 vs A2 baseline drift exceeds 5.0% gate (AvgFps={0:F2}%, 1%LowP99={1:F2}%)." -f $calcAvgDrift, $calcLowDrift))
            }
        }

        if ($NormalizedCsvInputs.Count -gt 0) {
            $resolvedCsvFiles = New-Object System.Collections.Generic.List[string]
            foreach ($csvIn in $NormalizedCsvInputs) {
                if (Test-Path -LiteralPath $csvIn -PathType Container) {
                    foreach ($f in @(Get-ChildItem -LiteralPath $csvIn -Filter "*.csv" -File)) { $resolvedCsvFiles.Add($f.FullName) }
                } elseif (Test-Path -LiteralPath $csvIn -PathType Leaf) {
                    $resolvedCsvFiles.Add((Resolve-Path -LiteralPath $csvIn).ProviderPath)
                } elseif (Test-Path -Path $csvIn) {
                    foreach ($f in @(Get-Item -Path $csvIn)) { if (-not $f.PSIsContainer) { $resolvedCsvFiles.Add($f.FullName) } }
                } else {
                    $proofFailed = $true; $Failures.Add("Raw PresentMon CSV path not found: '$csvIn'.")
                }
            }

            $csvResults = New-Object System.Collections.Generic.List[object]
            foreach ($csvFile in $resolvedCsvFiles) {
                $leaf = [System.IO.Path]::GetFileName($csvFile)
                $actualCsvSha = Get-FileSha256Lower -LiteralPath $csvFile
                $matchedRun = $runs | Where-Object { ([string](Get-JsonProp -Object $_ -Name "fileName" -Default "")) -ieq $leaf } | Select-Object -First 1
                if ($null -eq $matchedRun) {
                    $matchedRun = $runs | Where-Object { Test-ConstantTimeHexEquals -Left ([string](Get-JsonProp -Object $_ -Name "csvSha256" -Default "")) -Right $actualCsvSha } | Select-Object -First 1
                }
                if ($null -eq $matchedRun) {
                    $proofFailed = $true; $Failures.Add("Raw CSV '$leaf' ($actualCsvSha) does not match any run in '$resolvedProofPath'.")
                    $csvResults.Add([ordered]@{ file = $leaf; actualSha256 = $actualCsvSha; expectedSha256 = $null; matchedRun = $null; verified = $false })
                } else {
                    $expectedCsvSha = ([string](Get-JsonProp -Object $matchedRun -Name "csvSha256" -Default "")).Trim().ToLowerInvariant()
                    $runOrder = [int](Get-JsonProp -Object $matchedRun -Name "orderIndex" -Default 0)
                    $hashOk = Test-ConstantTimeHexEquals -Left $expectedCsvSha -Right $actualCsvSha
                    if (-not $hashOk) { $proofFailed = $true; $Failures.Add("Raw CSV SHA-256 mismatch for '$leaf' (run #$runOrder): expected $expectedCsvSha, actual $actualCsvSha.") }
                    $csvResults.Add([ordered]@{ file = $leaf; actualSha256 = $actualCsvSha; expectedSha256 = $expectedCsvSha; matchedRun = $runOrder; verified = $hashOk })
                }
            }
            $ProofReport.csvFilesVerified = $csvResults.ToArray()
        }

        $ProofReport.status = if ($proofFailed) { "FAILED" } else { "PASSED" }
    }
}

$OverallPassed = ($Failures.Count -eq 0)

$SummaryObject = [ordered]@{
    overallPassed             = $OverallPassed
    verifiedAtUtc             = [System.DateTimeOffset]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ", $Inv)
    psVersion                 = $PSVersionTable.PSVersion.ToString()
    artifactsCheck            = $ArtifactsReport
    liteZeroDriverAudit       = $LiteAuditReport
    hostVulnerableDriverCheck = $HostDriverReport
    benchmarkProofCheck       = $ProofReport
    failures                  = $Failures.ToArray()
    warnings                  = $Warnings.ToArray()
}

if ($JsonOutput) {
    Write-Output ($SummaryObject | ConvertTo-Json -Depth 8)
} else {
    Write-Host "========================================================================"
    Write-Host " Syrgrid Static Release, Content-Level PE & Integrity Verifier (Read-Only)"
    Write-Host "========================================================================"
    Write-Host (" PowerShell : {0} | UTC : {1} | Audited files are never written to disk or loaded (zero Assembly.Load)" -f $SummaryObject.psVersion, $SummaryObject.verifiedAtUtc)
    Write-Host ""

    Write-Host ("[1/4] Release Artifact & SHA256SUMS Integrity : [{0}]" -f $ArtifactsReport.status)
    foreach ($f in @($ArtifactsReport.files)) {
        $tag = if ($f.hashMatched) { "PASS" } else { "FAIL" }
        Write-Host ("      [{0}] {1} -> {2}" -f $tag, $f.file, $f.actualSha256)
    }
    foreach ($a in @($ArtifactsReport.authenticode)) {
        $signerNote = if (-not [string]::IsNullOrWhiteSpace($a.signerSubject)) { " | Signer: $($a.signerSubject)" } else { " (Unsigned community build - disclosed honestly)" }
        Write-Host ("      [AUTH] {0} -> Status={1}{2}" -f $a.target, $a.status, $signerNote)
    }
    if ($null -ne $ArtifactsReport.workerPinVerified) {
        $pinTag = if ($ArtifactsReport.workerPinVerified) { "PASS" } else { "FAIL" }
        $hostBinNote = if ($ArtifactsReport.workerPinFoundInHost) { " + matched inside CoreForge.Host.dll" } else { " (build-provenance.json metadata only)" }
        Write-Host ("      [{0}] Pro HardwareWorker SHA-256 matches build-provenance.json{1}" -f $pinTag, $hostBinNote)
    }
    if ($null -ne $ArtifactsReport.setupPayloadVerified) {
        $setupTag = if ($ArtifactsReport.setupPayloadVerified) { "PASS" } else { "FAIL" }
        Write-Host ("      [{0}] Syrgrid-Setup-win-x64.exe embedded payload.zip verified in memory (LICENSE/NOTICES/Host/Worker parity)" -f $setupTag)
    }
    if ($null -ne $ArtifactsReport.signedManifestVerified) {
        $manTag = if ($ArtifactsReport.signedManifestVerified) { "PASS" } else { "FAIL" }
        Write-Host ("      [{0}] release-manifest.syrgm1 ES256 signature and on-disk asset SHA-256 bindings verified" -f $manTag)
    }

    Write-Host ""
    Write-Host ("[2/4] Syrgrid Lite Content-Level PE/Bundle Audit : [{0}]" -f $LiteAuditReport.status)
    if ($LiteAuditReport.status -eq "PASSED") {
        Write-Host ("      [PASS] Inspected {0} ZIP entries, {1} bundle entries, {2} PEs, {3} embedded resources, imports/P-Invokes of {4} bundled + {5} top-level PEs in memory: 0 kernel/EFI drivers (Subsystem=NATIVE/EFI / ntoskrnl), 0 PawnIO/unexpected embedded PEs, 0 listed injection/driver-install APIs" -f $LiteAuditReport.entryCount, $LiteAuditReport.bundleEntriesAudited, $LiteAuditReport.peFilesAudited, $LiteAuditReport.embeddedResourcesAudited, $LiteAuditReport.allBundlePInvokeAudited, $LiteAuditReport.topLevelPeApisAudited)
        foreach ($vs in @($LiteAuditReport.exemptionsAuthenticodeVerified)) {
            Write-Host ("      [PASS] Exempted '{0}' in {1}: Microsoft Authenticode verified in memory ({2}; signer '{3}'; root {4})" -f $vs.api, $vs.file, $vs.digestAlgorithm, $vs.signer, $vs.pinnedRootThumbprint)
        }
        if (@($LiteAuditReport.opaqueResources).Count -gt 0) {
            Write-Host ("      [INFO] {0} encrypted/packed resource(s) could not be inspected (see Warnings); static audit cannot prove their contents." -f @($LiteAuditReport.opaqueResources).Count)
        }
    }

    Write-Host ""
    Write-Host ("[3/4] Host Legacy Driver Service Path Check      : [{0}]" -f $HostDriverReport.status)
    if (-not $HostServiceQuerySupported) {
        Write-Host "      [SKIP] Windows services cannot be queried on this platform"
    } elseif ($HostDriverReport.detectedServices.Count -eq 0) {
        Write-Host "      [PASS] 0 legacy vulnerable driver services (WinRing0_1_2_0, RTCore64, InpOutx64) registered on host"
    } else {
        foreach ($ds in @($HostDriverReport.detectedServices)) {
            $dTag = if ($ds.linkedToSyrgrid) { "FAIL" } else { "INFO" }
            $dNote = if ($ds.linkedToSyrgrid) { "LINKED TO SYRGRID" } else { "ImagePath does not reference Syrgrid/CoreForge (manual audit recommended)" }
            Write-Host ("      [{0}] Service={1} | Status={2} | {3}" -f $dTag, $ds.name, $ds.status, $dNote)
        }
    }

    Write-Host ""
    Write-Host ("[4/4] PresentMon A-B-A Benchmark Integrity Check : [{0}]" -f $ProofReport.status)
    if ($ProofReport.status -ne "SKIPPED" -and $null -ne $ProofReport.expectedSealSha256) {
        $sealTag = if ($ProofReport.sealValid) { "PASS" } else { "FAIL" }
        Write-Host ("      [{0}] ProofSealSha256 (unkeyed integrity digest) : {1}" -f $sealTag, $ProofReport.actualSealSha256)
        Write-Host ("      [GATE] Verdict={0} | ABA={1} | AvgDrift={2:F2}% | P99LowDrift={3:F2}%" -f $ProofReport.verdict, $ProofReport.hasAbaSandwich, $ProofReport.avgFpsDriftPercent, $ProofReport.p99LowDriftPercent)
        foreach ($c in @($ProofReport.csvFilesVerified)) {
            $cTag = if ($c.verified) { "PASS" } else { "FAIL" }
            Write-Host ("      [{0}] Raw CSV Run #{1} ({2}) -> {3}" -f $cTag, $c.matchedRun, $c.file, $c.actualSha256)
        }
    }

    if ($Warnings.Count -gt 0) {
        Write-Host ""
        Write-Host "Warnings:"
        foreach ($w in $Warnings) { Write-Host "  [WARN] $w" }
    }

    if ($Failures.Count -gt 0) {
        Write-Host ""
        Write-Host "Failures:"
        foreach ($err in $Failures) { Write-Host "  [FAIL] $err" }
    }

    Write-Host "------------------------------------------------------------------------"
    if ($OverallPassed) {
        Write-Host " RESULT: VERIFICATION PASSED (Exit Code 0)"
    } else {
        Write-Host " RESULT: VERIFICATION FAILED (Exit Code 1)"
    }
    Write-Host "========================================================================"
}

if ($OverallPassed) { exit 0 } else { exit 1 }
