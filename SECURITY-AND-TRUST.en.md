<p><kbd><a href="./README.en.md">← Back to Home</a></kbd> &nbsp; <a href="./SECURITY-AND-TRUST.md">简体中文</a> · <strong>English</strong></p>

# Syrgrid (v1.9.8) Security Architecture, Privilege Boundaries &amp; Verifiable Trust Disclosure

This document provides security auditors, hardware enthusiasts, and everyday gamers with an **honest, verifiable disclosure** of Syrgrid's (CoreForge Studio `v1.9.8`) process isolation model, kernel-driver inventory, administrator privilege boundaries, network behavior, local safety circuit breakers, current Authenticode signing posture, and MIT-licensed open verification tools.

---

## 1. Dual-Edition Security Boundary Comparison: Syrgrid Lite (Zero Kernel Driver) vs. Syrgrid Pro (Signed PawnIO)

To serve mainstream competitive players who demand **zero kernel drivers, zero startup elevation, and pure user-mode scheduling** while giving hardware enthusiasts full low-level silicon and OS control, Syrgrid ships **two physically isolated standalone editions** (both natively supporting built-in Simplified Chinese / English UI switching):

| Security Dimension | Syrgrid Lite (Zero-Driver Mainstream Edition) | Syrgrid Pro (Full Hardware Enthusiast Edition) |
|---|---|---|
| Host Binary &amp; UAC Manifest | `SyrgridLite.exe`, `asInvoker` (launches directly under standard user privileges with zero startup UAC prompt) | `CoreForge.Host.exe`, `requireAdministrator` |
| Ring-0 Kernel Drivers | **Zero kernel drivers**: never bundles, installs, or loads `PawnIO`, `WinRing0`, or any third-party `.sys` driver | Uses only the open-source, officially signed **PawnIO** driver on demand (strictly zero `WinRing0`) |
| Privileged Hardware Subprocess | **None** (`worker\CoreForge.HardwareWorker.exe` is physically excluded at compile and package time) | Dedicated `worker\CoreForge.HardwareWorker.exe` subprocess that can be toggled off from the top bar at any time |
| Low-Level Hardware Write Surface | **None** (zero SMU / MSR / SMN / BIOS / GPU OC / voltage / clock / DRAM timing write capability; all `gpu.oc.*`, hardware-write RPCs, and Pro hardware-OC checkpoint rollbacks are hard-blocked server-side) | AMD RSMU / `AMD_ACPI` write interfaces + the Intel MSRs permitted by the signed module (see Section 4) + OS-signed NVIDIA `nvapi64.dll` / `nvml.dll` native GPU OC &amp; thermal control (zero `RTCore64.sys`) |
| Game Scheduling &amp; System Tuning | Calls documented Win32 user-mode scheduling APIs only (zero DLL injection, zero hooking, zero game memory reads); 110 declarative safe rules (`open-specs/lite-safe-tweaks-manifest.json`) | Full 5-tier Core Scheduler, granular Windows kernel tuning matrix, and low-level silicon tuning |
| Data / Autostart / Update Isolation | `%LOCALAPPDATA%\SyrgridLite`; `\SyrgridLite\Autostart` (`LeastPrivilege`); accepts `SyrgridLite-*` update packages only and hard-blocks Pro packages | `%LOCALAPPDATA%\CoreForgeStudio`; `\CoreForgeStudio\Autostart` (`HighestAvailable`); accepts Pro update packages only and excludes Lite packages |

> Both editions can coexist side-by-side on the same Windows machine. Configuration folders, single-instance mutexes, scheduled tasks, and in-app update channels are completely isolated so neither edition overwrites or cross-grades the other.

---

## 2. Why Syrgrid Pro Requests Administrator Privileges and How We Minimize the Attack Surface

Syrgrid Pro reads low-level silicon telemetry, configures CPU/DDR5 hardware parameters, and manages system-wide Windows scheduling policies—operations that require administrator privileges on Windows. To minimize privileged exposure, Syrgrid Pro enforces a **dual-process privilege separation architecture**:

