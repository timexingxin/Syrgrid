<div align="center">
  <img src="assets/logo.png" width="116" alt="Syrgrid Logo" />
  <h1>Syrgrid</h1>
  <p>
    <a href="./README.md"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/lang-zh-switch-dark.svg"><img src="assets/lang-zh-switch-light.svg" height="28" alt="切换至简体中文"></picture></a>&nbsp;&nbsp;<picture><source media="(prefers-color-scheme: dark)" srcset="assets/lang-en-active-dark.svg"><img src="assets/lang-en-active-light.svg" height="28" alt="English · Active"></picture>
  </p>
  <p><strong>User-Mode Game Core Scheduler &amp; Full-Spectrum Windows Hardware Tuning Workbench</strong></p>
  <p>
    <strong>Syrgrid Lite (Zero-Driver Edition)</strong>: Pure one-click low-latency tuning + *Delta Force* &amp; *CS2* suites + dedicated user-mode Core Pool + <code>S1 Focus 2.0</code> / <code>G0 Gentle 3.0</code> (binary zero-<code>PawnIO</code>)<br />
    <strong>Syrgrid Pro (Full Workbench)</strong>: 5-Tier Core Scheduler 3.0 (S1 Focus 2.0 / X3 Apex 3.0 / G0 Gentle 3.0) · *Delta Force* &amp; *CS2* Game Studio + DLSS 4.5 · Full-Load Auto-OC &amp; Direct BIOS Write · Native Signed NVIDIA GPU OC · One-Click OS Reinstall
  </p>
  <p>
    <code>v1.8.3</code> ·
    <code>Windows 10 / 11 x64</code> ·
    <code>Built-in ZH/EN Bilingual UI</code> ·
    <code>AMD &amp; Intel · Desktop / Laptop</code> ·
    <code>Zero WinRing0 · Zero RTCore64</code> ·
    <code>Lite (Zero Kernel Driver) / Pro (Signed PawnIO)</code>
  </p>
  <p>
    <a href="https://syrgrid.vercel.app/"><strong>Official Website</strong></a> ·
    <a href="https://github.com/timexingxin/Syrgrid/releases/tag/v1.8.3"><strong>Download v1.8.3</strong></a> ·
    <a href="#pro-vs-lite-dual-edition-positioning">Pro vs Lite</a> ·
    <a href="#core-allocation-and-5-tier-game-scheduler">5-Tier Core Scheduler</a> ·
    <a href="#full-spectrum-deep-hardware-tuning">Deep Hardware Tuning</a> ·
    <a href="#compatibility-matrix-and-verifiable-trust-architecture">Compatibility &amp; Trust</a> ·
    <a href="#official-downloads-and-offline-verification">Offline Verification</a>
  </p>
</div>

<br />

<div align="center">
  <img src="assets/overview.png" width="96%" alt="Syrgrid Pro Hardware Overview and System Health Diagnostics" />
  <p><sub>Syrgrid Pro Hardware Overview: full system profile, display refresh-rate &amp; PCIe link diagnostics, per-core effective clock &amp; Curve Optimizer telemetry (Desktop Client natively supports built-in 中文 / English UI switching)</sub></p>
</div>

---

## Why Syrgrid

Tuning a Windows gaming rig for consistent frametimes and stable thermals traditionally meant juggling half a dozen disconnected utilities: hunting down clean Windows ISOs, worrying about missing NIC/Wi-Fi drivers after a reinstall, rebooting into motherboard BIOS dozens of times to test per-core Curve Optimizer offsets, running external stress scripts, manually tweaking process affinity masks, and installing legacy Ring-0 GPU tools for fan or V-F curves.

Meanwhile, competitive players who simply want smooth frametimes in online titles often avoid all-in-one tuning suites because bundled legacy kernel drivers and intrusive hardware write hooks expand OS risk and trigger strict kernel-level anticheat heuristics.

**Syrgrid addresses both audiences cleanly with two physically isolated editions built from the same verified codebase**, governed by three non-negotiable engineering invariants:

