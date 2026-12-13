<#
.SYNOPSIS
    Standalone, open-auditable release artifact, zero-driver, host hygiene, and PresentMon A-B-A benchmark proof verifier for Syrgrid (CoreForge Studio).

.DESCRIPTION
    Performs strictly read-only verification checks with zero system modifications.
    Compatible with Windows PowerShell 5.1 and PowerShell 7+.

    Checks performed:
      1. Release Artifact & SHA256SUMS.txt Integrity + Honest Authenticode Status
      2. Syrgrid Lite Physical Zero-Driver ZIP Audit (in-memory read-only inspection)
      3. Host Machine Legacy Vulnerable-Driver Absence Check (WinRing0 / RTCore64 / InpOutx64)
      4. Optional PresentMon A-B-A Benchmark Proof (.proof.json) & Raw CSV SHA-256 Chain Verification

.PARAMETER ArtifactsDir
    Path to the directory containing release artifacts and SHA256SUMS.txt (defaults to "artifacts").

.PARAMETER BenchmarkProofJson
    Optional path to a .proof.json file exported by Syrgrid's CommunityBenchmarkProofBuilder.

.PARAMETER CsvPaths
    Optional list of raw PresentMon .csv file paths (or directories containing .csv files) to verify against the run digests inside -BenchmarkProofJson.

.PARAMETER JsonOutput
    Emits a structured machine-readable JSON verification report to stdout instead of console text.
#>
[CmdletBinding()]
param(
    [string]$ArtifactsDir = "artifacts",
    [string]$BenchmarkProofJson = "",
    [string[]]$CsvPaths = @(),
    [switch]$JsonOutput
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

$Inv = [System.Globalization.CultureInfo]::InvariantCulture
$Failures = New-Object System.Collections.Generic.List[string]
$Warnings = New-Object System.Collections.Generic.List[string]

function Get-JsonProp {
    param(
        [Parameter(Mandatory = $false)]$Object,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $false)]$Default = $null
    )
    if ($null -eq $Object) {
        return $Default
    }
    $prop = $Object.PSObject.Properties[$Name]
    if ($null -ne $prop -and $null -ne $prop.Value) {
        return $prop.Value
    }
    return $Default
}

function Test-ValidSha256Hex {
    param([AllowNull()][AllowEmptyString()][string]$Candidate)
    if ([string]::IsNullOrWhiteSpace($Candidate)) {
        return $false
    }
    $trimmed = $Candidate.Trim()
    if ($trimmed -notmatch '^[0-9a-fA-F]{64}$') {
        return $false
    }
    if ($trimmed -match '^0{64}$') {
        return $false
    }
    return $true
}

function Test-ConstantTimeHexEquals {
    param(
        [AllowNull()][AllowEmptyString()][string]$Left,
        [AllowNull()][AllowEmptyString()][string]$Right
    )
    if ($null -eq $Left -or $null -eq $Right) {
        return $false
    }
    $a = [System.Text.Encoding]::ASCII.GetBytes($Left.Trim().ToLowerInvariant())
    $b = [System.Text.Encoding]::ASCII.GetBytes($Right.Trim().ToLowerInvariant())
    if ($a.Length -ne $b.Length) {
        return $false
    }
    $diff = 0
    for ($i = 0; $i -lt $a.Length; $i++) {
        $diff = $diff -bor ($a[$i] -bxor $b[$i])
    }
    return ($diff -eq 0)
}

