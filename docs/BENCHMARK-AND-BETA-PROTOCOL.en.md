<p><kbd><a href="../README.en.md">← Back to Home</a></kbd> &nbsp; <a href="./BENCHMARK-AND-BETA-PROTOCOL.md">简体中文</a> · <strong>English</strong></p>

# Syrgrid (v1.7.0) Reproducible Multi-Platform Game Benchmark SOP &amp; Open Beta Protocol

This specification defines a **standardized, third-party verifiable, Zero-PII** game performance Standard Operating Procedure (SOP) and community Beta submission protocol for hardware reviewers, independent performance/security auditors, and Beta testers.

Related documents:
- Project Overview Home: [../README.en.md](../README.en.md) (简体中文: [../README.md](../README.md))
- Multi-Platform Hardware &amp; Anticheat Compatibility Matrix: [./HARDWARE-COMPATIBILITY-MATRIX.en.md](./HARDWARE-COMPATIBILITY-MATRIX.en.md)
- Security Architecture &amp; Privilege Boundary Disclosure: [../SECURITY-AND-TRUST.en.md](../SECURITY-AND-TRUST.en.md)
- Public Verification Evidence, Signing Runbook &amp; Commercial IP Boundary: [./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.en.md](./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.en.md)

---

## 1. Benchmark Honesty Red Lines (Zero Cherry-Picked Screenshots or Fabricated Numbers)

Any core scheduler or system optimization tool that publishes only isolated peak-FPS screenshots or one-way runs ("cold stock first, warm tuned second" or vice versa) cannot rule out **GPU/CPU thermal throttling, first-pass PSO shader compilation stutters, lobby player-count variance, or run-to-run noise**. Every official and community benchmark dataset published for Syrgrid must enforce four non-negotiable rules:

1. **No one-way comparisons—mandatory A-B-A sandwich ordering**: Captures must execute continuously within the same session in **`A1 (Windows default off) -> B (Syrgrid target tier) -> A2 (back to Windows default off)`** order, bracketing the tuned runs between opening and closing `off` baselines to prove absence of thermal decay or scene drift.
2. **Zero simulated preview data**: Raw `.csv` captures and companion `<capture>.meta.json` manifests must record `isPreviewSimulated: false` (`PresentMonReportBuilder` automatically stamps a prominent warning banner onto any report containing preview-simulated data, and community proof validation rejects it outright).
3. **Uncontaminated Windows default (`off`) baseline**: While recording `off` baselines, the target game rule must be disabled, **user-mode Dynamic Hot Core Isolation must be `OFF`** (`hotIsolationEnabled: false`), and `ReservedCpuSets` (`bootReservedLps`) must remain empty unless explicitly conducting a dedicated kernel-reservation control experiment.
4. **Zero fabricated numbers on unmeasured hardware**: Any hardware slot that has not yet accumulated verified A-B-A raw PresentMon `.csv` proof packs must remain explicitly labeled **`OPEN — Recruiting Real-Hardware A-B-A Captures`**—never filled with extrapolated estimates.

---

## 2. Strict A-B-A Benchmark Execution Protocol

### 2.1 Pre-Capture Environment Lock Checklist
- **Graphics &amp; Frame-Cap Lock**: Disable V-Sync, disable in-game and driver-level FPS caps, and disable dynamic resolution scaling; keep DLSS / FSR / XeSS quality presets identical across `A1`, `B`, and `A2`; **disable Frame Generation (DLSS FG / FSR FG) by default** so PresentMon measures true engine simulation and scheduling frametimes (if testing with Frame Generation enabled, explicitly tag the scenario `FG=ON` and never mix it with native-frame runs).
- **Shader &amp; Map Warm-Up**: Before recording Round 1, complete **one unscored full warm-up traversal** along the exact test route to eliminate first-run texture streaming and PSO shader-compilation stalls.
- **Background Load Consistency (Two Standardized Tracks)**:
  - **Track-Clean (Pure Baseline Track)**: Close unrelated browsers, game patchers, dynamic RGB lighting animations, and third-party process schedulers (such as Process Lasso—the built-in environment snapshot automatically flags `externalSchedulerDetected`).
  - **Track-Multitask (Real-World Multitasking Track)**: Keep a fixed, deterministic background workload active throughout `A1 / B / A2` (for example, OBS `1080p60` local recording or a looping local browser video + voice client) to quantify background noise isolation on hybrid P+E and Dual-CCD systems.