- **Measured closed-loop proof over placebo tweaks**: Core scheduling integrates PresentMon frametime capture with sandwich `A1(off) -> B(tuned) -> A2(off)` baseline drift validation; Auto-OC executes 6-vector stress workloads plus variable-duty transient core cycling so stability and gains remain independently verifiable.
- **Zero vulnerable legacy Ring-0 drivers**: Neither edition ever bundles, installs, or loads `WinRing0` (`CVE-2020-14979`) or `RTCore64.sys`. **Syrgrid Lite** runs with physically zero kernel drivers and zero startup UAC prompt; **Syrgrid Pro** uses only the open-source, digitally signed `PawnIO` driver on demand alongside OS-installed, NVIDIA-signed `nvapi64.dll` and `nvml.dll`.
- **Pre-write snapshots and 45-second boot/TDR circuit breakers**: Every OS tuning write, game rule, GPU offset, or motherboard BIOS transaction records a timestamped rollback snapshot first; startup CPU and GPU profiles arm 45-second crash / `nvlddmkm` TDR sentinels (`StartupCpuGuard` &amp; `StartupGpuGuard`) that automatically revert to safe stock defaults after an unclean reset.

---

## Pro vs Lite Dual-Edition Positioning

Syrgrid Lite and Syrgrid Pro are built from the same source tree, published side-by-side in every official GitHub Release, and **both desktop clients (Pro &amp; Lite) natively include instant built-in Simplified Chinese / English UI switching**. Each edition maintains its own `%LOCALAPPDATA%` directory, single-instance mutex, scheduled tasks, and update channel so both can coexist cleanly on the same PC—and **game scheduling rules configured in Syrgrid Lite can be imported into Syrgrid Pro in one click**.

### Syrgrid Lite — Pure One-Click Optimization + Core Allocation for Games (Zero-Driver Mainstream Choice)

No BIOS edits, no voltage writes, and **physically zero kernel drivers** (`CoreForge.HardwareWorker.exe`, `PawnIO`, and all `.sys` / `.bin` hardware modules are excluded at compile and package time). Launches directly under standard user privileges (`asInvoker`) without a startup UAC prompt, focusing purely on the two highest-impact pillars for online and everyday gaming:

1. **Pure One-Click Low-Latency Optimization**: Combines a `0.500 ms` OS timer wake-granularity guard, two-stage non-evicting Standby List memory purge (reclaims Priority-0 standby pages first and never calls `EmptyWorkingSet` against active game pages), read-only game asset PreCache warming, and input/presentation path tuning—every item saves a pre-write snapshot for one-click rollback.
2. **Topology-Aware Core Allocation &amp; User-Mode Game Scheduling**: Automatically scans local Steam, Epic, Riot, and WeGame libraries; on game launch, confines background noise away from primary cores, allocates cores according to your CPU topology, and applies 4D QoS priority (CPU / GPU / I/O / Memory), restoring everything cleanly on exit. Operates 100% in user mode with zero DLL injection and zero game memory reads/writes—naturally suited for strict kernel-anticheat titles such as *Delta Force* (ACE) and *VALORANT* (Riot Vanguard).

### Syrgrid Pro — Full-Spectrum Hardware, BIOS, GPU, Memory &amp; OS Deep-Tuning Workbench (Enthusiast Edition)

Includes the complete Syrgrid Lite optimization and automatic game-guardian experience while unlocking end-to-end silicon, firmware, and OS tuning:

