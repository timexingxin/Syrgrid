<p><kbd><a href="../README.md">← 返回主页</a></kbd> &nbsp; <strong>简体中文</strong> · <a href="./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.en.md">English</a></p>

# Syrgrid (v1.9.4) 公开可核验信任证据、代码签名运维手册与商业知识产权（IP）边界规范

Syrgrid 是面向桌面与移动端玩家的**闭源商业级硬件调优与游戏调度软件**（并规划构建未来的玩家预设与基准验证社区）。对于需要管理员权限或底层硬件交互的闭源系统工具，“要求用户盲目信任”与“被迫开源核心商业算法”均为不可接受的极端。

本文档确立 Syrgrid 的**“零核心源码泄露前提下的最大化可验证信任（Verifiable Trust Without IP Leakage）”**工程准则：明确划定哪些系统调用边界、哈希固定清单、测试证明与黑盒审计步骤**完全公开供独立核验**，哪些核心算法权重、固件编码表与防篡改密钥属于**严格保密的商业知识产权红线**，并给出直接对接现有构建流水线的生产级 **Authenticode 代码签名与独立安全审计执行手册**。

关联文档：
- 项目总览主页：[../README.md](../README.md)（English: [../README.en.md](../README.en.md)）
- 安全架构与权限边界披露：[../SECURITY-AND-TRUST.md](../SECURITY-AND-TRUST.md)
- 多平台硬件与反作弊兼容性矩阵：[./HARDWARE-COMPATIBILITY-MATRIX.md](./HARDWARE-COMPATIBILITY-MATRIX.md)
- 可复现游戏基准测试 SOP 与 Beta 众测协议：[./BENCHMARK-AND-BETA-PROTOCOL.md](./BENCHMARK-AND-BETA-PROTOCOL.md)

---

## 1. 公开可核验信任面 vs. 闭源商业 IP 红线总表

对外发布技术白皮书、更新日志、社区回答、公开校验工具或接受第三方安全审计时，所有团队成员与自动化流程必须严格遵守以下边界划分：

| 领域维度 | 公开披露与独立可核验内容（Public Verifiable Trust Surface） | 闭源商业知识产权红线（Strictly Closed-Source Commercial IP — 严禁外泄） |
|---|---|---|
| **1. 游戏核心调度（五档核心调度 2.0）** | 公开五档调度的行为契约（`G0 / S1 / D2 / X3 / P0`）、全部调用的 Windows 公开用户态 API 清单、反作弊零注入/零内存读写承诺、异构拓扑分配结果（可通过 Windows 任务管理器 / System Informer 实时观察验证）以及 PresentMon A-B-A 实测帧时间 CSV。 | 严禁公开 **CPPC + 实测硅片体质混合评分公式的内部权重系数**、热距惩罚函数系数、**EWMA 线程角色追踪状态机的平滑常数（Alpha）/ 挑战者尖峰迟滞阈值**、主副线程防互换内部状态转移矩阵及 C# 核心算法源码。 |
| **2. CPU / DDR5 底层硬件调优** | 公开唯一使用的开源签名驱动 **PawnIO** 及其 SHA-256 指纹、Intel 13 个公开架构级白名单 MSR 地址（`0x150`–`0x651`）与锁位禁写规则（禁写 `0x610[63]` / `0x1A2[30]`）、写前快照路径、45 秒开机崩溃熔断机制（`cpu-applying.sentinel`）与电压/温度安全上限。 | 严禁公开 **经校准的 AMD RSMU / MP1 私有命令映射表**、**`AMD_ACPI` APCB 固件对象 ID 编码字典与离散值转换表**（构建脚本强制剔除磁盘 `smu-co-table*.json`）、DDR5 自动阶梯小参合成算法权重及硅片体质打分模型。 |
| **3. 原生显卡超频与温控** | 公开纯用户态双通道架构（仅调用系统已安装且经 NVIDIA 签名的 `nvapi64.dll` 与 `nvml.dll`，零 `RTCore64.sys`）、`>= 85°C` 强制 `100%` 满转硬件保护、退出交还 VBIOS 机制、`100%` 锁上限卡向下限功原理及 45 秒 `StartupGpuGuard` TDR 熔断事件号（Event ID `4101 / 14 / 153`）。 | 严禁公开未文档化的底层接口查询序号表、跨代架构偏移自适应补偿内部实现细节与 V-F 曲线自动寻优内部启发式策略。 |
| **4. 客户端防篡改、前端载荷与商业授权** | 公开双进程权限隔离架构（`CoreForge.Host` vs `HardwareWorker`）、命名管道 `BUILTIN\Administrators` + `NT AUTHORITY\SYSTEM` DACL 边界、宿主绑定 Worker 二进制 SHA-256 机制、诚实披露 `EmbeddedWebUi.pak` 内存加载与离线逆向物理边界、离线非对称签名校验体制（`ES256` 公钥验签思想）。 | 严禁公开 **`EmbeddedWebUi.pak` 每构建动态密钥掩码与派生源码细节**、商业 IL 混淆器配置规则（`-ObfuscatorCommand` 策略文件）、授权与官方社区预设签发服务的**私钥（Private Keys）、吊销指纹算法及后端许可证签发代码**。 |
| **5. 构建产物、测试报告与基准证明** | 公开每个发行包的 `SHA256SUMS.txt`、`build-provenance.json`（含 Git Commit、SDK、硬化标记、全文件 SHA-256）、Lite 版零驱动构建断言逻辑、`1,500+` 自动化测试分类统计与 CI 通过率证明、PresentMon 报告 JSON Schema 及原始 CSV SHA-256 校验脚本。 | 严禁在发行包中夹带 `.pdb` 调试符号、`.xml` 注释文档、前端 `.map` SourceMap、本机开发路径映射或测试工程内部业务源码。 |

