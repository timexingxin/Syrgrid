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

### PawnIO (`PawnIO_setup.exe`) & PawnIO.Modules (`IntelMSR.bin` v0.2.12)
- **Author / Copyright**: Copyright (c) namazso (<https://pawnio.eu/>)
- **Licenses**:
  - **PawnIO Driver & Installer (`PawnIO_setup.exe`)**: **GNU General Public License v2.0 (GPL-2.0)** (<https://www.gnu.org/licenses/old-licenses/gpl-2.0.html>)
  - **PawnIO.Modules (`IntelMSR.bin`, v0.2.12)**: **GNU Lesser General Public License v2.1 (LGPL-2.1)** (<https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html>)
- **Upstream Source Code Repositories**:
  - Driver & Installer (GPL-2.0): <https://github.com/namazso/PawnIO>
  - Official Signed Modules (LGPL-2.1): <https://github.com/namazso/PawnIO.Modules>
- **Usage & Distribution Boundary**: Syrgrid Pro embeds and distributes the official unmodified signed `PawnIO_setup.exe` standalone installer (executed as a separate, independent program aggregate; not statically linked into Syrgrid) and the unmodified signed `IntelMSR.bin` module (`0.2.12`), both verified via pinned SHA-256 and `WinVerifyTrust` prior to use. Corresponding upstream source code is publicly hosted at the repositories above; written source correspondence inquiries may also be directed via the Syrgrid GitHub repository. Syrgrid Lite does NOT include, install, or load PawnIO.

### PawnIO.Modules embedded in LibreHardwareMonitorLib (`AMDFamily17.bin`, `RyzenSMU.bin`)
- **Author / Copyright**: Copyright (c) namazso (<https://pawnio.eu/>)
- **License**: **GNU Lesser General Public License v2.1 (LGPL-2.1)** (<https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html>)
- **Upstream Source Code Repository**: <https://github.com/namazso/PawnIO.Modules>
- **Usage & Distribution Boundary**: Loaded by `CoreForge.HardwareWorker.exe` from the resources embedded in the unmodified `LibreHardwareMonitorLib` `0.9.6` assembly; not modified and not shipped as separate files. `AMDFamily17.bin` is used only to read AMD MSR and SMN registers (CPU telemetry, DDR5 timings); `RyzenSMU.bin` is used for AMD SMU tuning. Syrgrid Lite does NOT include or load either module.

### Intel PresentMon (Optional External Benchmark Collector — User-Installed or `engines/`)
- **Copyright**: Copyright (c) Intel Corporation
- **License**: **MIT License** (<https://github.com/GameTechDev/PresentMon/blob/main/LICENSE.txt>)
- **Usage**: Invoked externally by Syrgrid Pro's A-B-A Frametime Benchmark Lab when present; unmodified upstream binary.

---

## 3. System-Installed Vendor Libraries (Dynamically Loaded, Not Redistributed)
- **NVIDIA NVAPI (`nvapi64.dll`) & NVML (`nvml.dll`)**: System-installed signed NVIDIA display driver components owned by NVIDIA Corporation; dynamically loaded from Windows System32 when present and never redistributed by Syrgrid.