1. **Full 5-Tier Core Scheduler + PresentMon A-B-A Frametime Workbench**: Extends `S1 Focus` / `D2 Dual-Engine` / `G0 Gentle` with **`X3 Apex` (3-track RHI render corridor &amp; shader-compile noise sink)** and **`P0 PureCore` (reboot-free per-game physical `SMT0` core fortress)**, paired with interactive core-pool topology mapping and dual-metric `1% Low` / `0.1% Low` A-B-A comparison.
2. **AMD &amp; Intel 6-Vector Full-Load Auto-OC + Direct BIOS Persistence**: Orchestrates six `y-cruncher` stress vectors (`BKT`, `BBP`, `SFTv4`, `N63`, `FFTv4`, `VT3`) layered with CoreCycler-style variable-duty transient core cycling, two-stage `+FMax` true high-frequency per-core search, atomic `AMD_ACPI` motherboard BIOS persistence with cold-boot readback verification, and guided Intel undervolting (IA CEP anti-collapse guard + 13 allowlisted MSRs).
3. **Native NVIDIA GPU Overclocking, V-F Sweet-Spot Undervolt Lock &amp; Custom Fan Control**: Binds directly to OS-signed `nvapi64.dll` + `nvml.dll` (zero `RTCore64.sys`), supporting RTX 20–50 core/VRAM offsets, downward `< 100%` power capping on locked VBIOS cards, 3-mode fan curves (`>= 85°C` mandatory `100%` override, automatic VBIOS handoff on exit), and a 45-second `StartupGpuGuard` boot TDR circuit breaker.
4. **DDR5 / Soldered LPDDR5X Timing Analysis &amp; Bandwidth/Latency Suite**: Desktop DDR5 SPD / UMC SMN timing decode, mathematical constraint validation, 3-tier tuning ladders, and HTML Clear-CMOS rescue cards; soldered mobile LPDDR5X automatically runs zero-risk read-only `NativeMemBench` cache and DRAM latency/bandwidth benchmarks.
5. **Windows Kernel, Interrupt, DWM &amp; Power Fine-Tuning Matrix**: Covers scheduling quantum, BCD timer policy, MSI interrupt mode, network stack, and hidden power settings with mandatory DryRun diff previews and rollback snapshots.
6. **10-Image Curated OS Catalog + Offline WinPE Reinstall &amp; Driver Continuity**: Automatically exports active Ethernet, Wi-Fi, NVMe, and chipset drivers prior to OS reinstall so the fresh desktop boots online immediately, enforced by USB drive formatting blocks and non-target partition staging.

<div align="center">
  <img src="assets/lite-home.png" width="92%" alt="Syrgrid Lite Zero-Driver Edition Home Screen" />
  <p><sub>Syrgrid Lite Zero-Driver Edition: zero-UAC launch, 4-point pre-game readiness check, one-click low-latency tuning, and automatic game scheduling guardian</sub></p>
</div>

| Dimension | **Syrgrid Lite (Zero-Driver Mainstream Edition)** | **Syrgrid Pro (Full Hardware &amp; OS Workbench)** |
| :--- | :--- | :--- |
| **Primary Role** | Pure one-click low-latency tuning + direct core allocation for games | Full-spectrum CPU, BIOS, GPU, DDR5, Windows kernel &amp; OS reinstall workbench |
| **Executable &amp; Drivers** | `SyrgridLite.exe` (`asInvoker`, zero startup UAC) · **Physically zero kernel drivers** (zero `.sys` / zero `HardwareWorker`) | `CoreForge.Host.exe` (`requireAdministrator`) · Open-source signed **PawnIO** (toggleable from top bar) + OS-signed `nvapi64` / `nvml` |
| **Core Allocation &amp; Game Scheduler** | Auto game scan + 3 user-mode tiers (`S1 Focus`, `D2 Dual-Engine`, `G0 Gentle`) + reboot-free hot isolation | Full 5-tier Core Scheduler (adds `X3 Apex` &amp; `P0 PureCore`) + interactive core pool + PresentMon A-B-A |
| **OS &amp; Memory Low-Latency Tuning** | Safe competitive preset, *Delta Force* &amp; *CS2* per-app driver suites (with DLSS 4.5 &amp; NVIDIA App checks), `0.500 ms` timer guard, two-stage standby purge, read-only PreCache, snapshot rollback | All Lite optimizations + dedicated **Game Studio** (*Delta Force* ACE-safe suite &amp; *CS2* 12-item per-app NVIDIA driver suite) + System Tune one-click NARAKA full low-latency preset + granular kernel / MSI / DWM / power matrix |
| **CPU / BIOS / GPU / DRAM Tuning** | Physically excluded (`LiteRpcAllowlist` enforces default-deny on all hardware write RPCs) | **6-vector Auto-OC + direct BIOS firmware write**, native signed NVIDIA GPU OC/fan control, DDR5 ladders &amp; `NativeMemBench` |
| **One-Click OS Reinstall** | Physically excluded | **10 curated gaming/stock OS images + offline WinPE + automatic NIC/Wi-Fi/NVMe driver continuity** |
| **Coexistence &amp; Bilingual UI** | Isolated `%LOCALAPPDATA%\SyrgridLite` · Built-in 中文 / English UI | Isolated `%LOCALAPPDATA%\CoreForgeStudio` · Built-in 中文 / English UI · **One-click Lite rule import** |

