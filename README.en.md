<div align="center">

<img src="assets/logo.png" width="96" alt="Syrgrid Logo" />

# Syrgrid

**Deterministic CPU Core Scheduling & Low-Latency Windows Tuning Workbench for AMD, Intel & NVIDIA**

<p>
  <a href="./README.md"><picture><source media="(prefers-color-scheme: dark)" srcset="./assets/lang-zh-switch-dark.svg" /><img src="./assets/lang-zh-switch-light.svg" alt="简体中文" height="30" /></picture></a>
  <a href="./README.en.md"><picture><source media="(prefers-color-scheme: dark)" srcset="./assets/lang-en-active-dark.svg" /><img src="./assets/lang-en-active-light.svg" alt="English" height="30" /></picture></a>
</p>

<p>
  <a href="https://syrgrid.vercel.app"><strong>Website</strong></a> &nbsp;·&nbsp;
  <a href="https://github.com/timexingxin/Syrgrid/releases/tag/v1.9.4"><strong>Download v1.9.4</strong></a> &nbsp;·&nbsp;
  <a href="./SECURITY-AND-TRUST.en.md"><strong>Security &amp; Trust</strong></a> &nbsp;·&nbsp;
  <a href="./tools/Verify-SyrgridTrust.ps1"><strong>MIT Static PE Auditor</strong></a> &nbsp;·&nbsp;
  <a href="./open-specs/lite-safe-tweaks-manifest.json"><strong>Open Lite Tweaks Manifest</strong></a>
</p>

</div>

> **Repository Scope Notice (Closed-Source Binary Release Hub + MIT Open Verification Layer)**: This repository publishes official Syrgrid release binaries, security disclosures, and independent verification tools. **It does not contain proprietary C#/TypeScript application source code.** To maximize verifiability without leaking commercial IP, we open-source under the **MIT License** our zero-load content-level PE/metadata auditor ([`tools/Verify-SyrgridTrust.ps1`](./tools/Verify-SyrgridTrust.ps1)) and the complete machine-readable manifest of every OS tweak Syrgrid Lite can write ([`open-specs/lite-safe-tweaks-manifest.json`](./open-specs/lite-safe-tweaks-manifest.json)). See [`LICENSE`](./LICENSE) for full EULA/hardware disclaimers and [`THIRD-PARTY-NOTICES.md`](./THIRD-PARTY-NOTICES.md) for third-party attributions (including MPL-2.0).

---

## 1. What Syrgrid Does

On modern heterogeneous CPUs (AMD single/dual-CCD 3D V-Cache and Intel 12th–15th Gen P+E+LP-E), 1% low frame drops and frametime spikes are frequently driven by background thread contention, cross-CCD cache migration, and high-polling peripheral interrupts. Syrgrid ships two physically isolated editions:

- **Syrgrid Lite (Free Forever · Zero Kernel Drivers · Zero Startup UAC)**: Designed for everyday competitive players. Pure user-mode Win32 `CPU Sets` 3-tier core scheduling (`G0 Gentle` / `S1 Focus` / `D2 Dual-Engine`), background quarantine pool, 110 snapshot-reversible safe OS tweaks, 0.50 ms timer guard, two-stage Priority-0 Standby memory purge, and official NVAPI driver-profile suites for *Delta Force* and *CS2*.
- **Syrgrid Pro (Free Preview Now · Full Hardware Workbench)**: Includes everything in Lite (with 1-click lossless rule & snapshot import), adding all 5 scheduler tiers (`X3 Apex` and `P0 PureCore`), PresentMon A-B-A frametime comparison lab, an isolated toggleable hardware subprocess (AMD SMU/PBO/CO, 13 allowlisted Intel MSRs, DDR5 timing inspection, native NVAPI/NVML NVIDIA GPU OC & fan control with 45 s boot/TDR fuse), and a BYO-ISO driver-backup staging workbench.

<div align="center">
  <img src="assets/lite-home.webp" width="96%" alt="Syrgrid Lite Home" />
  <p><sub>Syrgrid Lite: physically zero kernel drivers, zero startup UAC, user-mode core scheduling and reversible low-latency tuning</sub></p>
</div>

<div align="center">
  <img src="assets/overview.webp" width="96%" alt="Syrgrid Pro Overview" />
  <p><sub>Syrgrid Pro: hardware inventory, per-core live clocks/undervolt telemetry, and on-demand isolated hardware worker</sub></p>
</div>

---

## 2. Risk Boundaries & Honest Disclosures