| Process | Privileges &amp; Responsibilities | Security Hardening &amp; Isolation Controls |
|---|---|---|
| `CoreForge.Host.exe` | Desktop window (`WPF + WebView2`), user-mode game core scheduling (Win32 `CpuSets` / 4D QoS priority), timer resolution guard, native NVIDIA GPU OC / fan control / 3D DRS profiles (directly invoking OS-signed `nvapi64.dll` + `nvml.dll` with zero third-party GPU kernel drivers), pre-write configuration snapshots, and `StartupGpuGuard` circuit breaker | Scrubs `WEBVIEW2_*` environment variables at startup (blocking `--remote-debugging-port` injection); disables DevTools, browser context menus, browser accelerator keys, external drag-and-drop, and Host Objects; strictly enforces WebView2 message origin `https://app.coreforge`; loads WebUI assets directly from an encrypted in-memory archive (no plaintext `wwwroot/` directory on disk in release builds). |
| `worker\CoreForge.HardwareWorker.exe` | Isolated hardware subprocess (can be stopped at any time from the top toolbar to release all driver handles immediately): handles PawnIO sensor/SMU/MSR/SMN access and `root\wmi:AMD_ACPI` motherboard firmware transactions | Bound to a host Win32 Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE` so the worker terminates immediately if the host exits); communicates over a 128-bit CSPRNG random Named Pipe; elevated pipe DACL **grants access exclusively to `BUILTIN\Administrators` and `NT AUTHORITY\SYSTEM`** (stripping standard user SIDs to block same-user Medium-IL UAC bypasses); mutually verifies client/server PIDs and host executable path, completing a constant-time 256-bit one-time session token handshake passed via private child environment block; hardened builds pin the exact `HardwareWorker.exe` SHA-256 inside `CoreForge.Host.exe` to prevent binary substitution on disk. |

---

## 3. Kernel Driver Inventory &amp; "Zero WinRing0 / Zero RTCore64" Guarantee

- **Syrgrid Lite Zero-Ring-0 Guarantee**: `SyrgridLite.exe` excludes the embedded `PawnIO_setup.exe` resource at compile time, omits `CoreForge.HardwareWorker.exe` and all `.bin` hardware modules, and enforces automated post-build assertions verifying that zero `.sys` drivers or hardware worker binaries exist in the output directory or portable `.zip`.
- **Syrgrid Pro Explicitly Excludes WinRing0 and RTCore64**: Syrgrid Pro **never bundles, installs, or loads** `WinRing0x64.sys` / `WinRing0.sys` (which carry known local privilege escalation vulnerabilities such as `CVE-2020-14979` and routinely trigger anticheat blocks) and **never uses** the legacy third-party GPU overclocking driver `RTCore64.sys`. Pro's native GPU overclocking and fan workbench communicates exclusively through Microsoft/NVIDIA OS-signed user-mode display driver libraries (`nvapi64.dll` and `nvml.dll`).
- **Sole Kernel Driver Used in Pro — PawnIO**:
  - Syrgrid Pro relies on the third-party, open-source, digitally signed **PawnIO** driver (authored by `namazso`, an open-source restricted module-execution driver).
  - Unlike legacy arbitrary-read/write Ring-0 drivers, PawnIO exposes no arbitrary kernel memory read/write primitives and executes only cryptographically signed allowlisted bytecode modules.
  - Every PawnIO module and embedded bootstrapper shipped with Syrgrid Pro is SHA-256 pinned and verified via `wintrust.dll!WinVerifyTrust` prior to loading or execution:

| Component | Purpose | Expected Signer Subject | Pinned SHA-256 |
|---|---|---|---|
| `PawnIO_setup.exe` (embedded, Pro only) | On-demand silent deployment of the official signed PawnIO driver | `CN=namazso.eu, O=namazso` | `1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032` |
| `MicrosoftEdgeWebview2Setup.exe` (embedded) | Official Microsoft WebView2 Runtime bootstrapper fallback on stripped OS builds | `CN=Microsoft Corporation` | `32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4` |
| `IntelMSR.bin` (embedded, `PawnIO.Modules 0.2.12`) | Allowlisted Intel MSR read/write (`PL1`/`PL2`/`Tau`/OC Mailbox, etc.) | PawnIO cryptographic module signature | `30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12` |
| `RyzenSMU.bin` / `AMDFamily17.bin` | AMD SMU real-time tuning; read-only access to UMC SMN DRAM timings, package temperature and CPU telemetry registers (clock, occupancy, requested voltage, core energy, CPPC) | Embedded inside signed `LibreHardwareMonitorLib 0.9.6` | Loaded from embedded assembly stream; untrusted disk overrides are rejected |
| `y-cruncher.v0.8.7.9547b.zip` (not bundled; downloaded from the official GitHub release when the user clicks install; if that fails, or the user turns on the mirror switch, the `gh-proxy.com`, `ghfast.top` and `mirror.ghproxy.com` mirrors are used with the same hash check) | CPU and memory stress testing; started by Syrgrid with administrator rights | Not signed upstream | `3be696c1cc44907f2ea73aac35de4a5d45048255308f34ed4410a743163a4f87` (whole archive; not extracted on mismatch; copies the user adds are not checked) |

---

## 4. Exact Hardware, Registry &amp; OS Write Surface

1. **AMD Silicon &amp; Firmware Interfaces (Pro only)**:
   - `RyzenSMU.bin`: Dispatches validated RSMU / MP1 commands strictly to `CodeName`-verified CPU families (covering desktop/HX per-core CO, Curve Shaper, BoostLimit, Scalar, and PPT/TDC/EDC, plus calibrated power/thermal ceilings on Strix Point / Hawk Point / Phoenix / Rembrandt / Cezanne mobile APUs), serialized under the system-wide `Global\Access_PCI` mutex. On AM4, Ryzen 5000 supports live CO and power limits while the boost offset can only be written to the BIOS; `4000G` supports one CO value for all cores only; Ryzen 1000–3000 have no commands on file, so no SMU write is sent. AM4 has not been verified on real hardware. No AMD platform offers a fixed all-core voltage or frequency; such requests are refused.
   - `AMDFamily17.bin`: Only its read calls are used; no AMD MSR or SMN register is written. The silicon check and the per-core sampling of AI Overclock briefly read `0x10`, `0xE7`/`0xE8` (and the read-only aliases `0xC00000E7`/`0xC00000E8`), `0xC0010293`, `0xC0010299` and `0xC001029A` on the core under test; `0xC00102B0` is read at startup.
   - `root\wmi:AMD_ACPI`: Writes motherboard APCB parameters. Memory settings are committed in one transaction (`Command Buffer Start -> RunCommand -> Command Buffer End`), which is cancelled on error. If committing the CPU settings as a batch fails, they are committed one at a time, and per-core CO and Curve Shaper are always written one by one, so only some of them may take effect; when an error occurs partway, the app tries to restore the values from before the write and shows which ones were not restored. If the board does not confirm a commit, reboot and check the values in the BIOS. Memory settings are written on DDR5 only; on DDR4 platforms the app only produces a BIOS worksheet and writes no memory settings.
2. **Intel Silicon Interfaces (Pro only)**:
   - `IntelMSR.bin`: Syrgrid's code only ever requests 16 MSRs. Ten of them have matching entries in this signed module: writes to `0x150` (voltage offsets and IccMax), `0x1A2` (thermal-target offset), `0x1AD`, `0x650`, `0x620` (P-core, E-core, and Ring ratios), and `0x610` (power limits), plus read-only `0xCE` (whether the ratio limits are writable), `0x19C` and `0x1B1` (throttling status), and `0x606` (power units).
   - The other six are read-only requests with no matching entry in the module, so it is expected to refuse them: `0x194` (overclocking lock), `0x10A` and `0x195` (undervolt protection), `0x1A0` (Turbo switch), and `0x1AE` and `0x651` (ratio groups). This comes from searching the module file and has not been confirmed on a real Intel system. Items that cannot be read are shown as unknown, never as off; the readback after a write decides whether the write worked.
   - The processor microcode version is read from the Windows registry (`Update Revision` under `HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0`, read-only) and is used to recommend a BIOS update on 13th/14th Gen desktop K-series processors.
   - Intel has publicly acknowledged `0x150` as a voltage-control interface, but its command format has no public official documentation. Writes to `0x610` never set Bit 63 (power-limit lock) and writes to `0x1A2` never set Bit 31 (thermal-target lock); if the board has already locked an item, it is not written.
   - Automatic undervolting only writes negative voltage offsets. Automatic ratio overclocking is off by default, must be turned on by the user, never raises voltage, and is limited to 9th to 14th Gen K / KF / KS processors; 13th and 14th Gen also need microcode `12B` or newer, and it is not offered when the microcode version cannot be read. It is not offered on Core Ultra 200S. **None of these Intel write features have been verified on real hardware.**
   - Optional bridge to an already-installed official Intel XTU CLI binary.
3. **Native NVIDIA GPU Overclocking &amp; Thermal Control (Pro only)**:
   - Dynamically binds OS-installed, NVIDIA-signed `nvapi64.dll` and `nvml.dll` dual channels (**zero `RTCore64.sys` and zero `WinRing0`**), supporting RTX 20/30/40 and RTX 50 Blackwell core/VRAM clock offsets, power/thermal limits, V-F sweet-spot frequency-voltage locks, and 3-mode fan curves.
   - Saves a timestamped `"gpu-oc"` pre-write snapshot before every apply; startup auto-apply is guarded by `StartupGpuGuard`'s **45-second boot TDR observation circuit breaker** (skipping hardware writes automatically on next boot if an unclean reset or `nvlddmkm` TDR occurs within 45 seconds); custom fan curves enforce a mandatory `>= 85°C -> 100%` hardware thermal ceiling and hand fan control back to GPU VBIOS automatically upon exit or reset.
   - Syrgrid Lite physically excludes and server-side blocks all `gpu.oc.*` endpoints and `StartupGpuGuard`.
4. **Windows Registry &amp; System Configuration**:
   - **Game Core Scheduling**: **Zero DLL injection, zero DirectX/Vulkan hooking, and zero game process memory reads/writes**. Uses documented Win32/NT scheduling APIs (`SetProcessDefaultCpuSets`, `SetThreadIdealProcessorEx`, `SetPriorityClass`, etc.) plus optional backup-tracked `HKLM\...\Image File Execution Options\<Game>\PerfOptions` entries (restored cleanly from snapshot on disable or uninstall). **Anti-Cheat Disclosure**: Syrgrid is not endorsed or certified by any anti-cheat vendor (ACE, Vanguard, EAC, BattlEye); compatibility is subject to each publisher's current policy and used strictly at the user's own risk.
   - **OS Kernel Tuning**: Every change requires a DryRun diff preview and writes a timestamped JSON pre-write snapshot under `%LOCALAPPDATA%\CoreForgeStudio\snapshots\` (or `%LOCALAPPDATA%\SyrgridLite\snapshots\`) for one-click rollback.
   - **Scheduled Tasks**: Registered under `\CoreForgeStudio\` or `\SyrgridLite\` solely when the user enables autostart or runs cross-reboot Auto-OC validation; cleaned up completely during uninstallation.
5. **BYO-ISO OS Reinstall Staging &amp; Driver Continuity Workbench (Pro only)**:
   - **Official BYO-ISO Policy (Zero Modded OS Images / Zero KMS Activation)**: Syrgrid **never hosts, bundles, redistributes, or vouches for third-party modified Windows images**; it ships only unmodified Microsoft official guidance slots and user-supplied local `.iso/.wim/.esd` import. The UI license panel is strictly read-only Windows SLC inspection with a link to official Windows Activation Settings; all public/custom KMS activation and `/skms` paths are removed (Pro retains only a guarded local diagnostic and optional genuine retail/OEM key backend interface).
   - **Two-Phase Physical Partition Isolation &amp; Confirmation Gates**: Enumerates physical disks/partitions and automatically blocks external USB drives, partitions `< 32 GB`, and locked BitLocker volumes; forces local images, exported drivers, and staging payloads onto a non-target NTFS partition (`<CacheDrive>:\SyrgridOSWorkspace`) separate from the target OS partition.
   - **Lossless Staging &amp; One-Click Rollback**: Phase 1 backs up `EasyRC.INI` to `EasyRC.INI.syrgrid.bak` before staging, enabling one-click cancellation that removes all Syrgrid-staged `bin\AddDrive\DrvX64` INF folders and `$OEM$` unattend scripts; Phase 2 requires checking an explicit format warning and typing the target partition phrase (such as `FORMAT C:`).
   - **Driver Export &amp; HTTPS Streaming Verification**: Invokes built-in Windows `pnputil.exe`, `netsh.exe`, and `dism.exe` via parameterized `ArgumentList` calls (zero shell string concatenation); custom download URLs enforce **HTTPS-only** (`http://` rejected) with per-hop anti-SSRF DNS checks and streaming `SHA-256` verification when configured, automatically deleting mismatched partial files.