---

## Core Allocation and 5-Tier Game Scheduler

Built for AMD Single/Dual-CCD 3D V-Cache, hybrid Zen 5 + Zen 5c APUs, Intel 12th–14th Gen P+E, and Core Ultra (including HT-less Arrow Lake and `4P + 4 LP-E` Lunar Lake). Syrgrid Core Scheduler 2.0 operates **100% in user mode outside the game process**: it never injects DLLs, never hooks DirectX / Vulkan / OpenGL, and never calls `ReadProcessMemory` or `WriteProcessMemory`, relying exclusively on documented Windows `CpuSets` (`SetProcessDefaultCpuSets`, `SetThreadSelectedCpuSets`, `SetThreadIdealProcessorEx`) and 4D QoS priority APIs.

- **`S1 Focus 2.0` (Single-Lead Tracking · Lite Flagship &amp; Pro)**: Switches dual-CCD non-APUs (`9950X3D`) to `BackgroundMode.Isolation` on CCD1, keeps an overlapping `[0..3]` soft fence on `4C4T` and `>= 2` background LPs on `6C` LowPower, decouples whole-process `DisablePriorityBoost` when `AlgorithmRevision >= 3` (preserving primary thread `+1 AboveNormal`), caps sub-leads (`>=5 -> 2`, `4 -> 1`, `4C8T -> 0`), and enables `SoftCorridor` challenger exemptions.
- **`D2 Dual-Engine` (Thermally Spaced Dual-Lead · Lite &amp; Pro)**: Anchors primary and secondary lead threads across thermally spaced golden cores with anti-swap hysteresis while preserving a full-width worker pool for heavy teamfights and multi-core AAA open-world engines.
- **`X3 Apex 3.0` (3-Track RHI Exclusive · Pro 8C+ Flagship)**: Unifies worker pool budgeting via `EvaluateWorkerBudget` across lead stripping, 3rd-track RHI promotion, fallback corridors, and NoiseSink 3.0 (guaranteeing `>= 6` clean physical worker cores and capping NoiseSink at `<= 1` core on dual-CCD / `8P+16E` rigs with dedicated background cores), fixes descending strongest-first escape selection (`PlanJointLeadEscapes`), excludes `LP-E` and AMD `Zen 5c` compact cores from V9 primary big-core budgets, and protects parallel worker pools for *CS2* &amp; *Naraka*.
- **`P0 PureCore` (Physical `SMT0` Fortress · Pro)**: Constructs a reboot-free, per-game pure physical-core (`SMT0`) execution domain on `>= 6` big-core processors—eliminating intra-core SMT1 sibling contention and E-core jitter during gameplay and restoring all system threads the instant the game exits.
- **`G0 Gentle 3.0` (Zero-Overlap Purification &amp; Anticheat-First · Lite &amp; Pro)**: Single-CCD `>= 6C` defaults to `C1..N` with zero-overlap `Core 0` background fencing (auto-migrating legacy `v1.7.x` Gentle rules and disabling browser tail-core spillover), paired with non-intrusive golden-core soft guidance (single-shot silent breaker on ACE rejection), full-lifecycle zero `OpenThread` for Riot Vanguard (*VALORANT* &amp; *League of Legends*), and automatic purification onto 3D V-Cache CCD0 / pure P-cores.

<div align="center">
  <img src="assets/scheduler.png" width="96%" alt="Syrgrid 5-Tier Core Scheduler and Game Rule Engine" />
  <p><sub>Syrgrid Core Scheduler Workbench: 5 scheduling tiers, live 4D priority readback verification, interactive core-pool topology, and automatic background guardian</sub></p>
</div>

> Initial tier recommendations by CPU topology and workload are listed below; because real-world behavior varies with cooling and game patches, use Pro's built-in PresentMon A-B-A workbench against the Windows default baseline (`off`) to verify on your hardware.