1. **Authenticode Code Signing (Currently Unsigned)**: Community builds (`SyrgridLite.exe`, `CoreForge.Host.exe`, `CoreForge.HardwareWorker.exe`, `Syrgrid-Setup-win-x64.exe`) are **currently unsigned** (`Status=NotSigned`), so Windows SmartScreen may show an "Unknown Publisher" prompt. The build pipeline natively supports `signtool.exe` and Azure Trusted Signing; this notice will be updated once commercial signing is active.
2. **Anti-Cheat Disclaimer**: Syrgrid never injects DLLs, never hooks rendering pipelines, and never reads or writes game process memory; it relies strictly on documented Windows user-mode scheduling and official vendor driver APIs. **However, Syrgrid is not endorsed, certified, or affiliated with any anti-cheat vendor (ACE, Riot Vanguard, EAC, BattlEye).** Anti-cheat policies may change without notice; using scheduling tools with protected games is strictly at your own risk.
3. **Hardware & Firmware Risk (Pro Only)**: CPU undervolting/power limits, GPU overclocking, and DDR5 timing tuning depend on individual silicon quality and cooling and may cause instability or boot failures requiring Clear CMOS. All hardware writes are user-initiated and preceded by local snapshots.
4. **Compliance Policy (Zero Modded OS Images / Zero KMS Activation)**: Syrgrid **never hosts, bundles, redistributes, or vouches for third-party modified Windows images** (the Pro reinstall helper accepts official Microsoft BYO-ISOs / user-supplied local images only) and **has completely removed all public/custom KMS activation and `/skms` execution paths** (the UI license panel provides read-only Windows SLC inspection with a link to Windows Activation Settings; Pro retains only a guarded local diagnostic and optional genuine retail/OEM key backend interface protected against overwriting permanent licenses).
5. **Internal Verification Scope**: The `2,274` automated tests and code reviews cited in release notes reflect internal engineering verification rather than a published third-party audit report. External reviewers can independently inspect released archives using the MIT-licensed static PE auditor below, Sysinternals `ProcMon`, and VirusTotal.

---

## 3. Choose Your Edition in 10 Seconds

| Dimension | Syrgrid Lite (Recommended for Most Players) | Syrgrid Pro (Enthusiasts & Full Workbench) |
| :--- | :--- | :--- |
| **Kernel Drivers** | **Physically Zero** (0 `.sys`, 0 `PawnIO`, 0 `HardwareWorker`) | On-demand open-source signed **PawnIO** (strictly 0 `WinRing0` / `RTCore64`) |
| **Startup Privileges** | `asInvoker` (standard user, zero startup UAC prompt; UAC is requested on demand when applying HKLM / BCD system-level tweaks) | `requireAdministrator` (hardware worker toggleable from toolbar) |
| **Core Scheduler** | 3 user-mode tiers (`G0 Gentle` / `S1 Focus` / `D2 Dual-Engine`) + Core Pool | Full 5 tiers (adds `X3 Apex` & `P0 PureCore`) + MSI interrupt pinning |
| **OS Tuning** | 110 declarative safe rules ([`open-specs/`](./open-specs/lite-safe-tweaks-manifest.json)) | Full 394 OS tweaks + NVIDIA DRS profiles + PresentMon A-B-A lab |
| **Hardware OC / GPU** | Excluded at build time & hard-blocked server-side | AMD SMU/APCB, 13 allowlisted Intel MSRs, native NVAPI GPU OC & fan control |
| **Pricing & License** | Free forever · Proprietary EULA ([`LICENSE`](./LICENSE)) | Free preview now · Proprietary EULA ([`LICENSE`](./LICENSE)) |

<div align="center">
  <img src="assets/scheduler.webp" width="96%" alt="Syrgrid Core Scheduler" />
  <p><sub>Core Scheduler & topology view: maps game domains to optimal cache/P-cores and isolates background tasks</sub></p>
</div>

---

## 4. Download `v1.9.4` & Offline Static Verification

