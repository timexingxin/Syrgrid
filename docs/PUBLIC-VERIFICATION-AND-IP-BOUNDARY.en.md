<p><kbd><a href="../README.en.md">← Back to Home</a></kbd> &nbsp; <a href="./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md">简体中文</a> · <strong>English</strong></p>

# Syrgrid (v1.8.5) Public Verifiable Trust Evidence, Code-Signing Runbook &amp; Commercial IP Boundary Specification

Syrgrid is a **closed-source commercial hardware tuning and user-mode game scheduling workbench** for desktop and mobile Windows PCs (with an integrated preset-verification and benchmark proof ecosystem). For a closed-source system utility that interacts with OS scheduling or low-level hardware, both extremes—"demanding blind user trust" and "open-sourcing proprietary commercial algorithms"—are unacceptable.

This document establishes Syrgrid's **"Verifiable Trust Without IP Leakage"** engineering standard: it defines the exact line between **publicly auditable system-call boundaries, pinned binary hashes, test attestations, and black-box verification procedures** on one side, and **strictly confidential commercial intellectual property** (scoring weights, firmware encoding tables, and cryptographic private keys) on the other, followed by our production **Authenticode Code-Signing &amp; Black-Box Security Audit Runbook**.

Related documents:
- Project Overview Home: [../README.en.md](../README.en.md) (简体中文: [../README.md](../README.md))
- Security Architecture &amp; Privilege Boundary Disclosure: [../SECURITY-AND-TRUST.en.md](../SECURITY-AND-TRUST.en.md)
- Multi-Platform Hardware &amp; Anticheat Compatibility Matrix: [./HARDWARE-COMPATIBILITY-MATRIX.en.md](./HARDWARE-COMPATIBILITY-MATRIX.en.md)
- Reproducible Game Benchmark SOP &amp; Open Beta Protocol: [./BENCHMARK-AND-BETA-PROTOCOL.en.md](./BENCHMARK-AND-BETA-PROTOCOL.en.md)

---

## 1. Public Verifiable Trust Surface vs. Closed-Source Commercial IP Boundary

When publishing technical whitepapers, release notes, community responses, public verifiers, or third-party security audit packages, all contributors and release pipelines enforce the boundary table below:

| Domain | Publicly Disclosed &amp; Independently Verifiable Surface | Strictly Closed-Source Commercial IP Red Line (Never Disclosed) |
|---|---|---|
| **1. Game Core Scheduling (5-Tier Core Scheduler 2.0)** | Behavioral contracts of all 5 tiers (`G0 / S1 / D2 / X3 / P0`), complete inventory of documented Windows user-mode APIs invoked, zero-injection / zero-memory-access anticheat guarantees, live heterogeneous core assignments (directly observable via Task Manager / System Informer), and raw PresentMon A-B-A `.csv` captures. | Internal **weight coefficients of the hybrid CPPC + measured silicon-quality scoring formula**, thermal-distance penalty coefficients, **EWMA thread-role tracker smoothing constants (`Alpha`) / challenger spike hysteresis thresholds**, primary/secondary lead anti-swap state-transition matrices, and C# core scheduling source code. |
| **2. CPU / DDR5 Low-Level Hardware Tuning** | Sole open-source signed kernel driver **PawnIO** and its pinned SHA-256 digests, Intel's 13 documented architectural allowlisted MSR addresses (`0x150`–`0x651`) and lock-bit exclusion rules (never setting `0x610[63]` or `0x1A2[30]`), pre-write snapshot paths, 45-second boot circuit breaker (`cpu-applying.sentinel`), and voltage/thermal safety ceilings. | **Calibrated AMD RSMU / MP1 private command mapping tables**, **`AMD_ACPI` APCB firmware token ID dictionaries and discrete encoding tables** (`smu-co-table*.json` files are stripped from release disk outputs), DDR5 secondary/tertiary timing synthesis weights, and silicon binning models. |
| **3. Native GPU Overclocking &amp; Thermal Control** | Pure user-mode dual-channel architecture (invoking OS-installed, NVIDIA-signed `nvapi64.dll` and `nvml.dll` exclusively, zero `RTCore64.sys`), mandatory `>= 85°C -> 100%` hardware thermal override, automatic VBIOS fan handoff on exit, `< 100%` downward power capping mechanics on locked VBIOSes, and 45-second `StartupGpuGuard` TDR event triggers (`Event ID 4101 / 14 / 153`). | Undocumented low-level query ID tables, cross-generation offset compensation internals, and automated V-F curve sweet-spot search heuristics. |
| **4. Client Tamper Resistance, WebUI Bundle &amp; Licensing** | Dual-process privilege separation (`CoreForge.Host` vs. `HardwareWorker`), Named Pipe `BUILTIN\Administrators` + `NT AUTHORITY\SYSTEM` DACL boundary, host-pinned `HardwareWorker` SHA-256 verification, honest disclosure of `EmbeddedWebUi.pak` in-memory loading and physical offline reverse-engineering limits, and asymmetric `ES256` public-key verification model. | **`EmbeddedWebUi.pak` per-build dynamic key masks and key-derivation source**, commercial IL obfuscator policy rules (`-ObfuscatorCommand` configs), licensing and official preset-signing **Private Keys, revocation fingerprinting logic, and backend license-issuer code**. |
| **5. Build Artifacts, Test Attestations &amp; Benchmark Proofs** | Per-release `SHA256SUMS.txt` and `build-provenance.json` (Git commit, .NET SDK, hardening flags, file SHA-256 list), Lite zero-driver packaging assertions, `1,500+` automated test domain counts and CI pass attestations, PresentMon proof JSON schema, and standalone `.csv` / `ProofSealSha256` verification script. | `.pdb` debug symbols, `.xml` doc comments, frontend `.map` sourcemaps, local developer build-path mappings, and internal test project source code. |