| Platform / Representative Workload | Primary Recommendation | Alternative to Compare | Key Scheduling Mechanics &amp; Notes |
| :--- | :--- | :--- | :--- |
| **AMD Single-CCD X3D** (`9800X3D` / `7800X3D` / `5800X3D`) | **`X3 Apex`** (**`D2 Dual-Engine`** / **`S1 Focus`** on Lite) | **`P0 PureCore`** for tactical FPS | Reserves interrupt-heavy physical Core 0 for DPC/background tasks; switch to **`G0 Gentle`** with empty `ReservedCpuSets` for strict anticheat shooters |
| **AMD Dual-CCD X3D** (`9950X3D` / `7950X3D` / `9955HX3D`) | **`X3 Apex`** / **`P0 PureCore`** | **`G0 Gentle`** (anticheat); **`D2 Dual-Engine`** (Lite) | Automatically converges game threads onto the 3D V-Cache CCD while parking or isolating background load on the secondary CCD |
| **AMD Hybrid Mobile APU / 6-Core** (`HX 370` / `9600X`) | **`D2 Dual-Engine`** / **`S1 Focus`** | **`G0 Gentle`** for strict anticheat titles | Recognizes full-IPC `Zen 5c` cores, peeling off only 1–2 tail cores for background noise while locking leads onto high-clock `Zen 5` cores |
| **Intel 12th–14th Gen &amp; Core Ultra** (`14900K` / `285K` / `258V`) | **`X3 Apex`** / **`P0 PureCore`** | **`D2 Dual-Engine`** on Lite or heavy AAA | Dedicates P-cores to games and E-cores to background load; avoids L3-less SoC `LP-E` on Core Ultra 100H and expands Lunar Lake to a 6-thread anti-starvation pool |
| ***Naraka: Bladepoint*** | **`P0 PureCore`** / **`X3 Apex`** | **`D2 Dual-Engine`** on laptops / Lite | Pro coordinates backup-guarded `boot.config` worker thread matching, read-only asset PreCache, two-stage Standby purge, and `0.500 ms` timer |
| ***Delta Force*, *VALORANT* &amp; Strict Anticheat Titles** | **`G0 Gentle`** | **`D2 Dual-Engine`** (`HardBind=OFF`) | Pure user-mode soft `CpuSets` with hard affinity masks and `ReservedCpuSets` disabled; Syrgrid Lite delivers a 100% zero-kernel-driver footprint |

---

## Full-Spectrum Deep Hardware Tuning

For hardware enthusiasts and overclockers, Syrgrid Pro unifies CPU, motherboard firmware, GPU, and DRAM validation loops inside a single safety-gated desktop workbench:

- **6-Vector Full-Load Auto-OC (AMD &amp; Intel)**: Offers Quick, Standard, and **Full-Load Acceptance** rigor presets, orchestrating six `y-cruncher` vectors (`BKT`, `BBP`, `SFTv4`, `N63`, `FFTv4`, `VT3`) plus **CoreCycler-style variable-duty transient core cycling** to catch light-load transient black screens (`WHEA 18/19`) and clock stretching hidden by static all-core tests; supports two-stage `+FMax` per-core Curve Optimizer tuning with automatic faulty-core identification and step-back recovery across unexpected reboots.
- **Direct BIOS Firmware Write &amp; Cold-Boot Readback Verification**: Uses atomic `AMD_ACPI` transactions with single-slot fallback isolation to persist validated per-core CO, FMax, and PPT/TDC/EDC directly into motherboard firmware and verifies persistence automatically on the next cold boot (detecting override conflicts from ASUS `Ai Tweaker`, MSI `OC`, or GIGABYTE `Tweaker` top-level menus), complete with live per-core manual fine-tuning and a full reset override mode; Intel platforms support 13 allowlisted MSR power/thermal limits and guided undervolting with IA CEP throughput anti-collapse checks.
- **Native Signed NVIDIA GPU Tuning &amp; DDR5 Memory Suite**: Talks directly to OS-signed `nvapi64.dll` + `nvml.dll` (zero `RTCore64.sys`), supporting core/VRAM offsets (including GDDR6X/GDDR7 `> +1500 MHz` ECC retransmission frametime warnings), V-F sweet-spot undervolt locks, downward `< 100%` power capping on locked VBIOSes, 3-mode fan curves (`>= 85°C` mandatory `100%` override), and 45-second `StartupGpuGuard` TDR protection; paired with desktop DDR5 SPD/SMN timing ladders, HTML Clear-CMOS rescue cards, and cross-platform read-only `NativeMemBench` cache/DRAM latency and bandwidth benchmarking.
- **Pinned Third-Party Binaries (Pro)**: `PawnIO_setup.exe` (`1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032`), `MicrosoftEdgeWebview2Setup.exe` (`32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4`), and `IntelMSR.bin` (`30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12`) are SHA-256 pinned and checked via `WinVerifyTrust` prior to execution.