---

## 2. 公开可核验技术证据清单（供用户与审计机构直接查验）

无需访问 Syrgrid 源代码，任何第三方安全审计人员均可通过二进制导入表（PE Import Table）、构建溯源清单与系统监控工具对以下五项公开承诺逐条对账。

### 2.1 Win32 / NT 原生系统调用面完整清单（PE 导入可核验）
`CoreForge.Engine` 仅绑定以下 Windows 官方系统动态库与 NVIDIA 官方签名驱动库，**二进制导入表中零 `ReadProcessMemory`、零 `WriteProcessMemory`、零 `VirtualAllocEx`、零 `CreateRemoteThread`、零 `SetWindowsHookEx`、零图形渲染管线 Hook 接口**：

| 系统模块 | 实际绑定的公开 API 范围 | 用途与权限边界 |
|---|---|---|
| `kernel32.dll` | `GetLogicalProcessorInformationEx`, `GetSystemCpuSetInformation`, `SetProcessDefaultCpuSets`, `GetProcessDefaultCpuSets`, `SetThreadSelectedCpuSets`, `GetThreadSelectedCpuSets`, `SetThreadIdealProcessorEx`, `SetThreadAffinityMask`（游戏默认关闭硬绑）, `SetPriorityClass`, `SetThreadPriority`, `SetProcessPriorityBoost`, `SetThreadPriorityBoost`, `SetProcessInformation` / `SetThreadInformation`（EcoQoS 豁免与内存页优先级）, `QueryThreadCycleTime`, `CreateJobObjectW` / `AssignProcessToJobObject`（托管 Worker 随宿主销毁）, `GlobalMemoryStatusEx`, `GetSystemTimes` | 标准用户态核心拓扑探测、软 `CpuSets` 引导、进程/线程优先级管理及子进程生命周期收束。 |
| `ntdll.dll` | `NtQueryTimerResolution`, `NtSetTimerResolution`, `NtSetInformationProcess` / `NtQueryInformationProcess`（仅限 I/O 优先级）, `NtQuerySystemInformation`（`SystemProcessInformation = 5` 只读线程周期快照与 `SystemMemoryListInformation = 80` 待机内存只读统计）, `NtSetSystemInformation`（仅限 `MemoryPurgeLowPriorityStandbyList = 5` 与 `MemoryPurgeStandbyList = 4`，**严禁调用 `EmptyWorkingSet`**） | 系统时钟唤醒粒度保持、低开销线程活跃度只读轮询与两段式低优先级 OS Standby List 安全净空。 |
| `gdi32.dll` | `D3DKMTGetProcessSchedulingPriorityClass`, `D3DKMTSetProcessSchedulingPriorityClass` | 调整目标进程在 Windows WDDM GPU 调度器中的调度优先级（不注入渲染管线）。 |
| `user32.dll` / `shell32.dll` | `EnumDisplayDevicesW`, `EnumDisplaySettingsExW`, `ChangeDisplaySettingsExW`, `SystemParametersInfoW`（键鼠响应参数快照化配置）, `GetForegroundWindow`, `GetWindowThreadProcessId`, `SHQueryUserNotificationState` | 显示器最高刷新率诊断设置，以及检测全屏独占游戏状态以自动暂停前端遥测泵（降低后台开销）。 |
| `cfgmgr32.dll` / `setupapi.dll` / `pdh.dll` | `CM_Locate_DevNodeW`, `CM_Get_DevNode_Status`, `SetupDiGetClassDevsW`, `SetupDiEnumDeviceInfo`, `SetupDiGetDevicePropertyW`, `PdhOpenQueryW`, `PdhAddEnglishCounterW`, `PdhCollectQueryData` | 只读枚举显卡/网卡 PCIe 链路代数与宽度、设备状态码与 GPU 引擎利用率计数器。 |
| `wintrust.dll` / `advapi32.dll` | `WinVerifyTrust`（`WINTRUST_ACTION_GENERIC_VERIFY_V2`）, `OpenProcessToken`, `LookupPrivilegeValueW`, `AdjustTokenPrivileges` | 校验内嵌引导器与更新包的微软/官方 Authenticode 数字签名；按需申请 `SeProfileSingleProcessPrivilege` 以执行官方 Standby List 净空。 |
| `nvapi64.dll` / `nvml.dll`（仅 Pro） | 动态解析操作系统已安装的 NVIDIA 签名驱动库（频率偏移、功耗/温控墙、V-F 锁频、风扇转速与 NVAPI DRS 3D 配置） | 纯用户态原生显卡超频与温控，彻底替代高危第三方 `RTCore64.sys` 内核驱动；Syrgrid Lite 不触发任何 `gpu.oc.*` 写链路。 |