---

## 2. Publicly Auditable Technical Evidence Inventory

Without needing access to Syrgrid's source repository, any independent security researcher can audit all five public commitments below directly against PE Import Tables, provenance manifests, and OS monitoring tools.

### 2.1 Complete Win32 / NT Native System-Call Inventory (Verifiable via PE Import Table)
`CoreForge.Engine` binds strictly to official Microsoft Windows system DLLs and NVIDIA-signed driver libraries. **Its PE Import Table contains zero `ReadProcessMemory`, zero `WriteProcessMemory`, zero `VirtualAllocEx`, zero `CreateRemoteThread`, zero `SetWindowsHookEx`, and zero graphics rendering pipeline hooks**:

| OS / Driver Module | Bound Documented API Scope | Purpose &amp; Privilege Boundary |
|---|---|---|
| `kernel32.dll` | `GetLogicalProcessorInformationEx`, `GetSystemCpuSetInformation`, `SetProcessDefaultCpuSets`, `GetProcessDefaultCpuSets`, `SetThreadSelectedCpuSets`, `GetThreadSelectedCpuSets`, `SetThreadIdealProcessorEx`, `SetThreadAffinityMask` (disabled by default for games), `SetPriorityClass`, `SetThreadPriority`, `SetProcessPriorityBoost`, `SetThreadPriorityBoost`, `SetProcessInformation` / `SetThreadInformation` (EcoQoS exemption &amp; memory page priority), `QueryThreadCycleTime`, `CreateJobObjectW` / `AssignProcessToJobObject` (auto-terminates Worker with Host), `GlobalMemoryStatusEx`, `GetSystemTimes` | Standard user-mode CPU topology discovery, non-intrusive soft `CpuSets` steering, process/thread QoS management, and child subprocess lifecycle containment. |
| `ntdll.dll` | `NtQueryTimerResolution`, `NtSetTimerResolution`, `NtSetInformationProcess` / `NtQueryInformationProcess` (I/O priority only), `NtQuerySystemInformation` (`SystemProcessInformation = 5` read-only thread cycle snapshots and `SystemMemoryListInformation = 80` read-only standby memory stats), `NtSetSystemInformation` (restricted strictly to `MemoryPurgeLowPriorityStandbyList = 5` and `MemoryPurgeStandbyList = 4`; **never calls `EmptyWorkingSet`**) | System timer wake-granularity maintenance, single-call low-overhead thread cycle telemetry, and two-stage non-evicting OS Standby List purging. |
| `gdi32.dll` | `D3DKMTGetProcessSchedulingPriorityClass`, `D3DKMTSetProcessSchedulingPriorityClass` | Adjusts target process scheduling priority class in the Windows WDDM GPU scheduler without touching the rendering pipeline. |
| `user32.dll` / `shell32.dll` | `EnumDisplayDevicesW`, `EnumDisplaySettingsExW`, `ChangeDisplaySettingsExW`, `SystemParametersInfoW` (snapshot-backed mouse/keyboard response parameters), `GetForegroundWindow`, `GetWindowThreadProcessId`, `SHQueryUserNotificationState` | Display peak refresh-rate diagnostics/configuration and fullscreen-exclusive D3D game detection to pause UI telemetry pumps automatically during gameplay. |
| `cfgmgr32.dll` / `setupapi.dll` / `pdh.dll` | `CM_Locate_DevNodeW`, `CM_Get_DevNode_Status`, `SetupDiGetClassDevsW`, `SetupDiEnumDeviceInfo`, `SetupDiGetDevicePropertyW`, `PdhOpenQueryW`, `PdhAddEnglishCounterW`, `PdhCollectQueryData` | Read-only enumeration of GPU/NIC PCIe link generation and lane width, device health codes, and GPU engine utilization counters. |
| `wintrust.dll` / `advapi32.dll` | `WinVerifyTrust` (`WINTRUST_ACTION_GENERIC_VERIFY_V2`), `OpenProcessToken`, `LookupPrivilegeValueW`, `AdjustTokenPrivileges` | Verifies Microsoft and publisher Authenticode signatures on embedded bootstrappers and update packages; acquires `SeProfileSingleProcessPrivilege` on demand for documented Standby List purging. |
| `nvapi64.dll` / `nvml.dll` (Pro only) | Dynamically resolves OS-installed, NVIDIA-signed driver libraries (clock offsets, power/thermal limits, V-F locks, fan curves, and NVAPI DRS 3D settings) | Pure user-mode native GPU overclocking and thermal management replacing vulnerable third-party `RTCore64.sys` drivers; Syrgrid Lite invokes zero `gpu.oc.*` write paths. |