<div align="center">
  <img src="assets/cpu-auto-oc.png" width="96%" alt="Syrgrid Pro Full-Load Auto-OC and Direct Motherboard BIOS Write Workbench" />
  <p><sub>CPU Auto-OC &amp; BIOS Persistence: 3-rigor per-core optimization, two-stage FMax/PBO coordination, BIOS direct-write capability check, and live per-core fine tuning</sub></p>
</div>

---

## One-Click OS Reinstall and Driver Continuity

Reinstalling a clean Windows gaming environment no longer requires USB flash drives, manual ISO hunting, or losing network connectivity on first boot (available in Syrgrid Pro):

- **10-Image Curated &amp; Stock Windows Catalog**: Includes QianLian QLWH 23H2 / 26H2, DunOS Win11 / Win10 Clean, ApexOS Win10 Performance, XOS 11, and official Microsoft Windows Pro images with streaming `SHA-256` verification and HTTP `Range` resume, plus direct local `.iso` / `.wim` / `.esd` image import.
- **Offline WinPE + Automatic Critical Driver Continuity**: Scans and exports your machine's active Ethernet, Wi-Fi, NVMe storage, and chipset drivers prior to reinstall so the fresh Windows desktop comes online with storage and network drivers intact.
- **Physical Partition Isolation &amp; Lossless Rollback Guards**: Hard-blocks external USB drives from accidental formatting, enforces staging of OS images and driver backups onto a non-target NTFS partition, and backs up pre-staging configuration (`EasyRC.INI.syrgrid.bak`) for one-click lossless cancellation.

<div align="center">
  <img src="assets/os-reinstall.png" width="96%" alt="Syrgrid Pro One-Click Gaming OS Reinstall and Driver Continuity Workbench" />
  <p><sub>OS Reinstall &amp; Driver Continuity: non-target partition staging isolation, USB formatting guardrails, 10-image OS catalog, and offline driver continuity</sub></p>
</div>

---

## Game Studio (*Delta Force* &amp; *CS2*) and Verifiable Trust Architecture

`v1.8.3` ships **full-stack Simplified Chinese / English live bilingual UI** across Syrgrid Pro, Syrgrid Lite, system tray menus, and the single-file installer (with automatic Windows UI language detection on first launch), overhauls **Smart Game Asset PreCache &amp; Safe Maintenance UX**, and retains **Main-Thread Exclusive Core (`StrictExclusiveLeadCore`)** plus the dedicated **Game Studio** for ***Delta Force*** and ***Counter-Strike 2 (CS2)*** (backed by `1,535` automated Release contract and security regression tests: `947` Core + `588` Engine):

