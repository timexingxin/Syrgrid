<p><kbd><a href="./README.md">← 返回主页</a></kbd> &nbsp; <strong>简体中文</strong> · <a href="./SECURITY-AND-TRUST.en.md">English</a></p>

# Syrgrid (v1.9.8) 安全架构、权限边界与可核验信任说明

本文档面向安全审计人员、高级硬件玩家及普通用户，**如实披露** Syrgrid（CoreForge Studio `v1.9.8`）的进程隔离、内核驱动清单、管理员权限边界、网络行为、本地保护机制以及当前的代码签名与开源验证层状态。

---

## 1. 双版本安全边界对比：Syrgrid Lite（零内核驱动）vs Syrgrid Pro（签名 PawnIO）

为满足大众游戏玩家对「零内核驱动、零开箱提权、纯用户态调度」的需求，同时保留硬件极客对底层超频与微调的控制力，Syrgrid 提供**物理级隔离**的两个独立发行版（全系桌面客户端原生内置简体中文 / English 实时切换）：

| 安全维度 | Syrgrid Lite（零内核驱动大众版） | Syrgrid Pro（硬件极客完整版） |
|---|---|---|
| 主程序与清单权限 | `SyrgridLite.exe`，`asInvoker`（标准用户直接启动，零 UAC 开箱弹窗） | `CoreForge.Host.exe`，`requireAdministrator` |
| Ring-0 内核驱动 | **零内核驱动**：不附带、不安装、不加载 `PawnIO`、`WinRing0` 或任何第三方驱动 | 仅使用开源官方签名的 **PawnIO**（绝不含 WinRing0） |
| 特权硬件子进程 | **无**（物理不构建、不打包 `worker\CoreForge.HardwareWorker.exe`） | 独立可随时启停的 `worker\CoreForge.HardwareWorker.exe` |
| 硬件底层写入接口 | **无**（无 SMU / MSR / SMN / BIOS / 显卡超频 / 电压 / 频率 / 内存时序写入能力；`gpu.oc.*` 全系 RPC 与含硬件超频子域的快照回滚均在服务端硬拦截） | AMD RSMU / `AMD_ACPI` 写入接口 + Intel 签名模块放行的 MSR（见第 4 节）+ 系统签名 NVIDIA `nvapi64.dll` / `nvml.dll` 原生显卡超频与温控（零 `RTCore64.sys`） |
| 游戏调度与系统优化 | 仅调用公开 Win32 用户态调度 API（不注入 DLL、不 Hook、不读游戏内存）；110 项透明安全调优白名单（`open-specs/lite-safe-tweaks-manifest.json`） | 完整五档核心调度、系统内核调优与硬件底层超频 |
| 数据目录 / 自启 / 更新隔离 | `%LOCALAPPDATA%\SyrgridLite`；`\SyrgridLite\Autostart`（`LeastPrivilege`）；仅接收 `SyrgridLite-*` 更新包并硬拦截 Pro 包 | `%LOCALAPPDATA%\CoreForgeStudio`；`\CoreForgeStudio\Autostart`（`HighestAvailable`）；仅接收 Pro 更新包并排除 Lite 包 |

> 两个版本可共存于同一台 Windows 电脑，配置目录、单实例互斥量、计划任务与在线更新通道均完全隔离，不会互相覆盖或误升。

---

## 2. Syrgrid Pro 为何需要管理员权限，以及我们如何收窄攻击面

Syrgrid 涉及底层硬件传感器、CPU/DDR5 超频参数与 Windows 调度策略，这些操作在 Windows 上必须通过管理员权限执行，但我们采用**双进程隔离**来降低特权暴露面：