### 2.2 Syrgrid Lite Zero-Driver ZIP Archive Attestation
`build-lite.ps1` enforces dual compile-time (`-p:SyrgridEdition=Lite`) and post-package (`Assert-LiteZeroDriverAndNoLeak` + `New-LitePortableZip` archive-entry scan) assertions. If any forbidden directory or filename pattern below appears in the Lite output folder or `SyrgridLite-Portable-win-x64.zip`, the build aborts immediately:
- Forbidden directories: `worker/`, `wwwroot/`
- Forbidden file patterns: `CoreForge.Host.exe`, `*HardwareWorker*`, `*PawnIO*`, `*WinRing0*`, `RTCore64*`, `*.sys`, `EasyRCV3*`, `os-catalog.json`, `IntelMSR.bin`, `RyzenSMU.bin`, `AMDFamily17.bin`, `smu-co-table*.json`, `*.pdb`, `*.xml`, `*.map`

In addition, `build-provenance.json` inside the Lite archive records machine-readable attestations (`edition: "Lite"`, `zeroKernelDriver: true`, `hardwareWorkerBundled: false`, `pawnIoBundled: false`), while `LiteRpcAllowlist` enforces server-side default-deny across every overclocking, firmware, stress-testing, and kernel-reservation RPC.

### 2.3 Pinned Embedded Binary SHA-256 Digests &amp; Build Provenance (`build-provenance.json`)
- **Pinned Third-Party Signed Binaries** (enforced in `AuthenticodeVerifier` via both 64-hex SHA-256 and `WinVerifyTrust` signer subject verification before execution):
  - `PawnIO_setup.exe` (Pro only, `CN=namazso.eu, O=namazso`): `1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032`
  - `MicrosoftEdgeWebview2Setup.exe` (`CN=Microsoft Corporation`): `32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4`
  - `IntelMSR.bin` (Pro only, `PawnIO.Modules 0.2.12`): `30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12`
- **Provenance Manifest Contract**: Every run of `build-portable.ps1`, `build-installer.ps1`, and `build-lite.ps1` emits UTF-8 (no-BOM) `SHA256SUMS.txt` and `build-provenance.json`. In Pro builds, `workerSha256PinnedInHost` records the exact `worker\CoreForge.HardwareWorker.exe` SHA-256 compiled into `CoreForge.Host.exe`; auditors can run `(Get-FileHash .\worker\CoreForge.HardwareWorker.exe -Algorithm SHA256).Hash.ToLower()` and match it directly against `build-provenance.json` to confirm anti-substitution binding.