### 2.2 Standard Capture Rounds &amp; Baseline Drift Gates

| Phase | Mode Tag (`ModeTag`) | Minimum Rounds &amp; Duration per Round | Acceptance Gate &amp; Re-Test Rule |
|---|---|---|---|
| **Phase A1 (Opening Baseline)** | `off` (Windows default scheduler) | **>= 3 rounds** (or 2 opening + 1–2 closing rounds totaling >= 3 `off` rounds), **>= 30 s** active capture per round (**60 s** recommended, `5 s` start delay) | Establishes native OS frametime distribution at steady-state thermal equilibrium. |
| **Phase B (Target Syrgrid Tier)** | `gentle` / `v7` / `v8` / `v9` / `v10` | **>= 3 rounds**, **>= 30 s** active capture per round (**60 s** recommended, identical length to `A1`) | Wait `10–15 s` after switching modes so thread steering converges before starting capture; multi-tier comparisons follow `A1 -> B1 -> B2 -> A2`. |
| **Phase A2 (Closing Baseline)** | `off` (reverted to Windows default) | **>= 1–3 rounds** (2 opening + 2 closing `off` rounds recommended, matching `A1` duration) | **Hard Baseline Drift Gate**: `Avg FPS` drift between `A1` and `A2` `off` baselines must be **`<= 5.0%`** (community Beta acceptance gate); strict laboratory grading in `PresentMonReportBuilder` audits **`Avg FPS` spread `<= 3.0%` and `1% Low` spread `<= 6.0%`**. Exceeding the drift ceiling indicates chassis/laptop heat soak or scene drift—discard the session and re-test after thermal stabilization. |

---

## 3. Standardized Reproducible Scenarios Across Seven Representative Games

To ensure cross-machine comparability across reviewers and community testers, use the deterministic replay or fixed-route scenarios below (never use live matchmaking lobbies with variable player counts for A-B-A comparisons):