| 进程 | 权限与职责 | 安全隔离措施 |
|---|---|---|
| `CoreForge.Host.exe` | 桌面主窗口（WPF + WebView2）、游戏核心调度（Win32 CPU Sets / 优先级）、时钟精度守护、原生 NVIDIA 显卡超频/温控与 3D 配置（直接调用系统签名 `nvapi64.dll` + `nvml.dll`，无第三方显卡内核驱动）、配置快照与 `StartupGpuGuard` 守护 | 启动时剥离 `WEBVIEW2_*` 注入环境变量（阻断 `--remote-debugging-port`）；禁闭 DevTools、右键菜单、浏览器快捷键、外部拖放与 Host Objects；严格校验 WebView2 消息来源 `https://app.coreforge`；支持加密内存 WebUI 加载（发行目录不平铺明文 `wwwroot/`）。 |
| `worker\CoreForge.HardwareWorker.exe` | 独立硬件子进程（可在界面顶栏随时启停以彻底释放驱动句柄）：负责 PawnIO 传感器/SMU/MSR/SMN 读写与 `root\wmi:AMD_ACPI` 固件交互 | 绑定至宿主 Win32 Job Object（宿主退出即自动销毁）；命名管道采用 128-bit CSPRNG 随机名；提权态 DACL **仅授权 `BUILTIN\Administrators` 与 `NT AUTHORITY\SYSTEM`**（彻底剥离普通用户 SID，阻断 UAC 同用户 Medium-IL 进程越权访问）；双端强校验客户端/服务端 PID 与宿主镜像路径，并通过子进程私有环境块完成 256-bit 一次性会话令牌常量时间握手；硬化发行版内嵌校验 Worker 二进制 SHA-256，防止磁盘文件替换。 |

---

## 3. 内核驱动清单与“零 WinRing0”声明

- **Syrgrid Lite 零 Ring-0 保证**：`SyrgridLite.exe` 在构建期即排除 `PawnIO_setup.exe` 内嵌资源、不打包 `CoreForge.HardwareWorker.exe` 与任何 `.bin` 硬件模块，并通过构建脚本强制断言输出目录与便携 ZIP 中不存在任何驱动或硬件子进程文件。
- **Syrgrid Pro 明确不含 WinRing0 与 RTCore64**：Syrgrid Pro **不附带、不安装、不加载**已存在已知高危漏洞（CVE-2020-14979 等）且易触发反作弊拦截的 `WinRing0x64.sys` / `WinRing0.sys`，也**不使用**传统第三方显卡超频内核驱动 `RTCore64.sys`。Pro 的原生显卡超频与风扇温控工作台直接通过微软/NVIDIA 系统已签名的用户态/显示驱动接口 `nvapi64.dll` 与 `nvml.dll` 完成硬件控制。
- **唯一使用的内核驱动 — PawnIO**：
  - Syrgrid 依赖第三方开源且具备有效数字签名的 **PawnIO** 驱动（作者：`namazso`，上游项目为公开源码的受限模块执行驱动）。
  - PawnIO 不提供任意内核内存读写，仅允许执行经驱动签名验证的白名单字节码模块。
  - Syrgrid 使用的 PawnIO 模块与内嵌引导程序全部固定 SHA-256 并在加载/执行前执行 `wintrust.dll!WinVerifyTrust` 校验：

| 组件 | 用途 | 预期签名主体 | 固定 SHA-256 |
|---|---|---|---|
| `PawnIO_setup.exe`（内嵌） | 按需静默部署官方 PawnIO 驱动 | `CN=namazso.eu, O=namazso` | `1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032` |
| `MicrosoftEdgeWebview2Setup.exe`（内嵌） | 精简版系统缺失 WebView2 时部署微软官方运行库 | `CN=Microsoft Corporation` | `32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4` |
| `IntelMSR.bin`（内嵌，PawnIO.Modules 0.2.12） | Intel 白名单 MSR 读写（PL1/PL2/Tau/OC Mailbox 等） | PawnIO 模块签名校验 | `30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12` |
| `RyzenSMU.bin` / `AMDFamily17.bin` | AMD SMU 实时调优；UMC SMN 内存时序、封装温度与 CPU 遥测寄存器（频率、占用率、请求电压、核心能量、CPPC）的只读读取 | 内嵌于 LibreHardwareMonitorLib 0.9.6 | 随签名程序集内嵌，不信任磁盘未校验覆写 |
| `y-cruncher.v0.8.7.9547b.zip`（不内嵌，用户点击安装时从官方 GitHub 发布页下载；直连失败或用户打开镜像开关时，改用 `gh-proxy.com`、`ghfast.top`、`mirror.ghproxy.com` 加速镜像，同样核对哈希） | CPU 与内存压测；由 Syrgrid 以管理员权限启动 | 上游未签名 | `3be696c1cc44907f2ea73aac35de4a5d45048255308f34ed4410a743163a4f87`（整个压缩包，不符则不解压；用户自行放入的副本不核对） |

---

## 4. 精确硬件、注册表与系统写入范围