### 2.4 `1,500+` Automated Regression Test Suite Breakdown &amp; CI Attestation
Without exposing proprietary source code, Syrgrid validates every safety guardrail and hardware boundary across two automated test projects (`CoreForge.Core.Tests` and `CoreForge.Engine.Tests`—comprising **70+ specialized test classes, 800+ `[Fact]`/`[Theory]` entry points, and `1,500+` runtime test cases**):

| Test Domain | Core Invariants Verified | Representative Test Suite Identifiers (Category Names Only) |
|---|---|---|
| **5-Tier Core Scheduler 2.0 Topologies &amp; Concurrency** | Single/Dual-CCD X3D, Zen 5 + Zen 5c, Intel 12th–14th Gen P+E, Core Ultra 3-tier hybrid, HT-less Arrow Lake, Lunar Lake `4P + 4 LP-E` anti-starvation, `BootReservedLps` fallback sanitization, and live soft-`CpuSets` dispatch/rollback | `ApexV9AndGentle2TopologyMatrixTests`, `PhaseV157SchedAndBenchmarkTests`, `FlexConcurrencyAndOptimizationEngineTests` |
| **Lite/Pro Physical Isolation &amp; Supply-Chain Hardening** | `LiteRpcAllowlist` default-deny enforcement, cross-edition update blocking, Named Pipe DACL tightening, `SYRGC1` zero-trust preset sandbox, `SYRGM1` manifest verification, HTTPS redirect-hop allowlisting, anti-SSRF DNS checks, and symlink/junction reparse-point defenses | `LiteEditionIsolationAndRpcTests`, `SecurityHardeningTests`, `SettingsAndUpdateTests`, `LicensingAndLiteAllowlistTests` |
| **Native NVIDIA GPU Safety Guards &amp; 45s TDR Breaker** | Clock/power/thermal hardware bounds, GDDR6X/GDDR7 `+1500 MHz` ECC regression alerts, `>= 85°C` full-fan override, `< 100%` downward power capping on locked VBIOSes, `gpu-applying.sentinel`, and `nvlddmkm` TDR recovery | `GpuSafetyGuardTests`, `GpuOverclockAndStartupGuardTests` |
| **Dual-Platform CPU / DDR5 Safety &amp; Crash Recovery** | AMD SMU / atomic `AMD_ACPI` transaction encoding, Intel 13 allowlisted MSR lock-bit masking, `cpu-applying.sentinel` 45-second boot breaker, DDR4 / soldered LPDDR5X hard blocks, mobile PMIC voltage clamping, and cross-reboot ticket recovery | `PhaseV16DualPlatformCpuOcTests`, `PhaseV14IntelOcWriteAndProtocolTests`, `DualPlatformMemoryOcTests`, `AutoOcRecoveryTests` |
| **Two-Stage Standby Memory Purge &amp; PreCache Coordination** | `MemoryPurgeLowPriorityStandbyList` Priority-0-first reclaim, 30-minute PreCache protection window, and deadlock/race-free `_cleanGate -> _stateGate` locking | `StandbyMemoryServiceTests`, `GamePreCacheServiceTests` |
| **PresentMon A-B-A Proof Seals &amp; OS Reinstall Isolation** | Dual-metric `P99 / P99.9` and slowest-`1%` calculation, A-B-A baseline drift gates, `ProofSealSha256` tamper detection, non-target partition staging isolation, USB formatting block, and lossless `EasyRC.INI` rollback | `PresentMonBenchmarkTests`, `OsReinstallDomainTests`, `OsReinstallAndDriverContinuityTests`, `InstallerSafetyTests` |

### 2.5 Reproducible Third-Party Black-Box Security Audit Steps (Sysinternals / VirusTotal)
Independent security researchers can execute the repository's standalone read-only verifier [`../tools/Verify-SyrgridTrust.ps1`](../tools/Verify-SyrgridTrust.ps1) (compatible with Windows PowerShell 5.1 and PowerShell 7+, zero system modifications) alongside the standardized black-box audit steps below:

```powershell
# One-command read-only audit of SHA256SUMS, Authenticode status, Lite zero-driver archive entries, and host vulnerable-driver absence (supports -JsonOutput)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .\artifacts
```

1. **Static Checksums, PE Import Table &amp; Multi-Engine Scan**:
   - Verify installer and portable archives against `SHA256SUMS.txt` using `Get-FileHash -Algorithm SHA256` and cross-check hashes on **VirusTotal**.
   - Inspect PE imports with `dumpbin /imports` or **PE-bear / CFF Explorer** to confirm zero `.sys` drivers and zero `HardwareWorker` in `SyrgridLite`, and zero `WinRing0` / `RTCore64.sys` in `Syrgrid Pro`.