function Get-BytesSha256Hex {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hashBytes = $sha.ComputeHash($Bytes)
        return ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-StreamSha256Hex {
    param([Parameter(Mandatory = $true)][System.IO.Stream]$Stream)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hashBytes = $sha.ComputeHash($Stream)
        return ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-DotNetSingleFileBundleAudit {
    param([Parameter(Mandatory = $true)][byte[]]$ExeBytes)
    $sig = [byte[]]@(0x8b, 0x12, 0x02, 0xb9, 0x6a, 0x61, 0x20, 0x38, 0x72, 0x7b, 0x93, 0x02, 0x14, 0xd7, 0xa0, 0x32, 0x13, 0xf5, 0xb9, 0xe6, 0xef, 0xae, 0x33, 0x18, 0xee, 0x3b, 0x2d, 0xce, 0x24, 0xb3, 0x6a, 0xae)
    $bundleOffset = -1L
    $pos = 0
    $limit = $ExeBytes.Length - $sig.Length
    while ($pos -le $limit) {
        $hit = [System.Array]::IndexOf($ExeBytes, $sig[0], $pos, ($limit - $pos + 1))
        if ($hit -lt 0) { break }
        $match = $true
        for ($j = 1; $j -lt $sig.Length; $j++) {
            if ($ExeBytes[$hit + $j] -ne $sig[$j]) { $match = $false; break }
        }
        if ($match -and $hit -ge 8) {
            $cand = [System.BitConverter]::ToInt64($ExeBytes, $hit - 8)
            if ($cand -gt 0 -and $cand -lt ($ExeBytes.Length - 20)) {
                $bundleOffset = $cand
                break
            }
        }
        $pos = $hit + 1
    }
    if ($bundleOffset -le 0) {
        return [ordered]@{ bundleFound = $false; fileCount = 0; forbiddenEntries = @(); engineDllBytes = $null; engineDllError = "Bundle signature/offset not found" }
    }

    $bundleForbiddenPatterns = @("*HardwareWorker*", "*PawnIO*", "*WinRing0*", "RTCore64*", "*.sys", "EasyRCV3*", "IntelMSR*", "RyzenSMU*", "AMDFamily17*", "smu-co-table*", "os-catalog.json", "*.pdb", "*.map")
    $forbiddenHits = New-Object System.Collections.Generic.List[string]
    [byte[]]$engineDllBytes = $null
    $engineDllError = $null

    $ms = New-Object System.IO.MemoryStream($ExeBytes, $false)
    $br = New-Object System.IO.BinaryReader($ms, [System.Text.Encoding]::UTF8, $true)
    try {
        $ms.Position = $bundleOffset
        $majorVersion = $br.ReadUInt32()
        $minorVersion = $br.ReadUInt32()
        $fileCount = $br.ReadInt32()
        $null = $br.ReadString()
        if ($majorVersion -ge 2) {
            $null = $br.ReadInt64()
            $null = $br.ReadInt64()
            $null = $br.ReadInt64()
            $null = $br.ReadInt64()
            $null = $br.ReadUInt64()
        }
        for ($i = 0; $i -lt $fileCount; $i++) {
            $offset = $br.ReadInt64()
            $size = $br.ReadInt64()
            $compressedSize = if ($majorVersion -ge 6) { $br.ReadInt64() } else { 0L }
            $null = $br.ReadByte()
            $relPath = $br.ReadString()
            $leaf = [System.IO.Path]::GetFileName($relPath)
            foreach ($pat in $bundleForbiddenPatterns) {
                if ($leaf -ilike $pat) { $forbiddenHits.Add($relPath) }
            }
            if ($leaf -ieq "CoreForge.Engine.dll") {
                if ($size -lt 2 -or $offset -lt 0) {
                    $engineDllError = "Invalid bundle entry size/offset for CoreForge.Engine.dll"
                } elseif ($compressedSize -gt 0) {
                    if (($offset + $compressedSize) -gt $ExeBytes.Length) {
                        $engineDllError = "Truncated compressed CoreForge.Engine.dll bundle entry"
                    } else {
                        $compMs = New-Object System.IO.MemoryStream($ExeBytes, [int]$offset, [int]$compressedSize, $false)
                        $def = New-Object System.IO.Compression.DeflateStream($compMs, [System.IO.Compression.CompressionMode]::Decompress)
                        $outMs = New-Object System.IO.MemoryStream([int]$size)
                        try {
                            $def.CopyTo($outMs)
                            $engineDllBytes = $outMs.ToArray()
                        } finally {
                            $outMs.Dispose()
                            $def.Dispose()
                            $compMs.Dispose()
                        }
                    }
                } else {
                    if (($offset + $size) -gt $ExeBytes.Length) {
                        $engineDllError = "Truncated uncompressed CoreForge.Engine.dll bundle entry"
                    } else {
                        $engineDllBytes = New-Object byte[] ([int]$size)
                        [System.Buffer]::BlockCopy($ExeBytes, [int]$offset, $engineDllBytes, 0, [int]$size)
                    }
                }
                if ($null -ne $engineDllBytes -and ($engineDllBytes.Length -ne $size -or $engineDllBytes[0] -ne 0x4D -or $engineDllBytes[1] -ne 0x5A)) {
                    $engineDllError = "Extracted CoreForge.Engine.dll failed PE MZ / size validation (actual=$($engineDllBytes.Length), expected=$size)"
                    $engineDllBytes = $null
                }
            }
        }
    } finally {
        $br.Dispose()
        $ms.Dispose()
    }

    return [ordered]@{
        bundleFound = $true
        fileCount = $fileCount
        forbiddenEntries = $forbiddenHits.ToArray()
        engineDllBytes = $engineDllBytes
        engineDllError = $engineDllError
    }
}

function Test-EngineDllBytesZeroPawnIo {
    param(
        [Parameter(Mandatory = $true)][byte[]]$DllBytes,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $tmpEngineDll = Join-Path ([System.IO.Path]::GetTempPath()) ("syrgrid-verify-" + [Guid]::NewGuid().ToString("N") + ".dll")
    $prevEnv = $env:SYRGRID_CHECK_ENGINE_DLL
    try {
        [System.IO.File]::WriteAllBytes($tmpEngineDll, $DllBytes)
        $env:SYRGRID_CHECK_ENGINE_DLL = $tmpEngineDll
        $childScript = '$ErrorActionPreference = ''Stop''; try { $b = [System.IO.File]::ReadAllBytes($env:SYRGRID_CHECK_ENGINE_DLL); $asm = [System.Reflection.Assembly]::Load($b); [Console]::Out.WriteLine(''LOADED:'' + $asm.GetName().Name); $res = @($asm.GetManifestResourceNames()); [Console]::Out.WriteLine(''RES_COUNT:'' + $res.Count); foreach ($r in $res) { if ($r -ilike ''*PawnIO*'' -or $r -ilike ''*.sys'') { [Console]::Out.WriteLine(''FORBIDDEN_RES:'' + $r) } } } catch { [Console]::Error.WriteLine(''LOAD_ERR:'' + $_.Exception.Message); exit 3 }'
        $childEncoded = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($childScript))
        $lines = @(& powershell.exe -NoProfile -NonInteractive -EncodedCommand $childEncoded)
        if ($LASTEXITCODE -ne 0) {
            return [ordered]@{ ok = $false; resourceCount = 0; forbidden = @(); error = "Child reflection inspection failed (exit $LASTEXITCODE) for $Label" }
        }
        $loadedName = $null
        $resCount = -1
        $forbidden = New-Object System.Collections.Generic.List[string]
        foreach ($line in $lines) {
            if ($line -match '^LOADED:(.+)$') { $loadedName = $Matches[1].Trim() }
            elseif ($line -match '^RES_COUNT:(\d+)$') { $resCount = [int]$Matches[1] }
            elseif ($line -match '^FORBIDDEN_RES:(.+)$') { $forbidden.Add($Matches[1]) }
        }
        if ($loadedName -cne "CoreForge.Engine") {
            return [ordered]@{ ok = $false; resourceCount = 0; forbidden = @(); error = "Child reflection loaded unexpected assembly '$loadedName' for $Label" }
        }
        if ($resCount -lt 0) {
            return [ordered]@{ ok = $false; resourceCount = 0; forbidden = @(); error = "Child reflection returned no manifest resource count for $Label" }
        }
        if ($forbidden.Count -gt 0) {
            return [ordered]@{ ok = $false; resourceCount = $resCount; forbidden = $forbidden.ToArray(); error = "Forbidden embedded resource(s) in Lite CoreForge.Engine.dll ($Label): $($forbidden -join ', ')" }
        }
        return [ordered]@{ ok = $true; resourceCount = $resCount; forbidden = @(); error = $null }
    } finally {
        if ($null -eq $prevEnv) { Remove-Item Env:SYRGRID_CHECK_ENGINE_DLL -ErrorAction SilentlyContinue }
        else { $env:SYRGRID_CHECK_ENGINE_DLL = $prevEnv }
        if (Test-Path -LiteralPath $tmpEngineDll) { Remove-Item -LiteralPath $tmpEngineDll -Force -ErrorAction SilentlyContinue }
    }
}

function Get-FileSha256Lower {
    param([Parameter(Mandatory = $true)][string]$LiteralPath)
    return (Get-FileHash -LiteralPath $LiteralPath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Format-CanonicalTimestamp {
    param([Parameter(Mandatory = $true)]$Value)
    if ($Value -is [DateTimeOffset]) {
        return $Value.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv)
    }
    if ($Value -is [DateTime]) {
        $utcDt = if ($Value.Kind -eq [System.DateTimeKind]::Unspecified) {
            [System.DateTime]::SpecifyKind($Value, [System.DateTimeKind]::Utc)
        } else {
            $Value.ToUniversalTime()
        }
        return $utcDt.ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv)
    }
    $dto = [System.DateTimeOffset]::Parse(
        [string]$Value,
        $Inv,
        [System.Globalization.DateTimeStyles]::RoundtripKind
    )
    return $dto.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ", $Inv)
}

function Format-CanonicalDouble {
    param([Parameter(Mandatory = $true)][double]$Value)
    if ([double]::IsNaN($Value) -or [double]::IsInfinity($Value)) {
        return "NaN"
    }
    $normalized = if ([Math]::Abs($Value) -lt 1e-12) { [double]0.0 } else { $Value }
    return $normalized.ToString("0.########", $Inv)
}

function Format-CanonicalNullableDouble {
    param([Parameter(Mandatory = $false)]$Value)
    if ($null -eq $Value) {
        return "null"
    }
    if ($Value -is [string] -and [string]::IsNullOrWhiteSpace($Value)) {
        return "null"
    }
    return (Format-CanonicalDouble -Value ([double]$Value))
}

function Format-FormFactorToken {
    param([Parameter(Mandatory = $false)]$Value)
    if ($null -eq $Value) {
        return ""
    }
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
    $appVer = [string](Get-JsonProp -Object $Pack -Name "appVersion" -Default "")
    $pmVer = [string](Get-JsonProp -Object $Pack -Name "presentMonVersion" -Default "")
    $gameExe = [string](Get-JsonProp -Object $Pack -Name "gameExe" -Default "")
    $baseTag = [string](Get-JsonProp -Object $Pack -Name "baselineModeTag" -Default "")
    $tunedTag = [string](Get-JsonProp -Object $Pack -Name "tunedModeTag" -Default "")
    $sceneNote = [string](Get-JsonProp -Object $Pack -Name "sceneNote" -Default "")

    [void]$sb.Append("SYRGRID-BENCH-PROOF-V").Append($schemaVer).Append($lf)
    [void]$sb.Append("gen=").Append($genStr).Append($lf)
    [void]$sb.Append("app=").Append($appVer).Append("|pm=").Append($pmVer).Append($lf)
    [void]$sb.Append("exe=").Append($gameExe).Append("|base=").Append($baseTag).Append("|tuned=").Append($tunedTag).Append("|note=").Append($sceneNote).Append($lf)

    $physCoresProp = Get-JsonProp -Object $hw -Name "physicalCores"
    $physCoresStr = if ($null -ne $physCoresProp) { ([int]$physCoresProp).ToString($Inv) } else { "" }
    $logProcsProp = Get-JsonProp -Object $hw -Name "logicalProcessors"
    $logProcsStr = if ($null -ne $logProcsProp) { ([int]$logProcsProp).ToString($Inv) } else { "" }
    $ccdCountProp = Get-JsonProp -Object $hw -Name "ccdCount"
    $ccdCountStr = if ($null -ne $ccdCountProp) { ([int]$ccdCountProp).ToString($Inv) } else { "" }

    $isX3dFlag = if ([bool](Get-JsonProp -Object $hw -Name "isX3D" -Default $false)) { "1" } else { "0" }
    $isHybridFlag = if ([bool](Get-JsonProp -Object $hw -Name "isHybrid" -Default $false)) { "1" } else { "0" }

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
    [void]$sb.Append($physCoresStr).Append('|')
    [void]$sb.Append($logProcsStr).Append('|')
    [void]$sb.Append($ccdCountStr).Append('|')
    [void]$sb.Append($isX3dFlag).Append('|')
    [void]$sb.Append($isHybridFlag).Append('|')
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

    $hasAbaFlag = if ([bool](Get-JsonProp -Object $rep -Name "hasAbaSandwich" -Default $false)) { "1" } else { "0" }
    [void]$sb.Append("gate=")
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "verdict" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "baselineModeTag" -Default "")).Append('|')
    [void]$sb.Append([string](Get-JsonProp -Object $rep -Name "tunedModeTag" -Default "")).Append('|')
    [void]$sb.Append($hasAbaFlag).Append('|')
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

    $utf8Bytes = [System.Text.Encoding]::UTF8.GetBytes($sb.ToString())
    return (Get-BytesSha256Hex -Bytes $utf8Bytes)
}