### 2.2 Syrgrid Lite 零内核驱动 ZIP 清单证明
`build-lite.ps1` 在构建期（`-p:SyrgridEdition=Lite`）与打包后（`Assert-LiteZeroDriverAndNoLeak` + `New-LitePortableZip` 压缩包条目二次扫描）双重强制断言：若输出目录或 `SyrgridLite-Portable-win-x64.zip` 中出现以下任一违禁模式，构建立即抛错中止：
- 严禁目录：`worker/`、`wwwroot/`
- 严禁文件模式：`CoreForge.Host.exe`、`*HardwareWorker*`、`*PawnIO*`、`*WinRing0*`、`RTCore64*`、`*.sys`、`EasyRCV3*`、`os-catalog.json`、`IntelMSR.bin`、`RyzenSMU.bin`、`AMDFamily17.bin`、`smu-co-table*.json`、`*.pdb`、`*.xml`、`*.map`

同时，随包生成的 `build-provenance.json` 明确写入机读声明：`edition: "Lite"`, `zeroKernelDriver: true`, `hardwareWorkerBundled: false`, `pawnIoBundled: false`，且服务端 `LiteRpcAllowlist` 对所有超频、固件、压测与内核隔离 RPC 实施默认拒绝（Default-Deny）。

### 2.3 内嵌二进制固定 SHA-256 与构建溯源清单（`build-provenance.json`）
- **内嵌外部签名组件固定哈希**（定义于 `AuthenticodeVerifier` 并在释放执行前校验 SHA-256 + `WinVerifyTrust` 签名主体）：
  - `PawnIO_setup.exe`（仅 Pro，`CN=namazso.eu, O=namazso`）：`1f519a22e47187f70a1379a48ca604981c4fcf694f4e65b734aaa74a9fba3032`
  - `MicrosoftEdgeWebview2Setup.exe`（`CN=Microsoft Corporation`）：`32b9a5803be0d338b20f3faf9bd0932bead82320158c03d3807eddca081494b4`
  - `IntelMSR.bin`（仅 Pro，`PawnIO.Modules 0.2.12`）：`30a5a302283de1e080dfee99e686eca91d7e53e911095cb91a320fb961f1ce12`