2. **Sysinternals Process Monitor (`ProcMon.exe`) File &amp; Registry Audit**:
   - Filter `Process Name` to `SyrgridLite.exe`, `CoreForge.Host.exe`, and `CoreForge.HardwareWorker.exe` with `Operation` in `WriteFile`, `RegSetValue`, `RegCreateKey`, `Load Image`.
   - **Expected verifiable observations**:
     - Zero Syrgrid DLL `Load Image` events ever occur inside any target game process while Core Scheduler 2.0 is active;
     - Configuration files and pre-write snapshots write strictly under `%LOCALAPPDATA%\SyrgridLite\` or `%LOCALAPPDATA%\CoreForgeStudio\`;
     - System tuning `DryRun` produces **zero `RegSetValue` events**; `Apply` always writes a timestamped `.json` snapshot under `snapshots\` first, and `Rollback` restores exact prior registry values.
3. **Sysinternals Process Explorer / `accesschk.exe` Handle &amp; Pipe DACL Audit (Pro)**:
   - Inspect the Named Pipe DACL on `CoreForge.HardwareWorker.exe` via `accesschk64.exe -w \Device\NamedPipe\CoreForge*` (or Process Explorer -> *Security* tab): confirm read/write permissions belong exclusively to `BUILTIN\Administrators` and `NT AUTHORITY\SYSTEM`, blocking Medium-IL processes.
   - Toggle off hardware monitoring from Syrgrid Pro's top bar and confirm in Process Explorer that `CoreForge.HardwareWorker.exe` exits immediately and all `PawnIO` device handles drop to zero.
4. **Windows Firewall Air-Gap &amp; `TCPView.exe` Zero-Telemetry Audit**:
   - Monitor `SyrgridLite.exe` / `CoreForge.Host.exe` in `TCPView.exe` or Wireshark: with *Check for updates on startup* disabled, confirm **zero outbound TCP/UDP connections** across the entire session; block outbound traffic completely in Windows Firewall and confirm all monitoring, core scheduling, GPU tuning, `NativeMemBench`, and PresentMon proof exports function offline.

---

## 3. Production Authenticode Code-Signing Runbook

### 3.1 Critical Signing Order Invariant (Preserving `workerSha256PinnedInHost`)
`build-portable.ps1` and `build-installer.ps1` enforce a strict **Obfuscate -> Sign -> Pin Hash** build graph:
1. Compile `worker\CoreForge.HardwareWorker.exe` -> run optional `-ObfuscatorCommand` -> **Authenticode-sign `CoreForge.HardwareWorker.exe`** -> compute final post-signature `$workerExeSha256`;
2. Emit `$workerExeSha256` into temporary `BuildHardeningSecrets.g.cs` and compile it into `CoreForge.Host.exe` -> run optional `-ObfuscatorCommand` -> **Authenticode-sign `CoreForge.Host.exe`**;
3. Stage clean `Syrgrid-Portable-win-x64.zip` and embedded `payload.zip` -> compile single-file `Syrgrid-Setup-win-x64.exe` -> **Authenticode-sign `Syrgrid-Setup-win-x64.exe`** -> generate `SHA256SUMS.txt` and `build-provenance.json`.

> **Mandatory Operational Rule**: **Never re-sign `worker\CoreForge.HardwareWorker.exe` externally after `build-portable.ps1` or `build-installer.ps1` completes.** Post-build external signing alters the PE bytes and SHA-256 of `HardwareWorker.exe`, causing `CoreForge.Host.exe`'s runtime anti-substitution guard to reject the worker binary. Always pass signing parameters natively into the build scripts.

### 3.2 Option A: Hardware USB HSM Token / Windows Certificate Store (OV / EV Certificates)
For Certum, DigiCert, Sectigo, or SSL.com certificates stored on SafeNet / YubiKey hardware HSM tokens mapped into `Cert:\CurrentUser\My`:

```powershell
# 1. Locate the 40-character SHA-1 Thumbprint of the hardware token code-signing certificate
Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
    Select-Object Subject, Issuer, NotAfter, Thumbprint