1. **AMD 硬件接口**：
   - `RyzenSMU.bin`：仅向经 `CodeName` 核验的校准家族发送已验证的 RSMU / MP1 命令（覆盖桌面/HX 系列分核 CO、Curve Shaper、BoostLimit、Scalar、PPT/TDC/EDC，以及 Strix Point / Hawk Point / Phoenix / Rembrandt / Cezanne 等移动 APU 功耗与温控上限），所有写入受 `Global\Access_PCI` 互斥锁保护。AM4 上 Ryzen 5000 可以实时调 CO 与功耗墙，加速频偏只能写入 BIOS；`4000G` 只支持全核统一 CO；Ryzen 1000–3000 没有收录命令，不发送任何 SMU 写入。AM4 未经真机验证。任何 AMD 平台都不提供全核定压和定频，这类请求会被拒绝。
   - `AMDFamily17.bin`：只调用读取接口，不写任何 AMD MSR 或 SMN 寄存器。体质快检与 AI 超频的单核采样会在被测核心上短时读取 `0x10`、`0xE7`/`0xE8`（及只读别名 `0xC00000E7`/`0xC00000E8`）、`0xC0010293`、`0xC0010299`、`0xC001029A`；启动时读取 `0xC00102B0`。
   - `root\wmi:AMD_ACPI`：写入主板 APCB 参数。内存参数在一个事务里提交（`Command Buffer Start -> RunCommand -> Command Buffer End`），出错时取消。CPU 参数整批提交失败时会改为逐项提交，分核 CO 与 Curve Shaper 逐条写入，所以可能只有一部分生效；中途出错时，软件会尝试按写前值还原，并在界面说明还有哪些没有还原。主板没有确认提交时，请重启后到 BIOS 核对。内存参数只写 DDR5；DDR4 平台只生成 BIOS 对照单，不写内存参数。
2. **Intel 硬件接口**：
   - `IntelMSR.bin`：Syrgrid 的代码只会请求 16 个 MSR。其中 10 个能在这份签名模块里找到对应条目：写入 `0x150`（电压偏移与 IccMax）、`0x1A2`（温度墙偏移）、`0x1AD`、`0x650`、`0x620`（P 核、E 核、Ring 倍频）和 `0x610`（功耗墙），只读 `0xCE`（倍频上限是否可写）、`0x19C`、`0x1B1`（限频状态）、`0x606`（功耗单位）。
   - 另外 6 个只读请求在模块里没有对应条目，预计会被模块拒绝：`0x194`（超频锁）、`0x10A` 与 `0x195`（欠压保护）、`0x1A0`（睿频开关）、`0x1AE` 与 `0x651`（倍频分组）。这一条是检索模块文件得出的，还没有在 Intel 真机上确认。读不到的项目在界面上显示为未知，不当作已关闭；能否写入以写入后的回读为准。
   - 处理器微码版本从 Windows 注册表只读读取（`HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0` 的 `Update Revision`），用来提示第 13、14 代桌面 K 系列更新 BIOS。
   - `0x150` 是 Intel 公开承认存在的调压接口，但命令格式没有公开的官方文档。写入 `0x610` 时不会置位 Bit 63（功耗墙锁），写入 `0x1A2` 时不会置位 Bit 31（温度墙锁）；主板已经锁定时不写入。
   - 自动降压只写负向电压偏移。自动加频默认关闭，由用户手动开启，过程中不提高电压，只限第 9 到 14 代 K / KF / KS；第 13、14 代还要求微码为 `12B` 或更新，读不到微码版本时不提供。Core Ultra 200S 不提供。**以上 Intel 写入功能都没有经过真机验证。**
   - 可选调用系统已安装的官方 Intel XTU CLI。
3. **NVIDIA 原生显卡超频与温控接口（仅 Syrgrid Pro）**：
   - 直接加载操作系统已安装且经 NVIDIA 签名的 `nvapi64.dll` 与 `nvml.dll` 双通道，**零第三方 `RTCore64.sys` 或 `WinRing0` 内核驱动**；支持 RTX 20/30/40 与 RTX 50 Blackwell 核心/显存频偏、功耗与温度墙、V-F 定点降压锁频及三模风扇控制。
   - 所有写入前均强制生成 `"gpu-oc"` 时间戳预写快照；开启开机自动应用时由 `StartupGpuGuard` 施加 **45 秒观察窗 TDR（掉驱动/崩溃）熔断**（45 秒内若异常重启则下次启动自动跳过写入）；风扇自定义曲线强制执行 `>=85°C` 安全升温护栏，并在程序退出或重置时自动将风扇控制权交还显卡 VBIOS。
   - Syrgrid Lite 在编译期与服务端白名单双重隔离，不会加载或触发 `gpu.oc.*` 任何接口与 `StartupGpuGuard`。