- **构建溯源清单字段规范**：每次运行 `build-portable.ps1`、`build-installer.ps1` 或 `build-lite.ps1` 均自动生成 UTF-8 无 BOM 的 `SHA256SUMS.txt` 与 `build-provenance.json`，其中 Pro 版 `workerSha256PinnedInHost` 字段精确记录编译进 `CoreForge.Host.exe` 内部的 `worker\CoreForge.HardwareWorker.exe` SHA-256 值，审计人员可直接运行 `(Get-FileHash .\worker\CoreForge.HardwareWorker.exe -Algorithm SHA256).Hash.ToLower()` 与 `build-provenance.json` 交叉核对，验证磁盘子进程防替换绑定生效。

### 2.4 `1,500+` 自动化测试套件分类统计与 CI 摘要证明机制
在不公开业务源码的前提下，Syrgrid 通过两套测试工程（`CoreForge.Core.Tests` 与 `CoreForge.Engine.Tests`，共 **70+ 个专项测试类、800+ 个 `[Fact]`/`[Theory]` 测试入口、运行时展开 `1,500+` 条独立自动化断言用例**）覆盖全部安全护栏与硬件边界。每次正式发版可在 Release 附件中随 `build-provenance.json` 一并公开脱敏的 **CI 测试通过率摘要（Test Summary Attestation）**：

| 测试域类别 | 覆盖的核心验证内容 | 代表性测试套件标识（仅公开分类名） |
|---|---|---|
| **五档核心调度 2.0 全拓扑与调度并发** | 覆盖单/双 CCD X3D、Zen5+Zen5c、Intel 12–14 代 P+E、Core Ultra 三层异构、Arrow Lake 无超线程、Lunar Lake 4P+4LP-E 防饥饿、`BootReservedLps` 防回退净化及实时进程软 `CpuSets` 下发回滚 | `ApexV9AndGentle2TopologyMatrixTests`, `PhaseV157SchedAndBenchmarkTests`, `FlexConcurrencyAndOptimizationEngineTests` |
| **Lite/Pro 物理隔离与供应链安全加固** | 验证 `LiteRpcAllowlist` 默认拒绝门禁、跨版本更新包硬拦截、命名管道 DACL 权限收窄、`SYRGC1` 社区预设零信任沙箱、`SYRGM1` 签名发布清单、HTTPS 重定向跳数域名白名单与 SHA-256 强校验、自定义镜像 DNS 反 SSRF 拦截、重解析点（Symlink/Junction）防御 | `LiteEditionIsolationAndRpcTests`, `SecurityHardeningTests`, `SettingsAndUpdateTests`, `LicensingAndLiteAllowlistTests` |
| **原生 NVIDIA 超频护栏与 45 秒熔断** | 验证频偏/功耗/温控硬件边界、GDDR6X/GDDR7 `+1500 MHz` ECC 回退告警、`>= 85°C` 满转覆盖、`100%` 锁上限向下限功、`gpu-applying.sentinel` 与 `nvlddmkm` TDR 自动熔断恢复 | `GpuSafetyGuardTests`, `GpuOverclockAndStartupGuardTests` |
| **双平台 CPU / DDR5 调优安全与自愈** | 验证 AMD SMU / `AMD_ACPI` 原子事务编码、Intel 13 个白名单 MSR 锁位禁写、`cpu-applying.sentinel` 45 秒开机熔断、DDR4 / 焊死 LPDDR5X 硬阻断、笔记本 PMIC 锁压钳制与跨重启票据恢复 | `PhaseV16DualPlatformCpuOcTests`, `PhaseV14IntelOcWriteAndProtocolTests`, `DualPlatformMemoryOcTests`, `AutoOcRecoveryTests` |
| **待机内存两段式净空与 PreCache 协同** | 验证 `MemoryPurgeLowPriorityStandbyList` 优先回收、30 分钟 PreCache 防误清保护窗与 `_cleanGate -> _stateGate` 并发无死锁/无竞态协议 | `StandbyMemoryServiceTests`, `GamePreCacheServiceTests` |
| **PresentMon A-B-A 基准与系统重装隔离** | 验证 `P99 / P99.9` 与最慢 `1%` 双口径计算、A-B-A 基线漂移告警、模拟数据水印、CSV SHA-256 清单，以及重装工作台目标盘/缓存盘物理隔离与 `EasyRC.INI` 无损备份回滚 | `PresentMonBenchmarkTests`, `OsReinstallDomainTests`, `OsReinstallAndDriverContinuityTests`, `InstallerSafetyTests` |