# 2. Build and sign Syrgrid Pro (portable folder + Portable ZIP + single-file Setup.exe)
powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-installer.ps1 `
    -ArtifactsDir "artifacts" `
    -SignCertThumbprint "<40-HEX-CERT-THUMBPRINT>" `
    -TimestampUrl "http://timestamp.digicert.com"

# 3. Build and sign Syrgrid Lite (zero-driver portable folder + Lite Portable ZIP)
powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-lite.ps1 `
    -OutDir "artifacts\SyrgridLite-win-x64" `
    -ZipOutPath "artifacts\SyrgridLite-Portable-win-x64.zip" `
    -SignCertThumbprint "<40-HEX-CERT-THUMBPRINT>" `
    -TimestampUrl "http://timestamp.digicert.com"
```

### 3.3 Option B: Isolated CI Runner PFX Signing (Secret via Environment Variable Only)
`build-installer.ps1`, `build-portable.ps1`, and `build-lite.ps1` read the PFX password directly from `$env:SYRGRID_SIGN_PFX_PASSWORD` so credentials never appear in process command lines or CI logs:

```powershell
# Inject PFX password via runtime secret environment variable on an isolated release runner
$env:SYRGRID_SIGN_PFX_PASSWORD = "<RUNTIME_SECRET>"

powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-installer.ps1 `
    -SignPfxPath "C:\SecureVault\syrgrid-codesign.pfx" `
    -TimestampUrl "http://timestamp.digicert.com"

powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-lite.ps1 `
    -SignPfxPath "C:\SecureVault\syrgrid-codesign.pfx" `
    -TimestampUrl "http://timestamp.digicert.com"

Remove-Item Env:\SYRGRID_SIGN_PFX_PASSWORD -ErrorAction SilentlyContinue
```

### 3.4 Option C: Microsoft Artifact Signing (formerly Azure Trusted Signing; `Azure.CodeSigning.Dlib` Cloud HSM)
Microsoft **Artifact Signing** (the renamed Trusted Signing service) needs no physical USB token and chains to Microsoft root CAs. It signs through `signtool.exe` with `Azure.CodeSigning.Dlib.dll` and a `metadata.json` (`Endpoint`, `CodeSigningAccountName`, `CertificateProfileName`).