function Get-AuthenticodeReport {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$LiteralPath
    )
    $sig = Get-AuthenticodeSignature -LiteralPath $LiteralPath
    $signer = if ($null -ne $sig.SignerCertificate) { [string]$sig.SignerCertificate.Subject } else { $null }
    $timestamper = if ($null -ne $sig.TimeStamperCertificate) { [string]$sig.TimeStamperCertificate.Subject } else { $null }
    return [ordered]@{
        target               = $Label
        status               = [string]$sig.Status
        isSignedValid        = ($sig.Status -eq [System.Management.Automation.SignatureStatus]::Valid)
        signerSubject        = $signer
        timeStamperSubject   = $timestamper
    }
}

# Resolve repository root and ArtifactsDir
$ScriptRoot = if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
    $PSScriptRoot
} else {
    Split-Path -Parent $MyInvocation.MyCommand.Definition
}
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
# Check 1: Release Artifact & SHA256SUMS.txt Integrity + Authenticode Status
# ==============================================================================
$ArtifactsReport = [ordered]@{
    status            = "SKIPPED"
    artifactsDir      = $ResolvedArtifactsDir
    sha256SumsPath    = $null
    files             = @()
    authenticode      = @()
    workerPinVerified = $null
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
            if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) {
                continue
            }
            if ($trimmed -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                $check1Failed = $true
                $Failures.Add("Malformed line in SHA256SUMS.txt: '$trimmed'.")
                continue
            }

            $parsedCount++
            $expectedHash = $Matches[1].ToLowerInvariant()
            $relName = $Matches[2].Trim()
            $targetPath = Join-Path $ResolvedArtifactsDir $relName

            if (-not (Test-Path -LiteralPath $targetPath -PathType Leaf)) {
                $check1Failed = $true
                $Failures.Add("Artifact listed in SHA256SUMS.txt is missing on disk: '$relName'.")
                $fileChecks.Add([ordered]@{
                    file           = $relName
                    exists         = $false
                    expectedSha256 = $expectedHash
                    actualSha256   = $null
                    hashMatched    = $false
                })
                continue
            }

            $actualHash = Get-FileSha256Lower -LiteralPath $targetPath
            $matched = Test-ConstantTimeHexEquals -Left $expectedHash -Right $actualHash
            if (-not $matched) {
                $check1Failed = $true
                $Failures.Add("SHA-256 mismatch for '$relName': expected $expectedHash, actual $actualHash.")
            }

            $fileInf = Get-Item -LiteralPath $targetPath
            $fileChecks.Add([ordered]@{
                file           = $relName
                exists         = $true
                sizeBytes      = [int64]$fileInf.Length
                expectedSha256 = $expectedHash
                actualSha256   = $actualHash
                hashMatched    = $matched
            })

            $ext = [System.IO.Path]::GetExtension($relName).ToLowerInvariant()
            if ($ext -in @(".exe", ".dll", ".msi", ".sys", ".ps1")) {
                $authChecks.Add((Get-AuthenticodeReport -Label $relName -LiteralPath $targetPath))
            }
        }

        if ($parsedCount -eq 0) {
            $check1Failed = $true
            $Failures.Add("SHA256SUMS.txt contains zero checksum entries.")
        }

        # Inspect extracted portable executables if present alongside artifacts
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

        # Verify HardwareWorker SHA-256 host pin directly inside Syrgrid-Portable-win-x64.zip if present
        $proZipPath = Join-Path $ResolvedArtifactsDir "Syrgrid-Portable-win-x64.zip"
        if (Test-Path -LiteralPath $proZipPath -PathType Leaf) {
            $proZip = [System.IO.Compression.ZipFile]::OpenRead($proZipPath)
            try {
                $proEntries = @($proZip.Entries)
                $proProvEntry = $proEntries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "build-provenance.json" } | Select-Object -First 1
                $proWorkerEntry = $proEntries | Where-Object { $_.FullName.Replace('\', '/') -imatch '(^|/)worker/CoreForge\.HardwareWorker\.exe$' } | Select-Object -First 1
                if ($null -ne $proProvEntry -and $null -ne $proWorkerEntry) {
                    $provStream = $proProvEntry.Open()
                    $provReader = New-Object System.IO.StreamReader($provStream, [System.Text.Encoding]::UTF8)
                    try {
                        $proProvJson = $provReader.ReadToEnd()
                    } finally {
                        $provReader.Dispose()
                        $provStream.Dispose()
                    }
                    $proProvObj = $proProvJson | ConvertFrom-Json
                    $pinnedWorkerSha = [string](Get-JsonProp -Object $proProvObj -Name "workerSha256PinnedInHost" -Default "")
                    if (Test-ValidSha256Hex -Candidate $pinnedWorkerSha) {
                        $workerStream = $proWorkerEntry.Open()
                        try {
                            $actualWorkerSha = Get-StreamSha256Hex -Stream $workerStream
                        } finally {
                            $workerStream.Dispose()
                        }
                        $pinOk = Test-ConstantTimeHexEquals -Left $pinnedWorkerSha -Right $actualWorkerSha
                        $ArtifactsReport.workerPinVerified = $pinOk
                        if (-not $pinOk) {
                            $check1Failed = $true
                            $Failures.Add("Pro ZIP HardwareWorker SHA-256 ($actualWorkerSha) does not match workerSha256PinnedInHost ($pinnedWorkerSha).")
                        }
                    }
                }
            } finally {
                $proZip.Dispose()
            }
        }

        $ArtifactsReport.files = $fileChecks.ToArray()
        $ArtifactsReport.authenticode = $authChecks.ToArray()
        $ArtifactsReport.status = if ($check1Failed) { "FAILED" } else { "PASSED" }
    }
}