---

## 5. Network Behavior &amp; Zero-Telemetry Statement

Syrgrid contains **zero telemetry analytics, zero background usage beacons, zero automatic crash-dump uploads, and zero user-tracking SDKs**. Outbound HTTPS requests occur exclusively in four user-transparent scenarios:

1. **Update Checks**: Queries `https://api.github.com/repos/timexingxin/Syrgrid/releases/latest` (startup checks can be disabled under *Settings -> Software Update*).
2. **In-App Updates &amp; User-Initiated Custom HTTPS Downloads**:
   - **In-App Updates**: Restricted strictly to official GitHub Releases domains; automatic redirects are disabled with per-hop HTTPS allowlist validation, mandatory 64-hex `SHA-256` checks (`SYRGM1` signed manifest + signature continuity guard), and elevated staging under admin-only `%PROGRAMDATA%\CoreForgeStudio\Updates\`.
   - **User-Configured BYO-ISO URLs** (triggered only when a user explicitly configures a custom URL): Enforces **HTTPS-only** (`http://` rejected), disables blind redirects, validates every hop against private/loopback/IMDS SSRF blocks, and verifies streaming `SHA-256` whenever a hash is configured.
3. **WebView2 Missing-Runtime Fallback**: If the embedded bootstrapper is unavailable on a stripped OS, fetches strictly from Microsoft's official `https://go.microsoft.com/fwlink/p/?LinkId=2124703` endpoint and verifies a valid `Microsoft Corporation` `WinVerifyTrust` signature before execution.
4. **Third-Party Tool Installs**: Only when the user clicks install, from that tool's website or GitHub release; HWiNFO64 and MSI Afterburner come from the public mirrors `www.sac.sk` and `ftp.nluug.nl`. Tools with a pinned hash may fall back to the mirrors named above, or use them first when the user turns on the mirror switch, and the hash is always checked.