1. **Eligibility (per Microsoft's quickstart)**: Public Trust certificates are available to **organizations** in the United States, Canada, the EU, the UK, Australia, New Zealand, Japan, South Korea, Singapore, Switzerland, Norway and Israel. **Individual developers must be in the United States or Canada**, with an Azure billing account of type Individual whose legal name and address match a government-issued ID, plus a Verified ID in Microsoft Authenticator. Free, trial and sponsored subscriptions are not supported. **After individual validation, the publisher name (CN / O) in every signature is the developer's legal name.** EV certificates are not issued.
2. **Prerequisites**: Windows 10/11 SDK (`x64 signtool.exe 10.0.22621.755+`; the 20348 SDK is not supported), the .NET 8 runtime, the VC++ redistributable, and the NuGet package `Microsoft.ArtifactSigning.Client` (`bin\x64\Azure.CodeSigning.Dlib.dll`). Grant the release identity the **Artifact Signing Certificate Profile Signer** role and authenticate on the release host via `az login` or a release-only service principal. The `Endpoint` in `metadata.json` must match the region of the account and certificate profile (for example `https://wus2.codesigning.azure.net` for West US 2), otherwise signing fails with 403.
3. **Certificates are valid for 3 days, so timestamping is mandatory**: always pass `/tr "http://timestamp.acs.microsoft.com" /td SHA256`, or signatures stop validating after 3 days. Because the leaf certificate rotates every few days, **the in-app updater's signature-continuity guard must match the publisher subject (CN / O) and the Microsoft ID Verified issuing chain, never a pinned certificate thumbprint**.
4. **Build-Pipeline Integration**:
   - Pass `/fd SHA256 /tr "http://timestamp.acs.microsoft.com" /td SHA256 /dlib "<DlibPath>\Azure.CodeSigning.Dlib.dll" /dmdf "<ConfigPath>\artifact-signing-metadata.json"` inside `Invoke-OptionalAuthenticodeSign`;
   - **Zero-edit hook integration**: Because `build-portable.ps1`, `build-installer.ps1`, and `build-lite.ps1` invoke `-ObfuscatorCommand` with `{TargetPath}` **immediately prior to computing `$workerExeSha256`**, operators can invoke the `dlib` directly through `-ObfuscatorCommand` at the exact required build stage across `HardwareWorker`, `Host`, `Installer`, and `LiteHost` (keep `-SignCertThumbprint ""` and verify `Get-AuthenticodeSignature` reports `Valid`; dedicated `-ArtifactSigningDlibPath` / `-ArtifactSigningMetadataPath` flags may also be added so `build-provenance.json` sets `authenticodeSigned: true` automatically).

### 3.5 Pre-Release Signature, RFC 3161 Timestamp &amp; Provenance Gate
Before publishing signed binaries to GitHub Releases, the release engineer must run all **4 verification gates** below (aborting release if any binary is not `Valid` or lacks an RFC 3161 counter-signature timestamp):

```powershell
$targets = @(
    "artifacts\CoreForgeStudio-win-x64\worker\CoreForge.HardwareWorker.exe",
    "artifacts\CoreForgeStudio-win-x64\CoreForge.Host.exe",
    "artifacts\Syrgrid-Setup-win-x64.exe",
    "artifacts\SyrgridLite-win-x64\SyrgridLite.exe"
)

# 1. Verify Authenticode Status == Valid and non-null RFC 3161 TimeStamperCertificate
foreach ($exe in $targets) {
    if (Test-Path -LiteralPath $exe) {
        $sig = Get-AuthenticodeSignature -LiteralPath $exe
        if ($sig.Status -ne "Valid" -or $null -eq $sig.TimeStamperCertificate) {
            throw "Authenticode or RFC 3161 timestamp check failed: $exe (Status=$($sig.Status))"
        }
        Write-Host "[PASS] $exe | Signer: $($sig.SignerCertificate.Subject) | Timestamp: $($sig.TimeStamperCertificate.Subject)" -ForegroundColor Green
    }
}

# 2. Verify Default Authenticode Policy (/pa) and timestamp warning (/tw) via Windows SDK signtool.exe
$signTool = (Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" -Recurse -Filter "signtool.exe" |
    Where-Object { $_.FullName -match '\\x64\\signtool\.exe$' } |
    Sort-Object FullName -Descending | Select-Object -First 1).FullName
if ($signTool) {
    foreach ($exe in $targets) {
        if (Test-Path -LiteralPath $exe) { & $signTool verify /pa /all /tw $exe }
    }
}

# 3. Verify post-signature HardwareWorker SHA-256 matches workerSha256PinnedInHost 100%
$provPro = Get-Content "artifacts\CoreForgeStudio-win-x64\build-provenance.json" -Raw | ConvertFrom-Json
$actualWorkerHash = (Get-FileHash "artifacts\CoreForgeStudio-win-x64\worker\CoreForge.HardwareWorker.exe" -Algorithm SHA256).Hash.ToLowerInvariant()
if ($provPro.workerSha256PinnedInHost -ne $actualWorkerHash) {
    throw "CRITICAL: Signed HardwareWorker SHA-256 ($actualWorkerHash) mismatches Host-pinned hash ($($provPro.workerSha256PinnedInHost))."
}
Write-Host "[PASS] Signed HardwareWorker SHA-256 matches CoreForge.Host pinned hash: $actualWorkerHash" -ForegroundColor Green

# 4. Updater Signature-Continuity Invariant: once a signed release ships, all subsequent updates must remain signed by the same publisher subject
```

---

## 4. Pre-Publication Commercial IP Audit Checklist

Before pushing any documentation, schema, or reviewer brief to public repositories, websites, or community channels, verify all **5 zero-leakage checks**:

- [ ] **Zero scoring constants or formulas leaked**: No internal silicon-quality weights, core-planner scoring equations, EWMA decay constants, or challenger hysteresis thresholds appear anywhere in text or examples.
- [ ] **Zero private register or firmware dictionaries leaked**: No private AMD RSMU/MP1 command IDs, `AMD_ACPI` APCB hex token maps, undocumented NVAPI query IDs, or private DDR5 synthesis coefficients appear.
- [ ] **Zero cryptographic secrets or obfuscation policies leaked**: No `EmbeddedWebUi.pak` key-mask snippets, obfuscator rule configs, or `ES256` private keys / license-issuer internals appear.
- [ ] **Zero false signing claims or fabricated benchmarks**: Unsigned community builds state their unsigned status transparently; hardware slots awaiting physical A-B-A CSV packs remain marked `OPEN`.
- [ ] **100% runnable verification commands**: Every PowerShell checksum, Authenticode, zero-driver scan, and PresentMon CSV verification snippet executes cleanly on standard Windows PowerShell 5.1 and PowerShell 7+.