| Title | Target Executable (`ExeName`) | Anticheat &amp; Hard Constraints | Recommended Tiers to Compare | Standardized Reproducible Test Scenario (`>= 30–60 s x 3`) |
|---|---|---|---|---|
| **Counter-Strike 2 (CS2)** | `cs2.exe` | VAC | `V8` (Dual-Engine) / `V9` (Apex 2.0) / `V10` (PureCore 2.0, Pro `>= 6` big cores) | **Deterministic `.dem` Replay or Workshop Benchmark Map**: play back a local 5v5 smoke/flash firefight `.dem` recording (`playdemo <name>` in console, skipping the initial 15 s load and capturing the exact same `60 s` tick window) or the CS2 FPS Benchmark fixed camera script; leave launch thread flags untouched and lock graphics preset. |
| **Naraka: Bladepoint** | `NarakaBladepoint.exe` | NEAC (`HardBind=OFF`) | Desktop `>= 6` big cores: `V10` / `V9`<br>Laptop / Lite: `V8` / `V7` | **Free Training Island / Custom Solo Room Fixed Route**: lock DX12 with Frame Generation `OFF`; loop a fixed `60 s x 3` grapple traversal + 3-AI-bot parry/ultimate VFX sequence from spawn; if also evaluating `boot.config`, record three separate groups (`off` vs. `Scheduler Only` vs. `Scheduler + boot.config`). |
| **Delta Force** | `DeltaForceClient-Win64-Shipping.exe` (incl. `_BE.exe`) | ACE (CN) / BattlEye (Global)<br>**Mandatory `HardBind=OFF`, `ReservedCpuSets=OFF`** | **`Gentle 2.0`** (Syrgrid Lite preferred, or Pro Gentle 2.0) | **Firing Range / Offline Warfare Drill Fixed Route**: after shader pre-compilation finishes, run a fixed `45–60 s` full-target ADS firing + smoke-grenade sprint loop at the Firing Range for `3` consecutive rounds per phase. |
| **VALORANT** | `VALORANT-Win64-Shipping.exe` | Riot Vanguard<br>**Mandatory `HardBind=OFF`, `ReservedCpuSets=OFF`** | **`Gentle 2.0`** (Syrgrid Lite zero-driver edition recommended) | **The Range Fixed Ability &amp; Strafe Sequence**: spawn Practice Bots, deploy Sage Barrier Orb + 3 smokes, and execute a fixed `45 s x 3` counter-strafe burst-fire drill; keep `RawInputBuffer` strictly identical across all phases. |
| **League of Legends** | `League of Legends.exe` | ACE (CN) / Vanguard (Global)<br>**Mandatory `HardBind=OFF`, `ReservedCpuSets=OFF`** | **`Gentle 2.0`** or soft-`CpuSets` `V7` (Focus) | **Client `.rofl` Replay `1.0x` Late-Game Baron Teamfight**: select a post-25-minute 5v5 full-ability Baron pit teamfight replay, lock camera to the same champion, uncap FPS, and capture the exact same in-game clock window (e.g., `26:10–26:55`, `45 s`) across `3` replays per phase. |
| **Cyberpunk 2077** | `Cyberpunk2077.exe` | No kernel anticheat (tests hybrid P+E &amp; Dual-CCD throughput/tail pacing) | `V8` / `V9` / `V10` | **Built-in Benchmark (`~64 s` automated camera pass)**: run CPU-sensitive `1080p` or `1440p` with **Crowd Density: High** and Frame Generation `OFF`, executing `3` consecutive benchmark passes per mode. |
| **Black Myth: Wukong** | `b1-Win64-Shipping.exe` | No competitive anticheat (UE5 Lumen/Nanite concurrent streaming workload) | `V8` / `V9` / `Gentle 2.0` + two-stage low-priority Standby purge | **Official Benchmark Tool / Fixed Keeper's Shrine Route**: run the official built-in benchmark camera flythrough (`>= 60 s x 3`) or a fixed Black Wind Mountain stream sprint route; keep Frame Generation `OFF` when evaluating scheduler frametime variance (or explicitly label `FG=OFF/ON`). |

---

## 4. Mandatory Disclosure Metrics &amp; Tamper-Evident SHA-256 Proof Seals

Exporting a completed session from Syrgrid's built-in PresentMon workbench (or placing official PresentMon inside `engines\`) produces **raw `.csv` captures + companion `<capture>.meta.json` files + aggregated `report.md` / `report.json` + `.proof.json`**. Valid benchmark submissions must disclose all metric groups below without omitting unfavorable columns:

| Metric Category | Required Fields | Calculation Standard &amp; Engineering Purpose |
|---|---|---|
| **Throughput &amp; Dual-Definition Tail FPS** | `Avg FPS` (Median / Mean / StdDev / `CV%`)<br>`1% Low (P99)` = `1000 / P99FrameTimeMs`<br>`1% Low Avg` (mean of slowest 1% frames converted to FPS)<br>`0.1% Low (P99.9)` = `1000 / P999FrameTimeMs` | **Dual-definition side-by-side disclosure**: `P99 / P99.9` percentiles quantify consistent tail pacing bounds, while slowest-`1%` average exposes severe multi-frame stalls—reporting both eliminates metric cherry-picking. |
| **Frametime Percentiles &amp; Stutter Counts** | `P95 / P99 / P99.9 FrameTime (ms)`<br>`FrameTimeStdDevMs`<br>`Stutter >25ms`, `>50ms`, and `>2x Avg` frame counts | Directly quantifies player-perceptible micro-stutters (`> 25 ms`) and hard hitches (`> 50 ms`), alongside `Hardware: Independent Flip` presentation ratio. |
| **Syrgrid Self-Overhead** | `CoreForgeHostAvgCpuPct` / `PeakCpuPct` &amp; `AvgWorkingSetMb`<br>`CoreForgeWorkerAvgCpuPct` / `AvgWorkingSetMb` (`0` on Lite)<br>`CoreForgeTotalAvgCpuPct` &amp; `SystemAvgAvailableRamMb` | Proves transparently that the scheduler itself consumes negligible resources (typical fullscreen host CPU overhead stays well below `0.5%`). |
| **Environment Snapshot &amp; Raw CSV Digests** | CPU topology (cores/threads/CCD/X3D/Hybrid), GPU &amp; driver version, DRAM summary, OS Build, timer resolution, `HAGS / GameMode / VBS / HVCI` state, and **64-hex SHA-256** of every raw `.csv` | Enables any third-party auditor to verify that every aggregate number in `report.json` derives directly from unmodified raw PresentMon `.csv` frame rows. |