### 2.5 第三方独立黑盒安全审计复现步骤（Sysinternals / VirusTotal）
安全研究人员与评测机构可在隔离测试机上直接运行仓库内置的独立只读核验脚本 [`../tools/Verify-SyrgridTrust.ps1`](../tools/Verify-SyrgridTrust.ps1)（兼容 Windows PowerShell 5.1 与 PowerShell 7+，零系统修改），并配合下列标准化黑盒步骤独立验证 Syrgrid 的全部静态产物与运行时行为：

```powershell
# 一键执行发行包 SHA256SUMS 对账、Authenticode 状态核查、Lite 压缩包零驱动条目扫描及本机高危漏洞驱动缺席审计（支持附加 -JsonOutput 输出机读 JSON）
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .\artifacts
```

1. **静态哈希、导入表与多引擎查验**：
   - 使用 `Get-FileHash -Algorithm SHA256` 校验安装包/绿色包与 `SHA256SUMS.txt` 完全一致，并上传哈希或二进制至 **VirusTotal** 交叉核验。
   - 使用 `dumpbin /imports` 或 **PE-bear / CFF Explorer** 检查可执行文件导入表与解压目录，确认 `SyrgridLite.exe` 零 `.sys` 驱动与零 `HardwareWorker`，确认 `Syrgrid Pro` 零 `WinRing0` 与零 `RTCore64.sys`。