In a completely air-gapped / firewall-blocked offline environment, 100% of Syrgrid's local monitoring, core scheduling, OS tuning, benchmarking, and overclocking features operate normally.

---

## 6. Code Signing Status &amp; Honest Disclosure

We recognize a fundamental security truth: **"Closed-source binaries + administrator privileges + hardware interaction" naturally carry a high trust bar, and a SHA-256 hash alone proves only integrity against the publisher's upload—not publisher identity or independent audit.**

- **Current Authenticode Status (Honest Disclosure)**: In community builds compiled without an active commercial OV/EV code-signing certificate or Azure Trusted Signing profile, `SyrgridLite.exe`, `CoreForge.Host.exe`, `CoreForge.HardwareWorker.exe`, and `Syrgrid-Setup-win-x64.exe` are **unsigned binaries** (`authenticodeSigned: false` in `build-provenance.json`), and Windows SmartScreen may display an "Unknown Publisher" prompt. We never claim binaries are signed when they are not.
- **Production-Ready Signing &amp; Provenance Pipeline**: `build-lite.ps1`, `build-portable.ps1`, and `build-installer.ps1` natively integrate `signtool.exe` SHA-256 + RFC 3161 timestamp signing along with automated `SHA256SUMS.txt` and `build-provenance.json` generation (recording edition, zero-driver flags, Git commit, .NET SDK version, hardening switches, and pinned worker SHA-256). Once formal Authenticode signing is active, the in-app updater automatically enforces **signature continuity**—preventing a signed host from updating to an unsigned or differently signed binary.
- **Honest IP-Protection Scope**: Release builds strip `.pdb` symbols, `.xml` docs, and local build-path mappings, enable ReadyToRun compilation, and pack obfuscated frontend assets into an encrypted in-memory bundle (no plaintext `wwwroot/` folder on disk). We state transparently that while in-memory asset encryption and ReadyToRun deter casual scraping, script repackaging, and DevTools extraction, no client-side software mechanism can defeat a determined kernel-debugger operator with local administrator access.