Third-party reviewers and Beta maintainers can run the standalone read-only verifier [`../tools/Verify-SyrgridTrust.ps1`](../tools/Verify-SyrgridTrust.ps1) to recompute `ProofSealSha256` inside `.proof.json`, verify the `<= 5.0%` A1-B-A2 baseline drift gate (`VerifiedReproducible`), and match every raw PresentMon `.csv` file on disk:

```powershell
# Option A (Recommended): Recompute ProofSealSha256, audit A-B-A baseline drift, and verify all raw CSV SHA-256 digests
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 `
    -BenchmarkProofJson .\capture.proof.json `
    -CsvPaths .\captures\

# Option B: Manually print lowercase SHA-256 digests of all raw PresentMon CSV files for cross-checking against report.json
Get-ChildItem -Filter "*.csv" | ForEach-Object {
    $h = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    "{0}  {1}" -f $h, $_.Name
}
```

---

## 5. Open Beta Hardware Recruitment Slots &amp; Safety Rollback Checklist

### 5.1 Hardware Platform Beta Recruitment Matrix (v1.7.0 Cohort)

In addition to our `AMD Ryzen 7 9800X3D` single-CCD X3D reference pipeline and `1,303+` automated multi-topology contract tests, Syrgrid is recruiting real-world community A-B-A proof packs across **10 canonical desktop and mobile hardware slots** (targeting `>= 3` independent motherboards/cooling setups per slot):