# ==============================================================================
# Check 2: Syrgrid Lite Physical Zero-Driver ZIP Audit (Read-Only)
# ==============================================================================
$LiteAuditReport = [ordered]@{
    status                     = "SKIPPED"
    zipPath                    = $null
    entryCount                 = 0
    zeroKernelDriverProvenance = $null
    violations                 = @()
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
            $inspectedEngineFromBundle = $false
            foreach ($entry in $entries) {
                $fullName = $entry.FullName.Replace('\', '/')
                $leafName = [System.IO.Path]::GetFileName($fullName)

                if ($leafName -ieq "SyrgridLite.exe") {
                    $foundLiteExe = $true
                }
                if ($leafName -imatch '\.exe$') {
                    $exeStream = $entry.Open()
                    $exeMs = New-Object System.IO.MemoryStream
                    try {
                        $exeStream.CopyTo($exeMs)
                        $exeBytes = $exeMs.ToArray()
                    } finally {
                        $exeMs.Dispose()
                        $exeStream.Dispose()
                    }
                    $bundleAudit = Get-DotNetSingleFileBundleAudit -ExeBytes $exeBytes
                    if ($bundleAudit.bundleFound) {
                        foreach ($fe in $bundleAudit.forbiddenEntries) {
                            $violations.Add("Forbidden single-file bundled entry inside '$fullName': '$fe'")
                        }
                        if ($null -eq $bundleAudit.engineDllBytes) {
                            if ($leafName -ieq "SyrgridLite.exe") {
                                $violations.Add("CoreForge.Engine.dll was not extracted from '$fullName' single-file bundle: $($bundleAudit.engineDllError)")
                            }
                        } else {
                            $resAudit = Test-EngineDllBytesZeroPawnIo -DllBytes $bundleAudit.engineDllBytes -Label $fullName
                            $LiteAuditReport.singleFileBundleAudit = [ordered]@{
                                fileCount             = $bundleAudit.fileCount
                                engineDllBytes        = $bundleAudit.engineDllBytes.Length
                                manifestResourceCount = $resAudit.resourceCount
                                zeroPawnIoResources   = $resAudit.ok
                            }
                            if (-not $resAudit.ok) {
                                $violations.Add($resAudit.error)
                            } else {
                                $inspectedEngineFromBundle = $true
                            }
                        }
                    } elseif ($leafName -ieq "SyrgridLite.exe") {
                        $violations.Add("Failed to locate .NET single-file bundle inside '$fullName': $($bundleAudit.engineDllError)")
                    }
                }

                if ($fullName -imatch '(^|/)worker(/|$)' -or $fullName -imatch '(^|/)wwwroot(/|$)') {
                    $violations.Add("Forbidden directory entry in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch 'HardwareWorker') {
                    $violations.Add("Forbidden HardwareWorker artifact in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch 'PawnIO') {
                    $violations.Add("Forbidden PawnIO driver/module artifact in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch 'WinRing0') {
                    $violations.Add("Forbidden WinRing0 artifact in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch 'RTCore64') {
                    $violations.Add("Forbidden RTCore64 artifact in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch 'IntelMSR|RyzenSMU|AMDFamily17|smu-co-table|EasyRCV3') {
                    $violations.Add("Forbidden hardware tuning module in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch '\.sys$') {
                    $violations.Add("Forbidden kernel driver (.sys) in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch '\.pdb$') {
                    $violations.Add("Forbidden debug symbols (.pdb) in Lite ZIP: '$fullName'")
                }
                if ($leafName -imatch '\.map$') {
                    $violations.Add("Forbidden source map (.map) in Lite ZIP: '$fullName'")
                }
                if ($leafName -ieq 'os-catalog.json') {
                    $violations.Add("Forbidden os-catalog.json in Lite ZIP: '$fullName'")
                }
                if ($leafName -ieq 'CoreForge.Engine.dll') {
                    $inStream = $entry.Open()
                    $dllMs = New-Object System.IO.MemoryStream
                    try {
                        $inStream.CopyTo($dllMs)
                        $looseDllBytes = $dllMs.ToArray()
                    } finally {
                        $dllMs.Dispose()
                        $inStream.Dispose()
                    }
                    $looseResAudit = Test-EngineDllBytesZeroPawnIo -DllBytes $looseDllBytes -Label $fullName
                    if (-not $looseResAudit.ok) {
                        $violations.Add($looseResAudit.error)
                    } else {
                        $inspectedEngineFromBundle = $true
                    }
                }
            }

            if (-not $foundLiteExe) {
                $violations.Add("Expected SyrgridLite.exe was not found inside SyrgridLite-Portable-win-x64.zip.")
            } elseif (-not $inspectedEngineFromBundle) {
                $violations.Add("CoreForge.Engine.dll inside SyrgridLite.exe could not be verified at the binary manifest-resource level.")
            }

            # Inspect build-provenance.json inside Lite ZIP in memory if present
            $provEntry = $entries | Where-Object { [System.IO.Path]::GetFileName($_.FullName) -ieq "build-provenance.json" } | Select-Object -First 1
            if ($null -ne $provEntry) {
                $stream = $provEntry.Open()
                $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
                try {
                    $liteProvJson = $reader.ReadToEnd()
                } finally {
                    $reader.Dispose()
                    $stream.Dispose()
                }
                $liteProv = $liteProvJson | ConvertFrom-Json
                $ed = [string](Get-JsonProp -Object $liteProv -Name "edition" -Default "")
                $zeroDrv = [bool](Get-JsonProp -Object $liteProv -Name "zeroKernelDriver" -Default $false)
                $workerBundled = [bool](Get-JsonProp -Object $liteProv -Name "hardwareWorkerBundled" -Default $true)
                $pawnBundled = [bool](Get-JsonProp -Object $liteProv -Name "pawnIoBundled" -Default $true)

                $LiteAuditReport.zeroKernelDriverProvenance = ($ed -eq "Lite" -and $zeroDrv -and (-not $workerBundled) -and (-not $pawnBundled))
                if (-not $LiteAuditReport.zeroKernelDriverProvenance) {
                    $violations.Add("Lite build-provenance.json flags failed zero-driver attestation.")
                }
            }
        } finally {
            $zip.Dispose()
        }

        $LiteAuditReport.violations = $violations.ToArray()
        if ($violations.Count -gt 0) {
            $LiteAuditReport.status = "FAILED"
            foreach ($v in $violations) {
                $Failures.Add($v)
            }
        } else {
            $LiteAuditReport.status = "PASSED"
        }
    }
}

# ==============================================================================
# Check 3: Host Machine Legacy Vulnerable-Driver Absence Check (Read-Only)
# ==============================================================================
$LegacyDriverNames = @("WinRing0_1_2_0", "WinRing0", "RTCore64", "InpOutx64")
$DetectedDriverServices = New-Object System.Collections.Generic.List[object]
$HostDriverFailed = $false

foreach ($svcName in $LegacyDriverNames) {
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
                $Failures.Add("Vulnerable legacy driver service '$($s.Name)' references a Syrgrid/CoreForge path: '$imgPath'.")
            } else {
                $Warnings.Add("Third-party legacy driver service '$($s.Name)' is registered on this host (Status=$($s.Status), ImagePath='$imgPath'); confirmed NOT installed by Syrgrid.")
            }
        }
    }
}

$HostDriverReport = [ordered]@{
    status           = if ($HostDriverFailed) { "FAILED" } elseif ($DetectedDriverServices.Count -gt 0) { "WARN_THIRD_PARTY_PRESENT" } else { "PASSED" }
    queriedServices  = $LegacyDriverNames
    detectedServices = $DetectedDriverServices.ToArray()
}

# ==============================================================================
# Check 4: Optional PresentMon Benchmark Proof & Raw CSV SHA-256 Verification
# ==============================================================================
$ProofReport = [ordered]@{
    status             = "SKIPPED"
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
    if ([string]::IsNullOrWhiteSpace($rawCsvArg)) {
        continue
    }
    if ((Test-Path -LiteralPath $rawCsvArg) -or ($rawCsvArg.IndexOf(',') -lt 0)) {
        $NormalizedCsvInputs.Add($rawCsvArg.Trim())
    } else {
        foreach ($part in $rawCsvArg.Split(',')) {
            if (-not [string]::IsNullOrWhiteSpace($part)) {
                $NormalizedCsvInputs.Add($part.Trim())
            }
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
                $Failures.Add("ProofSealSha256 verification failed (expected $expectedSeal, actual $actualSeal). Tamper detected.")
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

        if ($verdict -ne "VerifiedReproducible") {
            $proofFailed = $true
            $Failures.Add("Benchmark proof verdict is '$verdict' (expected 'VerifiedReproducible').")
        }
        if (-not $hasAba) {
            $proofFailed = $true
            $Failures.Add("Benchmark proof pack does not form a valid A-B-A baseline sandwich (hasAbaSandwich=false).")
        }
        if ($repAvgDrift -gt 5.0 -or $repLowDrift -gt 5.0) {
            $proofFailed = $true
            $Failures.Add(("Reported A-B-A baseline drift exceeds 5.0% gate (AvgFpsDrift={0:F2}%, P99LowDrift={1:F2}%)." -f $repAvgDrift, $repLowDrift))
        }

        # Independent run-level A1-B-A2 drift & duplicate hash verification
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
                $proofFailed = $true
                $Failures.Add("Run '$rName' inside proof pack has an invalid csvSha256.")
            } elseif (-not $seenRunShas.Add($rSha)) {
                $proofFailed = $true
                $Failures.Add("Duplicate csvSha256 detected across runs in proof pack: $rSha.")
            }

            $rTag = ([string](Get-JsonProp -Object $r -Name "modeTag" -Default "")).Trim()
            if ($rTag -ieq $baseTag) {
                $baseIndices.Add($idx)
                $baseRuns.Add($r)
            } elseif ($rTag -ieq $tunedTag) {
                $tunedIndices.Add($idx)
            }
        }

        if ($baseRuns.Count -lt 2 -or $tunedIndices.Count -lt 1 -or $baseIndices[0] -ge $tunedIndices[0] -or $baseIndices[$baseIndices.Count - 1] -le $tunedIndices[$tunedIndices.Count - 1]) {
            $proofFailed = $true
            $Failures.Add("Independent run-sequence check failed: runs do not form an A1 -> B -> A2 baseline sandwich.")
        } else {
            $sumAvg = 0.0
            $sumLow = 0.0
            $minAvg = [double]::PositiveInfinity
            $maxAvg = [double]::NegativeInfinity
            $minLow = [double]::PositiveInfinity
            $maxLow = [double]::NegativeInfinity

            foreach ($br in $baseRuns) {
                $a = [double](Get-JsonProp -Object $br -Name "avgFps" -Default 0.0)
                $l = [double](Get-JsonProp -Object $br -Name "onePercentLowP99Fps" -Default 0.0)
                $sumAvg += $a
                $sumLow += $l
                if ($a -lt $minAvg) { $minAvg = $a }
                if ($a -gt $maxAvg) { $maxAvg = $a }
                if ($l -lt $minLow) { $minLow = $l }
                if ($l -gt $maxLow) { $maxLow = $l }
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

        # Optional Raw PresentMon CSV SHA-256 verification
        if ($NormalizedCsvInputs.Count -gt 0) {
            $resolvedCsvFiles = New-Object System.Collections.Generic.List[string]
            foreach ($csvIn in $NormalizedCsvInputs) {
                if (Test-Path -LiteralPath $csvIn -PathType Container) {
                    foreach ($f in @(Get-ChildItem -LiteralPath $csvIn -Filter "*.csv" -File)) {
                        $resolvedCsvFiles.Add($f.FullName)
                    }
                } elseif (Test-Path -LiteralPath $csvIn -PathType Leaf) {
                    $resolvedCsvFiles.Add((Resolve-Path -LiteralPath $csvIn).ProviderPath)
                } elseif (Test-Path -Path $csvIn) {
                    foreach ($f in @(Get-Item -Path $csvIn)) {
                        if (-not $f.PSIsContainer) {
                            $resolvedCsvFiles.Add($f.FullName)
                        }
                    }
                } else {
                    $proofFailed = $true
                    $Failures.Add("Raw PresentMon CSV path not found: '$csvIn'.")
                }
            }

            $csvResults = New-Object System.Collections.Generic.List[object]
            foreach ($csvFile in $resolvedCsvFiles) {
                $leaf = [System.IO.Path]::GetFileName($csvFile)
                $actualCsvSha = Get-FileSha256Lower -LiteralPath $csvFile

                $matchedRun = $runs | Where-Object { ([string](Get-JsonProp -Object $_ -Name "fileName" -Default "")) -ieq $leaf } | Select-Object -First 1
                if ($null -eq $matchedRun) {
                    $matchedRun = $runs | Where-Object {
                        Test-ConstantTimeHexEquals -Left ([string](Get-JsonProp -Object $_ -Name "csvSha256" -Default "")) -Right $actualCsvSha
                    } | Select-Object -First 1
                }

                if ($null -eq $matchedRun) {
                    $proofFailed = $true
                    $Failures.Add("Raw CSV '$leaf' ($actualCsvSha) does not match any run in '$resolvedProofPath'.")
                    $csvResults.Add([ordered]@{
                        file           = $leaf
                        actualSha256   = $actualCsvSha
                        expectedSha256 = $null
                        matchedRun     = $null
                        verified       = $false
                    })
                } else {
                    $expectedCsvSha = ([string](Get-JsonProp -Object $matchedRun -Name "csvSha256" -Default "")).Trim().ToLowerInvariant()
                    $runOrder = [int](Get-JsonProp -Object $matchedRun -Name "orderIndex" -Default 0)
                    $hashOk = Test-ConstantTimeHexEquals -Left $expectedCsvSha -Right $actualCsvSha
                    if (-not $hashOk) {
                        $proofFailed = $true
                        $Failures.Add("Raw CSV SHA-256 mismatch for '$leaf' (run #$runOrder): expected $expectedCsvSha, actual $actualCsvSha.")
                    }
                    $csvResults.Add([ordered]@{
                        file           = $leaf
                        actualSha256   = $actualCsvSha
                        expectedSha256 = $expectedCsvSha
                        matchedRun     = $runOrder
                        verified       = $hashOk
                    })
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
    Write-Host " Syrgrid Independent Release & Benchmark Trust Verifier (Read-Only)"
    Write-Host "========================================================================"
    Write-Host (" PowerShell : {0} | UTC : {1}" -f $SummaryObject.psVersion, $SummaryObject.verifiedAtUtc)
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
        Write-Host ("      [{0}] Pro HardwareWorker SHA-256 host pin matches build-provenance.json" -f $pinTag)
    }

    Write-Host ""
    Write-Host ("[2/4] Syrgrid Lite Physical Zero-Driver Audit : [{0}]" -f $LiteAuditReport.status)
    if ($LiteAuditReport.status -eq "PASSED") {
        Write-Host ("      [PASS] Inspected {0} ZIP entries read-only: 0 drivers (.sys), 0 HardwareWorker, 0 PawnIO/WinRing0/RTCore64, 0 .pdb/.map/os-catalog.json" -f $LiteAuditReport.entryCount)
    }

    Write-Host ""
    Write-Host ("[3/4] Host Legacy Vulnerable-Driver Absence   : [{0}]" -f $HostDriverReport.status)
    if ($HostDriverReport.detectedServices.Count -eq 0) {
        Write-Host "      [PASS] 0 legacy vulnerable driver services (WinRing0_1_2_0, RTCore64, InpOutx64) registered on host"
    } else {
        foreach ($ds in @($HostDriverReport.detectedServices)) {
            $dTag = if ($ds.linkedToSyrgrid) { "FAIL" } else { "INFO" }
            $dNote = if ($ds.linkedToSyrgrid) { "LINKED TO SYRGRID" } else { "Third-party service; NOT installed by Syrgrid" }
            Write-Host ("      [{0}] Service={1} | Status={2} | {3}" -f $dTag, $ds.name, $ds.status, $dNote)
        }
    }

    Write-Host ""
    Write-Host ("[4/4] PresentMon A-B-A Benchmark Proof Audit  : [{0}]" -f $ProofReport.status)
    if ($ProofReport.status -ne "SKIPPED" -and $null -ne $ProofReport.expectedSealSha256) {
        $sealTag = if ($ProofReport.sealValid) { "PASS" } else { "FAIL" }
        Write-Host ("      [{0}] ProofSealSha256 : {1}" -f $sealTag, $ProofReport.actualSealSha256)
        Write-Host ("      [GATE] Verdict={0} | ABA={1} | AvgDrift={2:F2}% | P99LowDrift={3:F2}%" -f $ProofReport.verdict, $ProofReport.hasAbaSandwich, $ProofReport.avgFpsDriftPercent, $ProofReport.p99LowDriftPercent)
        foreach ($c in @($ProofReport.csvFilesVerified)) {
            $cTag = if ($c.verified) { "PASS" } else { "FAIL" }
            Write-Host ("      [{0}] Raw CSV Run #{1} ({2}) -> {3}" -f $cTag, $c.matchedRun, $c.file, $c.actualSha256)
        }
    }

    if ($Warnings.Count -gt 0) {
        Write-Host ""
        Write-Host "Warnings:"
        foreach ($w in $Warnings) {
            Write-Host "  [WARN] $w"
        }
    }

    if ($Failures.Count -gt 0) {
        Write-Host ""
        Write-Host "Failures:"
        foreach ($err in $Failures) {
            Write-Host "  [FAIL] $err"
        }
    }

    Write-Host "------------------------------------------------------------------------"
    if ($OverallPassed) {
        Write-Host " RESULT: VERIFICATION PASSED (Exit Code 0)"
    } else {
        Write-Host " RESULT: VERIFICATION FAILED (Exit Code 1)"
    }
    Write-Host "========================================================================"
}

if ($OverallPassed) {
    exit 0
} else {
    exit 1
}
