# Third-Party Software Notices & Licenses

Syrgrid (CoreForge Studio) includes or interacts with third-party open-source and platform components. Each component remains the property of its respective copyright holders and is governed by its own license terms below.

---

## 1. Components Bundled in Syrgrid Pro & Syrgrid Lite

### .NET Runtime & Microsoft.Extensions / System.* Libraries
- **Packages**: `System.Management`, `System.Diagnostics.EventLog`, `System.ServiceProcess.ServiceController`, .NET 8 Runtime
- **Copyright**: Copyright (c) .NET Foundation and Contributors / Microsoft Corporation
- **License**: MIT License (<https://github.com/dotnet/runtime/blob/main/LICENSE.TXT>)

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

### LibreHardwareMonitorLib (`0.9.6`)
- **Copyright**: Copyright (c) LibreHardwareMonitor Contributors
- **License**: **Mozilla Public License 2.0 (MPL-2.0)** (<https://www.mozilla.org/en-US/MPL/2.0/>)
- **Source Code Availability (MPL-2.0 §3.2)**: Syrgrid Pro consumes the unmodified NuGet package `LibreHardwareMonitorLib 0.9.6` inside `CoreForge.HardwareWorker.exe`. Complete upstream source code for LibreHardwareMonitorLib is publicly available at <https://github.com/LibreHardwareMonitor/LibreHardwareMonitor>.
- **Syrgrid Lite Exclusion**: `LibreHardwareMonitorLib` and `CoreForge.HardwareWorker.exe` are NOT compiled into or bundled with Syrgrid Lite.

### PawnIO & PawnIO.Modules (`IntelMSR.bin`, `PawnIO_setup.exe`)
- **Author / Copyright**: Copyright (c) namazso (<https://pawnio.eu/>)
- **Upstream Repositories**:
  - Driver & Installer: <https://github.com/namazso/PawnIO>
  - Official Signed Modules: <https://github.com/namazso/PawnIO.Modules>
- **Usage**: Syrgrid Pro embeds the official unmodified signed `PawnIO_setup.exe` bootstrapper and signed `IntelMSR.bin` module (verified via pinned SHA-256 and `WinVerifyTrust` prior to execution). Syrgrid Lite does NOT include, install, or load PawnIO.

### Intel PresentMon (Optional External Benchmark Collector — User-Installed or `engines/`)
- **Copyright**: Copyright (c) Intel Corporation
- **License**: **MIT License** (<https://github.com/GameTechDev/PresentMon/blob/main/LICENSE.txt>)
- **Usage**: Invoked externally by Syrgrid Pro's A-B-A Frametime Benchmark Lab when present; unmodified upstream binary.

---

## 3. System-Installed Vendor Libraries (Dynamically Loaded, Not Redistributed)
- **NVIDIA NVAPI (`nvapi64.dll`) & NVML (`nvml.dll`)**: System-installed signed NVIDIA display driver components owned by NVIDIA Corporation; dynamically loaded from Windows System32 when present and never redistributed by Syrgrid.