| Slot ID | Target Hardware Platform Class | Representative CPUs / Form Factors | Recommended Edition &amp; Primary Validation Focus | Current Public Data Status |
|---|---|---|---|---|
| `BETA-CPU-01` | AMD Single-CCD X3D Desktop | `9800X3D` / `7800X3D` / `5800X3D` | Pro &amp; Lite: `Gentle 2.0` (anticheat shooters) and `V9 / V10` (*CS2* / *Naraka* / *CP2077*) tail-frametime pacing | Lab `9800X3D` reference pipeline active; open for multi-rig cross-validation |
| `BETA-CPU-02` | AMD Dual-CCD X3D Desktop | `9950X3D` / `7950X3D` / `9900X3D` | Pro &amp; Lite: cross-CCD convergence and `LowPower` vs. `Isolation` `1% Low` pacing under streaming/recording load | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-03` | AMD Dual-CCD X3D Flagship Laptops | `Ryzen 9 9955HX3D` / `7945HX3D` | Pro &amp; Lite: secondary-CCD `LowPower` sleep impact on frametime consistency and mobile thermal envelope | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-04` | AMD Zen 4 / Zen 5 Non-X3D | `9700X / 9600X / 9950X` / `8845HS` | Lite &amp; Pro: 6C/8C/16C non-X3D Core 0 background stripping and two-stage Standby purge gains | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-05` | AMD Hybrid Zen 5 + Zen 5c APUs | `Ryzen AI 9 HX 370` / `AI 7 350` | Lite &amp; Pro: peeling off `1–2` `Zen 5c` cores while preserving high-IPC hybrid worker pool in AAA/esports + `NativeMemBench` | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-06` | Intel 12th–14th Gen P+E Desktop | `i9-14900K / 13900K`, `i7-14700K`, `i5-13600K` | Pro &amp; Lite: pure P-core game pool + E-core background confinement and reboot-free `V10` pure P-core `SMT0` array | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-07` | Intel 13th/14th Gen HX/H Gaming Laptops | `i9-14900HX / 13900HX`, `i7-13700H`, `i5-13500H` | Pro &amp; Lite: `0.1% Low` hitch reduction under mobile thermal limits when E-cores absorb OBS/browser load | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-08` | Intel Core Ultra 100H 3-Tier Hybrid Laptops | `Core Ultra 9 185H` / `Ultra 7 155H` | Lite &amp; Pro: 3-tier `P + E + SoC LP-E` classification preventing game worker spill onto L3-less `LP-E` island cores | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-09` | Intel Core Ultra 200S / 200HX (Arrow Lake) | `Core Ultra 9 285K` / `Ultra 7 265K` / `275HX` | Pro &amp; Lite: HT-less P+E `V8 / V9` dual-lead thermal spacing and CUDIMM `NativeMemBench` | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |
| `BETA-CPU-10` | Intel Core Ultra 200V (Lunar Lake) | `Core Ultra 7 258V` / `Ultra 9 288V` (Ultrabooks / Handhelds) | **Syrgrid Lite** preferred: `4P + 4 LP-E` recruitment of 2 stronger E-cores into a 6-thread anti-starvation worker pool | **`OPEN` — Recruiting Real-Hardware A-B-A Captures** |

### 5.2 Beta Tester Safety Pre-Flight &amp; 10-Second Rollback Checklist (Mandatory)

Before running any Beta benchmark, verify all five safety items below so any configuration can be **reverted losslessly within 10 seconds**:

- [ ] **1. Verify release checksums and pick the minimal required edition**: Testers evaluating game core scheduling, timer resolution, or anticheat compatibility can run the zero-driver portable package **`SyrgridLite-Portable-win-x64.zip`**; testers evaluating native GPU OC, integrated PresentMon automation, or CPU/DDR5 tuning should run **`Syrgrid Pro`**, verifying `SHA256SUMS.txt` first via `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .\artifacts` (consult [`./HARDWARE-COMPATIBILITY-MATRIX.en.md`](./HARDWARE-COMPATIBILITY-MATRIX.en.md) for recommended tiers).
- [ ] **2. Save a pre-test baseline snapshot and test one-click rollback**: Open *System Tuning / Snapshot Center*, create a manual snapshot named `Pre-Beta-Baseline` (saved under `%LOCALAPPDATA%\CoreForgeStudio\snapshots\` or `%LOCALAPPDATA%\SyrgridLite\snapshots\`), and confirm one-click rollback restores registry and IFEO keys cleanly.
- [ ] **3. Keep "Apply Overclock at Startup" disabled during exploratory runs**: Test GPU clock/undervolt profiles or CPU Curve Optimizer / undervolt offsets manually first with startup auto-apply `OFF`. Even when startup apply is enabled later, Syrgrid Pro arms **`StartupGpuGuard` and `StartupCpuGuard` 45-second crash / TDR circuit breakers** (`gpu-applying.sentinel` / `cpu-applying.sentinel`): if a black-screen reset or `nvlddmkm` TDR event (`Event ID 4101 / 14 / 153`) occurs within 45 seconds, the next boot automatically trips the breaker and restores stock clocks and VBIOS auto-fan control—never delete `.sentinel` files manually.
- [ ] **4. Prepare Clear-CMOS rescue card before desktop DDR5 timing tests**: Soldered LPDDR5X and DDR4 systems run zero-risk read-only `NativeMemBench` only; desktop DDR5 testers must export and photograph their local `rescue-card-*.html` on a phone and locate the motherboard's physical `Clear CMOS` button/jumper before applying timing ladders.
- [ ] **5. Verify clean post-test restore**: After completing A-B-A captures, switch game rules back to `OFF` (or delete them), disable Dynamic Hot Isolation, click *Restore Factory Default (Slot 0)* in the GPU workbench, and exit the app—confirming GPU fans return to VBIOS control and zero unwanted scheduled tasks remain.

---

## 6. Zero-PII Submission Template &amp; Local Scrubbing Self-Check

### 6.1 Strictly Prohibited Personal Data (PII)
Syrgrid's built-in PresentMon proof card records hardware SKUs and frametime statistics only, and automatically scrubs local user paths. When packaging `.zip` bundles or writing notes, testers **must never include**:
- Windows account usernames or absolute paths containing real names (e.g., `C:\Users\Alice\...`);
- Computer hostnames, LAN/WAN IP addresses, or NIC MAC addresses;
- Motherboard, GPU, or SSD serial numbers / UUIDs;
- Local `SYRG1.` license tokens, game account IDs, or private chat screenshots.

Run this PowerShell self-check inside your submission folder before zipping and confirm it produces **zero matches**:

```powershell
# Scan candidate .md / .json / .csv files for accidental Windows user paths, tokens, or serial numbers (output must be empty)
Select-String -Path .\*.md, .\*.json, .\*.csv -Pattern 'C:\\Users\\|Bearer\s+|licenseToken|SerialNumber' -CaseSensitive:$false
```

### 6.2 Standardized Zero-PII Beta Submission Template (Copy &amp; Fill)

Package the session's **raw `*.csv` + `*.meta.json` + `report.json` + `report.md` (and `.proof.json` if exported)** into a single `.zip` archive alongside this summary card:

```markdown
### Syrgrid v1.7.0 Community Beta A-B-A Benchmark Submission (Zero-PII)