2. **Sysinternals Process Monitor（`ProcMon.exe`）文件与注册表写入审计**：
   - 配置过滤器：`Process Name` 为 `SyrgridLite.exe`、`CoreForge.Host.exe` 或 `CoreForge.HardwareWorker.exe`，且 `Operation` 包含 `WriteFile`、`RegSetValue`、`RegCreateKey`、`Load Image`。
   - **预期可验证结论**：
     - 启动游戏并激活 Syrgrid 核心调度期间，目标游戏进程空间内**零 Syrgrid DLL 加载事件（`Load Image`）**；
     - 所有配置文件与写前快照仅落盘于 `%LOCALAPPDATA%\SyrgridLite\` 或 `%LOCALAPPDATA%\CoreForgeStudio\`；
     - 系统调优执行 `DryRun` 时**零 `RegSetValue` 事件**；执行 `Apply` 前必先在 `snapshots\` 生成时间戳 `.json` 快照，执行 `Rollback` 后对应注册表键值精确恢复原值。
3. **Sysinternals Process Explorer / `accesschk.exe` 进程句柄与管道 ACL 审计（Pro）**：
   - 检查 `CoreForge.HardwareWorker.exe` 的命名管道安全描述符：`accesschk64.exe -w \Device\NamedPipe\CoreForge*`（或通过 Process Explorer 查看 Security 标签），验证仅 `BUILTIN\Administrators` 与 `NT AUTHORITY\SYSTEM` 拥有读写权限，普通 Medium-IL 进程无法打开该管道。
   - 在 Syrgrid Pro 顶栏关闭硬件监控开关，在 Process Explorer 中确认 `CoreForge.HardwareWorker.exe` 立即退出且所有 `PawnIO` 设备句柄彻底归零。
4. **Windows 防火墙离线断网与 `TCPView.exe` 零遥测审计**：
   - 在 `TCPView.exe` 或 Wireshark 中监控 `SyrgridLite.exe` / `CoreForge.Host.exe`：关闭“启动时自动检查更新”后，应用在完整运行周期内**零出站 TCP/UDP 连接**；在 Windows 防火墙完全阻断其出站联网后，所有监控、核心调度、显卡超频、内存测速与 PresentMon 报告导出均可独立离线运行。

---

## 3. 生产级 Authenticode 代码签名运维手册（直接对接构建脚本）

### 3.1 签名顺序红线（防止破坏 `workerSha256PinnedInHost` 防篡改校验）
`build-portable.ps1` 与 `build-installer.ps1` 内部具有严格的**混淆 -> 签名 -> 哈希固化**依赖链：
1. 编译 `worker\CoreForge.HardwareWorker.exe` -> 执行可选 `-ObfuscatorCommand` -> **签署 `CoreForge.HardwareWorker.exe`** -> 计算签名后二进制的最终 `$workerExeSha256`；
2. 将 `$workerExeSha256` 写入临时 `BuildHardeningSecrets.g.cs` 并编译进 `CoreForge.Host.exe` -> 执行可选 `-ObfuscatorCommand` -> **签署 `CoreForge.Host.exe`**；
3. 洁净暂存生成 `Syrgrid-Portable-win-x64.zip` 与内嵌 `payload.zip` -> 编译单文件 `Syrgrid-Setup-win-x64.exe` -> **签署 `Syrgrid-Setup-win-x64.exe`** -> 输出 `SHA256SUMS.txt` 与 `build-provenance.json`。

> **关键运维铁律**：**严禁在 `build-portable.ps1` / `build-installer.ps1` 执行完毕后，单独在外部手工对 `worker\CoreForge.HardwareWorker.exe` 补签 Authenticode 签名。** 外部事后补签会改变 `HardwareWorker.exe` 的 PE 文件字节与 SHA-256，导致 `CoreForge.Host.exe` 运行时防替换哈希校验拒绝启动子进程。所有签名必须通过构建脚本原生参数一次性流水线完成。

### 3.2 方式 A：硬件 USB Token / Windows 证书存储（EV / OV 代码签名证书）
适用于 Certum、DigiCert、Sectigo、SSL.com 等存储在 SafeNet / YubiKey 硬件 HSM Token 并已映射至 Windows 当前用户证书存储（`Cert:\CurrentUser\My`）的正式代码签名证书：

```powershell
# 1. 查询本机已插入硬件 Token 的代码签名证书 SHA-1 Thumbprint
Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
    Select-Object Subject, Issuer, NotAfter, Thumbprint

# 2. 一键构建并签署 Syrgrid Pro（便携目录 + Portable ZIP + 单文件 Setup.exe）
powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-installer.ps1 `
    -ArtifactsDir "artifacts" `
    -SignCertThumbprint "<40位证书SHA1指纹>" `
    -TimestampUrl "http://timestamp.digicert.com"

# 3. 一键构建并签署 Syrgrid Lite（零驱动便携目录 + Lite Portable ZIP）
powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-lite.ps1 `
    -OutDir "artifacts\SyrgridLite-win-x64" `
    -ZipOutPath "artifacts\SyrgridLite-Portable-win-x64.zip" `
    -SignCertThumbprint "<40位证书SHA1指纹>" `
    -TimestampUrl "http://timestamp.digicert.com"
```

### 3.3 方式 B：受保护 CI 环境下的 PFX 证书签名（密码走环境变量零明文泄露）
`build-installer.ps1`、`build-portable.ps1` 与 `build-lite.ps1` 原生支持从环境变量 `$env:SYRGRID_SIGN_PFX_PASSWORD` 读取证书口令，避免密码出现在命令行历史或 CI 日志中：

```powershell
# 在隔离发版机或受保护 Runner 中通过环境变量注入 PFX 密码（勿写入脚本或仓库）
$env:SYRGRID_SIGN_PFX_PASSWORD = "<运行时机密注入>"

powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-installer.ps1 `
    -SignPfxPath "C:\SecureVault\syrgrid-codesign.pfx" `
    -TimestampUrl "http://timestamp.digicert.com"

powershell -ExecutionPolicy Bypass -File E:\CoreForgeStudio\build-lite.ps1 `
    -SignPfxPath "C:\SecureVault\syrgrid-codesign.pfx" `
    -TimestampUrl "http://timestamp.digicert.com"

Remove-Item Env:\SYRGRID_SIGN_PFX_PASSWORD -ErrorAction SilentlyContinue
```