- **Smart Game Asset PreCache Overhaul, Guaranteed No-Escalation Standby Clean &amp; Lite Banner Fix (`v1.8.3`)**: Fixes *NARAKA: BLADEPOINT* extensionless Unity `*_Data\StreamingAssets\` binary asset discovery and expands formats to `.vpk` (*CS2*), `.pck`, `.wad`, `.cas`, and `.rpf` while excluding `webviewsupport`/`cef` browser `.pak` noise; removes `FileOptions.SequentialScan` and uses per-handle `SetFileInformationByHandle(FileIoPriorityHintInfo = IoPriorityHintVeryLow)` so disk I/O stays ultra-low without demoting thread memory priority; warms game hot assets FIRST before GPU shader cache (`min(1024 MB, budget / 3)` with exact-offset spillover) and displays measured `StandbyDeltaMb` growth; adds bounded dynamic installed-game discovery (capped at 8 targets prior to scanning) and outer `VALORANT\live` unwrapping; enforces `allowEscalationToFull: false` on "Low-Priority Only (Keep PreCache)", adds 2-step Shader full-reset confirmation, neutral cyan Standby bars with legends, per-folder Defender exclusion selection, and fixes Lite's coexistence banner header overlap. Fail-closed binary verification confirms `SyrgridLite-Portable-win-x64.zip` (`72.61 MB`) contains `0` `.sys`, `0` `HardwareWorker`, and `0` `*PawnIO*` resources (`CoreForge.Engine.dll` verified `LOADED:CoreForge.Engine`).
- ***CS2* One-Click 12-Item Per-App Driver Suite (Pro &amp; Lite)**: Applies 12 legacy NVIDIA driver settings strictly to the `cs2.exe` NVAPI DRS profile without touching global settings or other games. Supports both **Fixed Refresh (V-Sync Off)** and **G-SYNC Compatible (G-SYNC + V-Sync On)** monitor branches, High Performance / Performance texture quality selection, Low Latency Mode = Off so in-game NVIDIA Reflex takes over, live 12-item readback verification, pre-write snapshot rollback, 1-click driver default restore, and topology-aware `cs2.exe` Core Scheduler linkage (with `isolation.hot.set` gated on rule save success)—with zero unsolicited launch options or game config edits.
- ***Delta Force* ACE-Safe One-Click Suite &amp; DLSS 4.5 Model Selector (Pro &amp; Lite)**: Orchestrates an ACE-safe OS low-latency preset (`0.500 ms` timer, windowed flip optimizations, shortest keyboard repeat, NIC TCP NoDelay—strictly excluding high-risk OS/defender overrides and defaulting `includeStandbyClean` to `false`), links pure user-mode **Gentle 3.0 / Dual-Engine 2.0** scheduling + Dynamic Hot Isolation, detects conflicting static `ReservedCpuSets` with 1-click clearing, and binds official NVAPI DRS (`0x10E41DF3`) for 5 **DLSS 4 / 4.5 model presets** (`Latest`, `Preset M`, `Preset K`, `Preset L`, `Default`). Zero `.ini` or `.dll` file tampering, paired with an interactive 16-item competitive graphics checklist.
- **Integrated NVIDIA App Companion Settings (Pro &amp; Lite)**: Surfaces the 2 recommended NVIDIA App client checks across both *Delta Force* and *CS2* suites (`Settings -> Features / Connect Agents & Apps -> Allow AI Agents to Control NVIDIA App: Off` and `System -> Performance -> Automatic Tuning`) alongside 1-click NV App Auto-Optimize blocking and cross-card check sync.
- **Syrgrid Lite Dedicated User-Mode "Core Pool" Page (Zero Kernel Driver)**: Adds a dedicated **Core Pool** sidebar page displaying CCD / 3D V-Cache / P+E physical cores and logical threads with scope switching (`Global + All Rules`, `Focus / Dual Only`, or per-game custom pools). Saving directly syncs managed rules and hot-applies to live games with `GetProcessDefaultCpuSets` readback verification.
- **Zero-Trust Community Preset Sandbox &amp; Zero-PII Exporter (`SYRGC1`)**: Built-in read-only sandbox inspects `SYRGC1` (NIST P-256 `ES256`) signed envelopes and `.syrgrid-preset.json` files (`<= 256 KiB`, JSON depth `<= 16`), hard-blocking unsafe silicon voltages (`VSOC > 1300 mV`), thermal fan traps, `AutoApplyOnStartup=true` persistence injection, script/registry/path traversal payloads, and hardware-OC field smuggling into Lite—with zero hardware writes. Exporting presets automatically strips Windows usernames, emails, IP/MAC addresses, Wi-Fi credentials, and license tokens.
- **Multi-Platform Compatibility Classification &amp; Tamper-Evident A-B-A Proof Seals**: Automatically classifies local CPU / GPU / DRAM into canonical compatibility slots with honest read-only fallback indicators for non-NVIDIA GPUs or soldered LPDDR5X; the PresentMon workbench seals `A1(off) -> B(tuned) -> A2(off)` sessions satisfying `<= 5.0%` baseline drift into `ProofSealSha256` digests with bilingual Zero-PII report cards.
- **Update &amp; Mirror Supply-Chain Hardening (`SYRGM1` &amp; Anti-SSRF)**: Enforces `SYRGM1` offline-signed release manifest verification with anti-downgrade floors, mandatory 64-hex `SHA-256` checks across all download channels, post-extraction Authenticode signature continuity checks on portable `.zip` binaries, and DNS private/loopback/metadata IP blocking (anti-SSRF) on custom OS mirror URLs.
- **Public Technical Specifications &amp; Standalone Verifier**:
  - [Multi-Platform Hardware &amp; Anticheat Compatibility Matrix](./docs/HARDWARE-COMPATIBILITY-MATRIX.en.md)
  - [PresentMon A-B-A Benchmark SOP &amp; Open Beta Protocol](./docs/BENCHMARK-AND-BETA-PROTOCOL.en.md)
  - [Public Security Verification Evidence, Signing Runbook &amp; Commercial IP Boundary](./docs/PUBLIC-VERIFICATION-AND-IP-BOUNDARY.en.md)
  - [Security Architecture, Driver Inventory &amp; Privilege Boundary Disclosure](./SECURITY-AND-TRUST.en.md)
  - [Standalone Read-Only Release &amp; Benchmark Proof Verifier (`tools/Verify-SyrgridTrust.ps1`)](./tools/Verify-SyrgridTrust.ps1)

---

## Official Downloads and Offline Verification

All official release packages and `SHA256SUMS.txt` are published on [GitHub Releases](https://github.com/timexingxin/Syrgrid/releases/tag/v1.8.3). Community builds compiled without an active commercial OV/EV or Azure Trusted Signing certificate honestly report `authenticodeSigned: false` in `build-provenance.json`.

| Release Asset | File Name | Size | Direct Download (v1.8.3) | SHA-256 Checksum |
| :--- | :--- | :--- | :--- | :--- |
| **Syrgrid Pro Installer (Full Workbench)** | `Syrgrid-Setup-win-x64.exe` | `186.06 MB` | [Download Setup](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/Syrgrid-Setup-win-x64.exe) | `8e1fe07ea7796e24f10f8f3071ed024d64e00bc42e9565232bf103e4314f0e6b` |
| **Syrgrid Pro Portable (Full Workbench)** | `Syrgrid-Portable-win-x64.zip` | `113.40 MB` | [Download Pro ZIP](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/Syrgrid-Portable-win-x64.zip) | `84079a8246088b076131f1eac1c1c07a50607498526f1e4aa8ea911bbb5846da` |
| **Syrgrid Lite (Zero-Driver Mainstream)** | `SyrgridLite-Portable-win-x64.zip` | `72.61 MB` | [Download Lite ZIP](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/SyrgridLite-Portable-win-x64.zip) | `7edba5bc19fb7d18228c610ffd72cb3114677fe984d9da04ecaf18f1d78e05bc` |

Verify `SHA-256` checksums, zero-driver Lite archive hygiene, and the absence of vulnerable third-party kernel drivers in Windows PowerShell before running:

```powershell
# 1. One-command read-only audit of SHA256SUMS, Lite zero-driver archive entries, and host driver hygiene
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .

# 2. Or check SHA-256 hashes and vulnerable third-party driver services using built-in cmdlets
Get-FileHash -Algorithm SHA256 .\Syrgrid-Setup-win-x64.exe, .\Syrgrid-Portable-win-x64.zip, .\SyrgridLite-Portable-win-x64.zip -ErrorAction SilentlyContinue
Get-Service -Name "WinRing0_1_2_0", "RTCore64" -ErrorAction SilentlyContinue
```

> **Engineering Scope &amp; Hardware Disclaimer**: Adjusting OS timer resolution (`0.500 ms` via `NtSetTimerResolution`) refines Windows kernel periodic timer and thread wake granularity rather than end-to-end peripheral input latency. CPU undervolting/overclocking, GPU clock offsets, and DDR5 timing changes depend on individual silicon quality, motherboard VRM delivery, and thermal headroom; always back up critical data and confirm your motherboard's `Clear CMOS` recovery procedure before writing firmware settings or reinstalling Windows.