---

## 7. Independent User Verification Guide (MIT-Licensed Zero-Load Static PE Auditor)

After downloading any release package, you can independently audit it **without running the executable, writing temp DLLs, or calling `Assembly.Load`**:

```powershell
# 1. Run pure in-memory content-level PE / Bundle / ManifestResource / P/Invoke static verifier (fail-closed, traversal-safe, rename-proof)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .

# 2. Inspect the open declarative Lite tweaks manifest (open-specs/lite-safe-tweaks-manifest.json) and THIRD-PARTY-NOTICES.md

# 3. Inspect Authenticode signature status (reports Valid once signed with OV/EV or Azure Trusted Signing)
Get-AuthenticodeSignature .\SyrgridLite.exe, .\CoreForge.Host.exe, .\worker\CoreForge.HardwareWorker.exe -ErrorAction SilentlyContinue

# 4. Verify the official digital signature on PawnIO (installed on demand by Syrgrid Pro only)
Get-AuthenticodeSignature "C:\Program Files\PawnIO\PawnIOLib.dll" -ErrorAction SilentlyContinue
```

You may also submit the installer or portable archive hashes to VirusTotal for multi-engine cross-checking before first launch, and block outbound network access for `SyrgridLite.exe` / `CoreForge.Host.exe` in Windows Defender Firewall to verify offline operation independently. See `LICENSE` for full terms and hardware disclaimers.