### 3.4 方式 C：Microsoft Artifact Signing（原 Azure Trusted Signing，`Azure.CodeSigning.Dlib` 云端 HSM）集成规范
微软 **Artifact Signing**（由 Trusted Signing 更名而来）无需实体 USB Token，证书链到微软根证书。底层通过 `signtool.exe` 加载 `Azure.CodeSigning.Dlib.dll` 与 `metadata.json`（含 `Endpoint`、`CodeSigningAccountName`、`CertificateProfileName`）完成签名。

1. **申请资格（以微软官方快速入门为准）**：公共信任证书面向美国、加拿大、欧盟、英国、澳大利亚、新西兰、日本、韩国、新加坡、瑞士、挪威、以色列的**组织**；**个人开发者仅限美国和加拿大**，且 Azure 计费账户类型须为 Individual、法定姓名与地址须与政府签发证件一致，并需在 Microsoft Authenticator 中完成 Verified ID。免费、试用与赞助订阅不可用。**个人身份验证通过后，签名里的发布者（CN / O）就是本人法定姓名。**不签发 EV 证书。
2. **前置依赖**：安装 Windows 10/11 SDK（x64 `signtool.exe` `10.0.22621.755+`，不支持 20348 版 SDK）、.NET 8 运行时、VC++ 运行库与 NuGet 包 `Microsoft.ArtifactSigning.Client`（提供 `bin\x64\Azure.CodeSigning.Dlib.dll`）；为发版身份分配 **Artifact Signing Certificate Profile Signer** 角色，并在发版会话通过 `az login` 或仅限发版机使用的服务主体完成认证。`metadata.json` 中的 `Endpoint` 必须与账户和证书配置文件所在区域一致（如 West US 2 为 `https://wus2.codesigning.azure.net`），否则会返回 403。
3. **证书只有 3 天有效期，必须加时间戳**：每次签名都要带 `/tr "http://timestamp.acs.microsoft.com" /td SHA256`，否则 3 天后签名失效。由于叶证书每隔几天就会更换，**应用内更新的签名连续性守卫必须按发布者主体（CN / O）与微软 ID Verified 签发链判断，不能固定证书指纹**。
4. **无缝接入现有构建流水线**：
   - 在 `Invoke-OptionalAuthenticodeSign`（或通过阶段钩子扩展）中传入 `/fd SHA256 /tr "http://timestamp.acs.microsoft.com" /td SHA256 /dlib "<DlibPath>\Azure.CodeSigning.Dlib.dll" /dmdf "<ConfigPath>\artifact-signing-metadata.json"`；
   - **尚未修改脚本参数时的零侵入直连技巧**：由于 `build-portable.ps1`、`build-installer.ps1` 与 `build-lite.ps1` 均在**签名步骤之前（且在计算 `$workerExeSha256` 之前）**调用 `-ObfuscatorCommand` 钩子并展开 `{TargetPath}`，运维人员可在不改动构建脚本的前提下，直接通过 `-ObfuscatorCommand` 在正确时序点驱动 `dlib` 签署 `HardwareWorker`、`Host`、`Installer` 与 `LiteHost`（若通过该钩子完成签名，保持 `-SignCertThumbprint ""` 并核对产物的 `Get-AuthenticodeSignature` 为 `Valid`；长期建议在三个构建脚本中并列增加 `-ArtifactSigningDlibPath` 与 `-ArtifactSigningMetadataPath` 参数，使 `build-provenance.json` 自动标记 `authenticodeSigned: true`）。

### 3.5 发版前签名完整性、RFC 3161 时间戳与溯源对账门禁
每次正式签署完成后，发版负责人必须在发布至 GitHub Releases 前执行以下 **4 步强制验收命令**（任一状态不为 `Valid` 或缺失计数器签名时间戳，严禁发版）：

