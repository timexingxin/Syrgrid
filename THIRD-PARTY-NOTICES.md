# Third-Party Software Notices & Licenses

Syrgrid (CoreForge Studio) includes or interacts with third-party open-source and platform components. Each component remains the property of its respective copyright holders and is governed by its own license terms below.

---

## 1. Components Bundled in Syrgrid Pro & Syrgrid Lite

### .NET Runtime & Microsoft.Extensions / System.* Libraries
- **Packages**: `System.Management` (`10.0.2`), `System.Diagnostics.EventLog` (`10.0.2`), `System.ServiceProcess.ServiceController` (`10.0.2`), `System.CodeDom` (`10.0.2`), `System.IO.Ports` (`10.0.3`), `System.Threading.AccessControl` (`10.0.3`), .NET 8 Runtime
- **Copyright**: Copyright (c) .NET Foundation and Contributors / Microsoft Corporation
- **License**: **MIT License** (<https://github.com/dotnet/runtime/blob/main/LICENSE.TXT>)

### Microsoft Edge WebView2 SDK & Bootstrapper
- **Packages**: `Microsoft.Web.WebView2` (`1.0.4370.26`), `MicrosoftEdgeWebview2Setup.exe`
- **Copyright**: Copyright (c) Microsoft Corporation. All rights reserved.
- **License**: Microsoft Edge WebView2 SDK License (<https://aka.ms/webview>)

### Frontend UI Dependencies (Compiled into Embedded WebUI)
- **React & ReactDOM** (`18.3.1`) — Copyright (c) Meta Platforms, Inc. and affiliates — **MIT License** (<https://github.com/facebook/react/blob/main/LICENSE>)
- **lucide-react** (`0.460.0`) — Copyright (c) Lucide Contributors — **ISC License** (<https://github.com/lucide-icons/lucide/blob/main/LICENSE>)
- **@fontsource/geist & @fontsource/geist-mono** (`5.3.0`) — Copyright (c) Vercel, Inc. — **SIL Open Font License 1.1 / MIT** (<https://github.com/vercel/geist-font>)
- **Tailwind CSS** (`3.4.17`) — Copyright (c) Tailwind Labs, Inc. — **MIT License** (<https://github.com/tailwindlabs/tailwindcss/blob/master/LICENSE>)

---

## 2. Additional Components Bundled ONLY in Syrgrid Pro (Absent from Syrgrid Lite)

### LibreHardwareMonitorLib (`0.9.6`) and MPL-2.0 Transitive Hardware Libraries
- **Packages & Upstream Source Code (MPL-2.0 §3.2)**:
  - `LibreHardwareMonitorLib` (`0.9.6`) — Copyright (c) LibreHardwareMonitor Contributors — **MPL-2.0** (<https://github.com/LibreHardwareMonitor/LibreHardwareMonitor>)
  - `BlackSharp.Core` (`1.0.7`) — Copyright (c) Blacktempel / BlackSharp Contributors — **MPL-2.0** (<https://github.com/Blacktempel/BlackSharp>)
  - `DiskInfoToolkit` (`1.1.2`) — Copyright (c) Blacktempel / DiskInfoToolkit Contributors — **MPL-2.0** (<https://github.com/Blacktempel/DiskInfoToolkit>)
  - `RAMSPDToolkit-NDD` (`1.4.2`) — Copyright (c) Blacktempel / RAMSPDToolkit Contributors — **MPL-2.0** (<https://github.com/Blacktempel/RAMSPDToolkit>)
- **License Text**: **Mozilla Public License 2.0 (MPL-2.0)** (<https://www.mozilla.org/en-US/MPL/2.0/>)
- **Usage & Source Availability**: Syrgrid Pro consumes these unmodified upstream NuGet packages inside the isolated `worker\CoreForge.HardwareWorker.exe` process. Complete corresponding source code for all four MPL-2.0 components is publicly available at the upstream repositories above.
- **Syrgrid Lite Exclusion**: None of these packages or `CoreForge.HardwareWorker.exe` are compiled into or bundled with Syrgrid Lite.

### HidSharp (`2.6.4`) — Transitive Hardware Worker Dependency
- **Copyright**: Copyright (c) 2010-2025 James F. Bellinger (<https://software.seekye.com/hidsharp>)
- **License**: **Apache License 2.0** (<https://www.apache.org/licenses/LICENSE-2.0>)
- **Usage**: Unmodified transitive dependency of `LibreHardwareMonitorLib` inside `CoreForge.HardwareWorker.exe` (absent from Syrgrid Lite).

### Mono.Posix.NETStandard (`1.0.0`) & Native Helpers (`MonoPosixHelper.dll` / `libMonoPosixHelper.dll`)
- **Copyright**: Copyright (c) .NET Foundation / Microsoft Corporation / Mono Contributors
- **License**: **MIT License** (<https://github.com/mono/mono/blob/main/LICENSE>)
- **Usage**: Unmodified transitive dependency pulled by `LibreHardwareMonitorLib` inside `worker\` (absent from Syrgrid Lite).

### PawnIO (`PawnIO_setup.exe` 2.2.0) & PawnIO.Modules (`IntelMSR.bin` 0.2.12)
- **Author / Copyright**: Copyright (C) 2026 namazso (<https://pawnio.eu/>)
- **Exact versions shipped in Syrgrid Pro**:
  - `PawnIO_setup.exe` = official PawnIO.Setup release `2.2.0` (SHA-256 `1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032`), which installs the PawnIO `2.2.0` driver.
  - `IntelMSR.bin` = official PawnIO.Modules release `0.2.12`, file from `release_0_2_12.zip` (SHA-256 `30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12`).
- **Licenses**:
  - **PawnIO driver (`PawnIO_setup.exe`)**: **GNU General Public License, version 2 or (at your option) any later version (GPL-2.0-or-later)**, with the author's special exception for independent modules that communicate with PawnIO solely through its device IO control interface (see the upstream README) — <https://www.gnu.org/licenses/old-licenses/gpl-2.0.html>
  - **PawnIO.Modules (`IntelMSR.bin`)**: **GNU Lesser General Public License v2.1 (LGPL-2.1)** — <https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html>
- **Corresponding Source (GPL-2.0 §3 / LGPL-2.1 §6)**: every GitHub Release that contains Syrgrid Pro also carries, as release assets next to the binaries:
  - `PawnIO-2.2.0-source.tar.gz` — upstream `namazso/PawnIO` tag `2.2.0` (commit `5cdf470831fdfff3f7f1d06363ca6b230f3bf35a`) including its `PawnPP` submodule (commit `e64e4c37b2d8ba0d8ee57205faf8183aee12c438`) and `COPYING`;
  - `PawnIO.Modules-0.2.12-source.tar.gz` — upstream `namazso/PawnIO.Modules` tag `0.2.12` (commit `40a95f0c812b09f78e05b2d5aa4614cbcef67b0a`) and `COPYING`;
  - `THIRD-PARTY-SOURCES.sha256` — SHA-256 of both archives.
  These archives are produced by `.github/workflows/third-party-sources.yml` from the pinned upstream commits. Upstream repositories: <https://github.com/namazso/PawnIO>, <https://github.com/namazso/PawnIO.Setup>, <https://github.com/namazso/PawnIO.Modules>.
- **Written offer**: for at least three years after the last Syrgrid Pro release that ships a given PawnIO version, the Syrgrid / CoreForge Studio Authors will provide the complete corresponding source code of that PawnIO driver and those PawnIO.Modules on request, for no more than the cost of physically performing the transfer. Requests can be made by opening an issue in the Syrgrid GitHub repository.
- **Usage & Distribution Boundary**:
  - **Installer**: the official unmodified signed `PawnIO_setup.exe` is embedded both in `CoreForge.Host.exe` (via `CoreForge.Engine.dll`) and in the installer `Syrgrid-Setup-win-x64.exe`, and is always run as a separate, independent program. It is not statically or dynamically linked into Syrgrid.
  - **Runtime**: `CoreForge.HardwareWorker.exe` (and `LibreHardwareMonitorLib` inside it) loads the `PawnIOLib.dll` installed on the user's machine by PawnIO (LGPL-2.1-or-later) dynamically via `NativeLibrary.TryLoad`. `PawnIOLib.dll` talks to the PawnIO kernel driver only through the driver's device IO control (IOCTL) interface. Syrgrid does not ship a standalone `PawnIOLib.dll`; it is installed only by the embedded official `PawnIO_setup.exe` (whose corresponding source archive `PawnIO-2.2.0-source.tar.gz` includes PawnIOLib).
  - **Modules**: Syrgrid loads only official, unmodified, signed LGPL-2.1 PawnIO modules: `IntelMSR.bin` (`0.2.12`) and the official modules embedded in `LibreHardwareMonitorLib`. It does not load any closed-source or custom Pawn modules.
  - **Verification**: `PawnIO_setup.exe` and `IntelMSR.bin` are checked against pinned SHA-256 and with `WinVerifyTrust` before use.
  - Syrgrid Lite does NOT include, install, or load PawnIO.

### Intel PresentMon (Optional External Benchmark Collector — User-Installed or `engines/`)
- **Copyright**: Copyright (c) Intel Corporation
- **License**: **MIT License** (<https://github.com/GameTechDev/PresentMon/blob/main/LICENSE.txt>)
- **Usage**: Invoked externally by Syrgrid Pro's A-B-A Frametime Benchmark Lab when present; unmodified upstream binary.

---

## 3. System-Installed Vendor Libraries (Dynamically Loaded, Not Redistributed)
- **NVIDIA NVAPI (`nvapi64.dll`) & NVML (`nvml.dll`)**: System-installed signed NVIDIA display driver components owned by NVIDIA Corporation; dynamically loaded from Windows System32 when present and never redistributed by Syrgrid.