4. **Windows 注册表与系统配置**：
   - **游戏核心调度**：**不注入 DLL、不 Hook DirectX/Vulkan、不读写游戏进程内存**；仅调用公开 Win32/NT 调度接口（`SetProcessDefaultCpuSets`、`SetThreadIdealProcessorEx`、`SetPriorityClass` 等）及可选的 `HKLM\...\Image File Execution Options\<Game>\PerfOptions`（停用或卸载时自动按备份精准还原）。**反作弊说明**：工具未经任何反作弊厂商（ACE / Vanguard / EAC / BattlEye 等）官方认证或背书，具体政策以游戏厂商现行条款为准，使用风险由用户自行承担。
   - **系统内核调优**：所有写入均强制先生成 DryRun 差异预览并在 `%LOCALAPPDATA%\CoreForgeStudio\snapshots\` 保存时间戳 JSON 预写快照，支持一键回滚。
   - **计划任务**：仅在用户开启“开机自启”或执行跨重启自动超频时，在 `\CoreForgeStudio\` 目录下注册任务；卸载时完整清理。
5. **BYO-ISO 系统重装辅助与驱动连续性工作台（仅 Syrgrid Pro）**：
   - **合规与来源原则（零改版镜像 / 零 KMS 激活）**：Syrgrid **不托管、不内置、不分发也不担保任何第三方修改版或精简版 Windows 镜像**；默认仅保留微软官方原版槽位指引与用户自备本地 `.iso/.wim/.esd` 导入。前端系统授权面板仅提供只读 Windows SLC 授权状态查询与官方设置入口，所有公共/自定义 KMS 激活及 `/skms` 路径均已彻底移除（Pro 后端仅保留受永久授权护栏保护的本地诊断与可选正版密钥接口）。
   - **两阶段物理隔离与高危确认门禁**：枚举物理磁盘与分区后自动拦截外置 USB 移动磁盘、`< 32 GB` 小分区与锁定 BitLocker 卷，强制将本地导入镜像、驱动备份与暂存载荷隔离至非目标 NTFS 缓存分区（`<缓存盘>:\SyrgridOSWorkspace`），严禁与即将格式化的目标安装盘同盘。
   - **无损预置与一键回滚**：第一阶段预置前自动备份原始 `EasyRC.INI` 为 `EasyRC.INI.syrgrid.bak`，支持一键撤销回滚并精确清理所有由 Syrgrid 注入的 `bin\AddDrive\DrvX64` INF 目录与 `$OEM$` 无人值守文件；第二阶段启动强制要求勾选数据格式化确认并手动输入目标盘口令（如 `FORMAT C:`）。
   - **驱动导出与 HTTPS 校验**：仅调用系统自带 `pnputil.exe`、`netsh.exe` 与 `dism.exe`（`ArgumentList` 参数化调用，无命令拼接）；自定义镜像下载器强制要求 `https://`（拒绝明文 `http://`）并执行反 SSRF 校验，支持配置 `SHA-256` 后的流式校验，哈希不匹配时自动删除隔离分片。

---

## 5. 网络行为与零遥测声明

Syrgrid **不包含任何遥测统计、埋点上报、崩溃日志自动上传或账号跟踪代码**。应用仅在以下四种明确场景发起受限 HTTPS 请求：

1. **检查更新**：访问 `https://api.github.com/repos/timexingxin/Syrgrid/releases/latest`（可在“设置 -> 软件更新”关闭启动自动检查）。
2. **应用内更新与用户自定义 HTTPS 镜像下载**：
   - **应用内更新**仅允许官方 GitHub Releases 域名，关闭无校验自动重定向，逐跳验证目标为白名单 HTTPS 域名，并强制校验 64 位 `SHA-256`（配套 `SYRGM1` 离线签名清单验签与签后连续性守卫）；提权状态下将更新脚本暂存于仅管理员可写的 `%PROGRAMDATA%\CoreForgeStudio\Updates\` 目录。
   - **用户自定义 BYO-ISO 镜像直链**（仅在用户主动填写并点击下载时发起）：强制要求 `https://`（禁止明文 `http://`），关闭自动重定向并逐跳执行 DNS 私网/回环/云元数据反 SSRF 拦截；若用户配置了官方 64 位 `SHA-256` 则在下载完成后强制流式比对并在不匹配时自动删除分片。