> Official binaries are published via [GitHub Releases `v1.9.4`](https://github.com/timexingxin/Syrgrid/releases/tag/v1.9.4). Every archive includes `LICENSE`, `THIRD-PARTY-NOTICES.md`, `SECURITY-AND-TRUST.md`, `SHA256SUMS.txt`, and `build-provenance.json`.

| Release Asset | Target Audience | Size | SHA-256 Checksum | Download |
| :--- | :--- | :--- | :--- | :--- |
| **Syrgrid Lite (Zero-Driver)** | Most competitive gamers (no startup UAC) | `74.16 MB` | `9281f221cfb5c667e2ccad602e18a9804045aa8f0b11d2302a9557304119e26f` | [`SyrgridLite-Portable-win-x64.zip`](https://github.com/timexingxin/Syrgrid/releases/download/v1.9.4/SyrgridLite-Portable-win-x64.zip) |
| **Syrgrid Pro Installer** | Full hardware & benchmark workbench | `188.11 MB` | `5dfd65ff414210052fd526d277e8d931797b48ebfe70e00e77ca7b513d252e53` | [`Syrgrid-Setup-win-x64.exe`](https://github.com/timexingxin/Syrgrid/releases/download/v1.9.4/Syrgrid-Setup-win-x64.exe) |
| **Syrgrid Pro Portable** | USB / portable evaluation | `115.43 MB` | `794c902b6e2e8b9e0cc120f1614ee76324c0a4a02d2adb26776fa08af006ab0f` | [`Syrgrid-Portable-win-x64.zip`](https://github.com/timexingxin/Syrgrid/releases/download/v1.9.4/Syrgrid-Portable-win-x64.zip) |
| **Unified Checksums** | Offline verification | `286 B` | `345b9d7635d6bf1df6a44e4402d19a8c9fc8573ffafae3996ace730ebd31d6f2` | [`SHA256SUMS.txt`](https://github.com/timexingxin/Syrgrid/releases/download/v1.9.4/SHA256SUMS.txt) |
| **ES256 Signed Manifest** | Signature verification | `709 B` | `0c3bfd00b1d2d6e8da304631f1a210d8d6281f041d4a342590918a1a71ac6d2e` | [`release-manifest.syrgm1`](https://github.com/timexingxin/Syrgrid/releases/download/v1.9.4/release-manifest.syrgm1) |

- **Pinned Embedded Third-Party Signed Binaries (verified via `WinVerifyTrust` prior to execution)**:
  - `MicrosoftEdgeWebview2Setup.exe` (`CN=Microsoft Corporation`): `32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4`
  - `PawnIO_setup.exe` (**Pro only**, `CN=namazso.eu, O=namazso`): `1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032`
  - `IntelMSR.bin` (**Pro only**, `PawnIO.Modules 0.2.12`): `30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12`

### Run Content-Level Static PE Verification Before Executing Any Binary

```powershell
# Pure in-memory read-only audit (audited files are never written to disk, executed, or loaded via Assembly.Load):
# Verifies SHA256SUMS and the ES256 signed manifest (a missing release-manifest.syrgm1 fails), rejects path traversal,
# and inspects every top-level PE, .NET Single-File Bundle entry, unencrypted ManifestResource payload, and P/Invoke / import table,
# checking for 0 kernel/EFI drivers (Subsystem=NATIVE/EFI / ntoskrnl), 0 unexpected embedded PEs, and 0 listed injection / driver-install APIs.
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .
```

- **Limits of the static audit**: encrypted or packed resources (such as the encrypted embedded WebUI pack) cannot be inspected and are listed one by one in the report; runtime dynamic loading (`LoadLibrary` / `GetProcAddress`) and launched external tools are outside static analysis, so pair it with `ProcMon` for runtime checks. On Windows PowerShell 5.1, compiling the built-in auditor with `Add-Type` makes the C# compiler write its own temporary files under `%TEMP%`.
- **ES256 release signing key fingerprint (SPKI SHA-256)**: `c75d6031a0ecfc9ce52e96fb21d38bdb03aa4906d456d870fad6b623a5468206`. The public key is embedded in the verifier script. The website publishes the same fingerprint independently, in its [download section](https://syrgrid.vercel.app/#download) and at [`/.well-known/syrgrid-release-signing-key.txt`](https://syrgrid.vercel.app/.well-known/syrgrid-release-signing-key.txt). Check that both match, so the script and the packages in this repository cannot be swapped together unnoticed; if they differ, do not run the packages.

---

## 5. Documentation & Open Specifications

- [Security Architecture, Privilege Boundaries &amp; Network Disclosure](./SECURITY-AND-TRUST.en.md)
- [Public Verifiable Trust Evidence, Code-Signing Runbook &amp; Commercial IP Boundary](./docs/PUBLIC-VERIFICATION-AND-IP-BOUNDARY.en.md)
- [Multi-Platform Hardware &amp; Anticheat Compatibility Matrix](./docs/HARDWARE-COMPATIBILITY-MATRIX.en.md)
- [Reproducible PresentMon A-B-A Benchmark Protocol](./docs/BENCHMARK-AND-BETA-PROTOCOL.en.md)
- [Syrgrid Lite 110-Rule Transparent OS Tweaks Manifest (JSON)](./open-specs/lite-safe-tweaks-manifest.json)
- [Dual-Scope License &amp; EULA (`LICENSE`)](./LICENSE) · [Third-Party Software Notices (`THIRD-PARTY-NOTICES.md`)](./THIRD-PARTY-NOTICES.md)