- **Target Beta Slot**: `BETA-CPU-XX` (e.g., `BETA-CPU-02`)
- **Edition & Version**: `Syrgrid Pro v1.7.0` / `Syrgrid Lite v1.7.0`
- **Test Track**: `Track-Clean (Pure Desktop)` / `Track-Multitask (Fixed Background: e.g., OBS 1080p60 Local Recording)`

#### 1. Hardware & OS Environment Snapshot
- **CPU Model & Config**: (e.g., `AMD Ryzen 9 9950X3D`, BIOS stock EXPO / or specify PBO CO)
- **Chipset & BIOS Version**: (e.g., `X870E / AGESA 1.2.0.3a`)
- **Memory Spec**: (e.g., `32GB (2x16GB) DDR5-6000 CL30` or `32GB Soldered LPDDR5X-8533`)
- **GPU & Driver Version**: (e.g., `NVIDIA GeForce RTX 4080 Super / Game Ready 576.xx`)
- **Windows Build & Kernel Flags**: (e.g., `Win11 24H2 Build 26100 | HAGS=ON | GameMode=ON | VBS/HVCI=OFF | Timer=0.5ms`)

#### 2. Game & Deterministic A-B-A Scenario
- **Game & Executable**: (e.g., `Counter-Strike 2 / cs2.exe`)
- **Resolution / Preset / Frame Gen**: (e.g., `1920x1080 Low | V-Sync=OFF | FPS Cap=OFF | FG=OFF`)
- **Deterministic Route / Replay Window**: (e.g., `Local 5v5 .dem replay 01:30–02:30 fixed 60s window, 1 warm-up pass followed by offx2 -> v8x3 -> offx2`)
- **A1 vs. A2 Baseline Avg FPS Drift**: `X.XX%` (must be `<= 5.0%`)

#### 3. Aggregated Results & Syrgrid Overhead (from report.md)
| Mode (`ModeTag`) | Rounds | Avg FPS (Median) | 1% Low P99 (FPS) | 1% Low Avg (FPS) | 0.1% Low P99.9 (FPS) | >25ms Stutters | Syrgrid Total CPU% / RAM MB |
|---|---|---|---|---|---|---|---|
| `off` (A1+A2 Baseline) | 4 | — | — | — | — | — | — |
| `<Tier e.g. v8/gentle>` | 3 | — (`+X.X%`) | — (`+X.X%`) | — (`+X.X%`) | — (`+X.X%`) | — | — |

#### 4. Raw PresentMon CSV SHA-256 Manifest
- `<file_off_1.csv>` : `<64-char lowercase sha256>`
- `<file_mode_1.csv>`: `<64-char lowercase sha256>`
- `<file_mode_2.csv>`: `<64-char lowercase sha256>`
- `<file_mode_3.csv>`: `<64-char lowercase sha256>`
- `<file_off_2.csv>` : `<64-char lowercase sha256>`

#### 5. Anticheat Compatibility & Stability Observations
- **Any anticheat prompts, GPU TDR resets, or rollback issues observed**: `None / or describe exact reproduction steps`
```