```powershell
$targets = @(
    "artifacts\CoreForgeStudio-win-x64\worker\CoreForge.HardwareWorker.exe",
    "artifacts\CoreForgeStudio-win-x64\CoreForge.Host.exe",
    "artifacts\Syrgrid-Setup-win-x64.exe",
    "artifacts\SyrgridLite-win-x64\SyrgridLite.exe"
)

# 1. PowerShell Authenticode 状态与时间戳证书（TimeStamperCertificate）非空核验
foreach ($exe in $targets) {
    if (Test-Path -LiteralPath $exe) {
        $sig = Get-AuthenticodeSignature -LiteralPath $exe
        if ($sig.Status -ne "Valid" -or $null -eq $sig.TimeStamperCertificate) {
            throw "签名或 RFC 3161 时间戳校验未通过：$exe (Status=$($sig.Status))"
        }
        Write-Host "[PASS] $exe | Signer: $($sig.SignerCertificate.Subject) | Timestamp: $($sig.TimeStamperCertificate.Subject)" -ForegroundColor Green
    }
}

# 2. Windows SDK signtool 严格策略链（/pa Default Authenticode Policy）复核
$signTool = (Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" -Recurse -Filter "signtool.exe" |
    Where-Object { $_.FullName -match '\\x64\\signtool\.exe$' } |
    Sort-Object FullName -Descending | Select-Object -First 1).FullName
if ($signTool) {
    foreach ($exe in $targets) {
        if (Test-Path -LiteralPath $exe) { & $signTool verify /pa /all /tw $exe }
    }
}

# 3. 核对 Pro 版宿主内嵌固定的 HardwareWorker SHA-256 与签名后磁盘文件 100% 匹配
$provPro = Get-Content "artifacts\CoreForgeStudio-win-x64\build-provenance.json" -Raw | ConvertFrom-Json
$actualWorkerHash = (Get-FileHash "artifacts\CoreForgeStudio-win-x64\worker\CoreForge.HardwareWorker.exe" -Algorithm SHA256).Hash.ToLowerInvariant()
if ($provPro.workerSha256PinnedInHost -ne $actualWorkerHash) {
    throw "严重错误：签名后 HardwareWorker SHA-256 ($actualWorkerHash) 与 Host 内嵌绑定值 ($($provPro.workerSha256PinnedInHost)) 不一致。"
}
Write-Host "[PASS] HardwareWorker 签名后 SHA-256 与 CoreForge.Host 内嵌防篡改绑定一致：$actualWorkerHash" -ForegroundColor Green

# 4. 确认应用内更新签名连续性守卫前提：一旦首次发布已签名版本，后续所有热更新包必须使用同一发布者主体持续签名
```

---

## 4. 文档与社区内容发布前的商业 IP 自检门禁

在向公开网站、GitHub 仓库、评测媒体技术简报或未来玩家社区推送任何文档或 Schema 前，提交者必须完成以下 **5 项零泄密核验**：

- [ ] **无算法常数与公式外泄**：全文未出现硅片体质评分器、拓扑核心分配规划器或动态线程追踪规则引擎的内部评分公式、权重比例、EWMA 衰减系数或线程切换阈值数字。
- [ ] **无私有寄存器与固件字典外泄**：全文未出现 AMD RSMU/MP1 私有命令号、`AMD_ACPI` APCB 内部对象十六进制映射表、未公开 NVAPI 查询序号或 DDR5 自动合成私有系数。
- [ ] **无密钥、混淆规则与令牌结构外泄**：全文未出现 `EmbeddedWebUi.pak` 密钥掩码代码片段、混淆器保护规则细节或 `ES256` 私钥/签发端内部实现。
- [ ] **无虚假签名或虚构跑分**：未配置正式证书的构建如实标注未签名；未收齐实机 A-B-A 原始 CSV 的平台如实标注 `OPEN` 众测槽位。
- [ ] **全可核验命令真实有效**：文中给出的每一条 PowerShell 哈希、签名、零驱动扫描及 PresentMon CSV 校验命令均可在标准 Windows PowerShell 5.1 / PowerShell 7+ 直接运行通过。