3. **WebView2 缺失兜底**：若内嵌引导组件不可用，仅从微软官方 `https://go.microsoft.com/fwlink/p/?LinkId=2124703` 拉取并在执行前通过 `WinVerifyTrust` 校验其由 `Microsoft Corporation` 签署。
4. **安装第三方工具**：仅在用户点击安装时，从该工具的官方网站或 GitHub 发布页下载，HWiNFO64 与 MSI Afterburner 取自公开镜像 `www.sac.sk` 与 `ftp.nluug.nl`；固定了哈希的工具在直连失败或用户打开镜像开关时可改用上文的加速镜像，并核对哈希。

完全离线环境下，Syrgrid 的所有本地监测、调度、调优与超频功能均可正常运行。

---

## 6. 代码签名状态与诚实声明（回应社区信任关切）

我们充分理解：**“闭源 + 管理员权限 + 驱动交互”天然带来信任门槛，而单独的 SHA-256 仅能证明文件与发布者上传的一致，不能替代代码签名与独立审计。**

- **当前签名状态（如实披露）**：在未配置商业 EV/OV 代码签名证书（或 Azure Trusted Signing）的社区构建中，`SyrgridLite.exe`、`CoreForge.Host.exe`、`CoreForge.HardwareWorker.exe` 与 `Syrgrid-Setup-win-x64.exe` 为**未签署 Authenticode 证书的二进制**，Windows SmartScreen 可能会弹出“未知发布者”警告。我们绝不在界面或文档中虚报“已签名”。
- **已就绪的签名与溯源流水线**：`build-lite.ps1`、`build-portable.ps1` 与 `build-installer.ps1` 已原生集成 `signtool.exe` SHA-256 + RFC 3161 时间戳签名流程，以及 `SHA256SUMS.txt` + `build-provenance.json`（含版本标识、零驱动标记、Git Commit、SDK 版本、硬化开关与全文件哈希）自动生成；一旦启用正式代码签名，应用内更新器将自动启用**签名连续性守卫**（已签名宿主严禁向未签名或异源签名的更新包降级）。
- **已实现的知识产权保护边界（诚实说明）**：发行构建默认剥离 PDB 调试符号、XML 文档与本机源码路径映射，启用 ReadyToRun 预编译，并将混淆构建后的前端静态资源加密打包进内存载荷（无磁盘 `wwwroot/`）。同时我们诚实说明：在离线桌面环境下，内存加密与 ReadyToRun 可有效阻止常规窃取、脚本批量拷贝与 DevTools 导出，但不能绝对阻止高权限内核调试器对进程内存的逆向分析。

---

## 7. 用户独立核验指南（MIT 开源零加载内容级 PE 审计脚本）

下载发布包后，您可在**不运行主程序、不写盘、不向 CLR 加载待检程序集**的前提下，直接运行仓库 MIT 开源的纯内存静态 PE 审计脚本：

```powershell
# 1. 运行纯内存内容级 PE / Bundle / 托管资源 / 导入表静态核验脚本（拒绝路径穿越，缺件 Fail-Closed，无法靠改名绕过）
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .

# 2. 查阅公开透明的 Lite 系统调优声明式清单（open-specs/lite-safe-tweaks-manifest.json）与第三方开源许可（THIRD-PARTY-NOTICES.md）

# 3. 检查可执行文件 Authenticode 签名状态（配置签名证书后应为 Status = Valid）
Get-AuthenticodeSignature .\SyrgridLite.exe, .\CoreForge.Host.exe, .\worker\CoreForge.HardwareWorker.exe -ErrorAction SilentlyContinue

# 4. 核查本机 PawnIO 官方签名驱动（仅 Syrgrid Pro 按需使用）
Get-AuthenticodeSignature "C:\Program Files\PawnIO\PawnIOLib.dll" -ErrorAction SilentlyContinue
```

您也可以在运行前将安装包哈希提交至 VirusTotal 进行多引擎公开交叉查验，并在防火墙中禁止 `SyrgridLite.exe` / `CoreForge.Host.exe` 联网以离线验证其全部本地功能。许可证与硬件免责条款请参阅同目录 `LICENSE`。
