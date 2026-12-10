<div align="center">
  <img src="assets/logo.png" width="128" alt="Syrgrid Logo" />
  <h1>Syrgrid</h1>
  <p>
    <strong>面向 AMD / Intel Windows 平台的双平台硬件性能工程、FlexCore 五档核心调度与可复现 PresentMon 基准工作台</strong>
  </p>
  <p>
    AMD &amp; Intel CPU 调校与自动寻优 · DDR5 / LPDDR5X 内存分析与时序工作台 ·「柔光 / 凝锋 / 双擎 / 穹顶 / 磐阵」五档核心调度 · 可导出 PresentMon A-B-A 评测报告 · 0.500 ms 系统时钟守护
  </p>
  <p>
    <code>v1.5.7</code> ·
    <code>Windows 10 / 11 x64</code> ·
    <code>AMD &amp; Intel · Desktop &amp; Laptop</code> ·
    <code>零 WinRing0 · PawnIO 签名驱动后端</code>
  </p>
  <p>
    <a href="https://github.com/timexingxin/Syrgrid/releases/latest"><strong>下载 v1.5.7</strong></a> ·
    <a href="#v157-更新亮点">v1.5.7 更新亮点</a> ·
    <a href="#安全架构与权限透明">安全架构与信任说明</a> ·
    <a href="#性能实测与可复现数据规范">PresentMon 可复现评测</a> ·
    <a href="#自研核心调度引擎柔光--凝锋--双擎--穹顶--磐阵">五档核心调度</a> ·
    <a href="#官方下载与文件校验sha-256">下载与校验</a>
  </p>
</div>

---

## v1.5.7 更新亮点

> 构建日期：`2026-12-09`

- **Intel + AMD 双平台 CPU 超频与全系移动 APU（含 AMD Strix Point `CodeName=31`）支持**：
  - **AMD 移动 APU 扩展校准**：扩展内嵌 SMU 命令表至 9 大已核验家族，新增 **Strix Point（如 Ryzen AI 9 H 365 / HX 370，`CodeName=31`）** 以及 Hawk Point / Phoenix / Rembrandt / Cezanne / Dragon Range / Fire Range 的已验证 MP1 + RSMU 功耗与温度上限控制及移动功耗预设；对暂未校准或硬件不支持的实时项在交互前明确标注并禁用，避免“填完点应用后才报错”。
  - **AM5 SVI3 `[0, 511]` VSOC 编解码修复**：修复部分 AM5 主板 9-bit SVI3 电压编码（`0.245 + VID × 0.005 V`）被误按毫伏下发导致触发范围拦截的问题，并修复前置拦截（`Blocked`）时残留多余写前快照的问题。
  - **Intel 12/13/14 代 &amp; Core Ultra 200S/200HX（Arrow Lake）全套调校**：支持经 PawnIO 白名单模块 `IntelMSR.bin` 安全调节 PL1/PL2/Tau、ICCMAX、TCC 温度墙、睿频倍频桶与核心/Ring/SA 电压偏移（阶梯安全爬坡并在中途异常时自动回退）；配套 Intel 自动降压状态机（同算法 IA CEP 校验 + 1 Hz 温度/功耗实时看门狗）与开机 45 秒观察窗熔断守护。
- **双平台内存工作台与移动端 LPDDR5 / LPDDR5X / SO-DIMM 专属适配**：
  - 精准识别板载焊死 **LPDDR5 / LPDDR5X（`SMBIOSMemoryType = 35`）** 与笔记本 **SO-DIMM**；检测到板载内存时自动隐藏不适用的桌面 APCB 写入项并置顶 `NativeMemBench` 带宽/延迟实测与快速稳定性复测，桌面 DDR5 继续提供多颗粒安全护栏、预设导入、阶梯方案与主流主板 BIOS 抄作业单。
- **PresentMon 可公开复核基准报告包（MD + JSON + 原始 CSV + SHA-256）**：
  - 采集窗口并发以 1 Hz 采样 **`CoreForge.Host` 与 `CoreForge.HardwareWorker` 自身 CPU% / 内存占用（MB）及系统可用内存**，并输出 **Avg FPS**、**1% Low（P99 百分位与最慢 1% 帧均值双口径）**、**0.1% Low（P99.9）**、**P99 / P95 帧时间与标准差**、**顿卡帧计数（>25ms / >50ms / >2×均帧）** 与 **PresentMode / Independent Flip 占比**。
  - 新增 **纯净 Windows 默认基线（`off`）引导录制**（采样期间自动暂停本游规则与动态热隔离，结束后自动恢复）、**A-B-A 基线漂移核验** 与一键导出含硬件/驱动/OS/策略快照及 CSV SHA-256 的评测报告包（`report.md` + `report.json` + 原始 `.csv` + `.meta.json`）。
- **FlexCore 调度引擎并发加固与 AMD Strix Point (`4× Zen 5 + 6×/8× Zen 5c`) 异构优化**：
  - 修复热隔离切换与 500 ms 规则轮询并发重叠及丢拍问题，修复进程瞬时退出或被内核剥离句柄时的还原跟踪滞留与中止扫盘优先级回退。
  - 针对 **AMD Strix Point（4× Zen 5 + 6/8× Zen 5c）** 双 CCX 非对称 L3（16 MB + 8 MB）与 **Intel 4P 无超线程（Lunar Lake）** 补齐低线程防饥饿护栏、CCX/Zen c 专属标识与非对称 L3 总容量修正（Strix Point `24 MB`、双 CCD X3D `128 MB`）。
- **安全架构透明披露与发行硬化（新增 `SECURITY-AND-TRUST.md`）**：
  - 发行版默认启用 ReadyToRun 预编译、加密内存 WebUI 载荷（发行目录不平铺明文 `wwwroot/`）、宿主机内嵌校验 `CoreForge.HardwareWorker.exe` SHA-256、命名管道 128-bit 随机名 + 仅管理员/SYSTEM DACL + 双端 PID/镜像校验 + 256-bit 一次性会话令牌常量时间握手，以及设置页内置「安全与驱动信任清单」。
  - 全面清理文档与界面中的绝对化营销表述，明确披露系统时钟粒度、高风险内核项与反作弊兼容性边界。
- **全新 Syrgrid Lite 零内核驱动轻量便携版**：
  - 面向只需游戏调度与安全低延迟优化的主流玩家，推出独立 `SyrgridLite-Portable-win-x64.zip`（`70.44 MB`）：**零 Ring-0 驱动**（物理剥离 `PawnIO_setup.exe` 与 `CoreForge.HardwareWorker.exe`）、`asInvoker` 标准用户启动、零 1 Hz 遥测轮询；提供已安装游戏扫描、2 档反作弊友好调度（`V8` / `Gentle`）与一键安全优化，并与 Pro 双版本数据目录、自启任务和更新通道完全隔离（Pro 设置页支持一键无损导入 Lite 规则）。

---

## 安全架构与权限透明

我们理解：**闭源桌面工具 + 管理员权限 + 底层硬件交互**天然需要可核验的信任基础。完整审计说明请查阅 [SECURITY-AND-TRUST.md](./SECURITY-AND-TRUST.md)，核心边界摘要如下：

- **双进程权限隔离**：`CoreForge.Host.exe` 负责桌面 UI 与用户态调度，底层硬件读写隔离在独立子进程 `worker\CoreForge.HardwareWorker.exe`（绑定至 Win32 Job Object，可在界面顶栏随时启停以释放驱动句柄），命名管道仅授权 `Administrators` 与 `SYSTEM` 并执行 PID/镜像路径校验与 256-bit 一次性令牌握手。
- **零 WinRing0 · 仅使用开源签名 PawnIO 驱动**：**不附带、不安装、不加载**存在已知安全漏洞（CVE-2020-14979 等）的 `WinRing0x64.sys`；所有内嵌引导与模块组件（`PawnIO_setup.exe`、`MicrosoftEdgeWebview2Setup.exe`、`IntelMSR.bin`）均在加载前校验固定 SHA-256 与签名主体。
- **调度调用边界**：FlexCore 仅调用 Windows 标准用户态调度与配置 API（`SetProcessDefaultCpuSets`、`SetThreadSelectedCpuSets`、`SetThreadIdealProcessorEx`、`SetPriorityClass`、`D3DKMTSetProcessSchedulingPriorityClass`、`NtSetProcessIoPriority`、`SetProcessPriorityBoost` 及可选 `HKLM` IFEO `PerfOptions`），**不注入游戏 DLL、不 Hook 渲染管线、不读写游戏进程内存**；实际反作弊兼容性始终以各游戏厂商现行策略为准。
- **零遥测与受限网络行为**：不包含埋点上报或账号追踪代码；仅在检查 GitHub Releases 更新、用户触发应用内下载（关闭无校验自动重定向，镜像强制 SHA-256 校验）或缺失 WebView2 兜底时发起 HTTPS 请求，断网下全部本地功能可用。
- **代码签名状态如实披露**：当前社区构建尚未配置商业 EV/OV 代码签名证书，`Syrgrid-Setup-win-x64.exe`、`CoreForge.Host.exe` 与 `CoreForge.HardwareWorker.exe` 为**未签署 Authenticode 证书的二进制**，Windows SmartScreen 可能会提示“未知发布者”。发布流水线已内置 `SHA256SUMS.txt`、`build-provenance.json` 与签名连续性守卫，用户可在运行前先用 PowerShell 独立校验文件哈希（详见下方校验命令与 [SECURITY-AND-TRUST.md](./SECURITY-AND-TRUST.md)）。

---

## 性能实测与可复现数据规范

核心调度与系统调优的实际帧率及帧时间收益受 **CPU 架构（单/双 CCD X3D、Intel 混合核、AMD 异构 APU）、显卡瓶颈比例、Windows 版本、驱动版本与游戏线程模型** 影响显著，因此 Syrgrid **不发布未经环境标注的单一绝对提帧承诺**，而是将可复现评测工具直接内置在客户端中：

1. **统一对照基线（Windows 默认调度 `off`）**：内置「录制 Windows 默认基线 (`off`)」引导流程，采集期间自动暂停本游戏规则与动态热隔离并在结束后恢复（若开启了全局后台隔离则会前置提醒先关闭，避免污染基线）。
2. **A-B-A 多次复测与漂移核验**：建议采用 `off` → 策略 B → 策略 C → `off` 的 A-B-A 顺序、在固定路线/录像回放/自定义房中每种策略采集 ≥3 次（单次 30–60 秒），工作台自动计算基线 Avg FPS 与 1% Low 极差漂移，及时发现热降频或场景误差。
3. **完整指标 + 本软件后台开销**：导出包（`report.md` + `report.json` + 原始 `.csv` + `.meta.json`）并行记录：
   - **帧率与帧时间**：Avg FPS、**1% Low（P99 百分位 `1000/P99` 与最慢 1% 帧均值双口径）**、0.1% Low（P99.9）、P99 / P95 帧时间、帧时间标准差、顿卡帧计数（`>25ms` / `>50ms` / `>2×均帧`）及 PresentMode / Independent Flip 占比；
   - **后台资源开销**：采样窗口内 `CoreForge.Host` 与 `CoreForge.HardwareWorker` 的平均 CPU% / 内存占用（MB）及系统可用内存；
   - **环境可追溯性**：CPU 拓扑、显卡与驱动版本、内存配置、OS 版本、系统时钟分辨率、HAGS/游戏模式/VBS/HVCI/热隔离状态以及每份原始 CSV 的 SHA-256 哈希。

欢迎社区用户使用内置导出功能提交不同 CPU / 显卡 / 游戏的实测报告包（`report.md` + `report.json` + 原始 CSV）参与公开横向验证。

---

## 实机界面预览

### 1. 硬件总览、实时遥测与整机诊断体检

![Syrgrid 硬件总览看板](assets/overview.png)

> 首屏展示整机硬件指纹（含正确累加的非对称 L3 缓存与异构核心拓扑）、实时核心频率/有效时钟波形、分核负压（CO）与体质金核顺位，以及显示器刷新率、内存分频、PCIe 链路与 WHEA 日志诊断。

### 2. FlexCore 五档核心调度与 PresentMon 实测工作台

![Syrgrid 五档核心调度工作台](assets/scheduler.png)

> 一站式配置游戏专属核池、**「柔光 / 凝锋 / 双擎 / 穹顶 / 磐阵」**五档核心调度策略、8 维实时状态回执、只读游戏资产预热、免重启「动态核心热隔离」与 PresentMon 多档实测对比及报告导出。

### 3. 系统设置中心、四套工作台主题与安全信任清单

![Syrgrid 系统设置中心](assets/settings-midnight.png)

> 支持 **浅色 / 霜钛银蓝 / 雾砂浅陶 / 曜石碳墨** 四套工作台主题切换、Per-Monitor V2 DPI 缩放、低开销托盘驻留、**安全与驱动信任清单** 以及 GitHub Releases 应用内下载校验与原位覆盖更新。

---

## 自研核心调度引擎（柔光 / 凝锋 / 双擎 / 穹顶 / 磐阵）

基于硬件 CPPC + 单核实测双源顺位，将游戏主线程、渲染子线程与后台噪声按需分区，面向不同核数规模与游戏线程模型提供五套策略：

| 调度策略 | 核心定位 | 线程编排与护栏机制 | 适用场景 |
| :--- | :--- | :--- | :--- |
| **柔光 · 通用进程** | 零首核剥离 + 零进程域收窄 + 可保留 CPU 0 全核运行 | 不拆首核、零线程级改绑，单 CCD 支持全核直通；双 CCD X3D 跨核池且大三缓侧 ≥4 线程时自动收敛至 V-Cache CCD0 并把副 CCD 留给后台，叠加四维优先级与 EcoQoS 解除 | 单/双 CCD《三角洲行动》(ACE)、对拆核敏感的《无畏契约》(Vanguard) 或作为温和对照组 |
| **凝锋 · 单核独占** | 单金核独占主线程 + 次席渲染走廊，核数紧凑与单核网游优先 | 将最重 1 条主线程锁定至单颗最强物理核，紧随金核分配次席渲染 SMT0 软走廊并保留宽工作池；双 CCD X3D 自动收敛至大三缓簇 | 4P/6 核笔记本、低线程混合平台（如 Lunar Lake）及重单核网游 |
| **双擎 · 异核并驱** | 同簇热解耦双轨防互换 + 零二梯队侵入全宽自由引擎 Job 池 | 主/副两条最重线程分置同簇不相邻物理好核（降低积热降频风险）并加双向防互换护盾，不切分二梯队走廊，保留完整自由工作池供引擎任务图调度 | DX12 / Vulkan / UE5 多核 3A 大作、大战场游戏及 AMD Strix Point 异构笔记本默认推荐 |
| **穹顶 · 全域追焦** | 双轨主核 + 二梯队双真核走廊 + 全域 HighQoS | 双金核异核独享 + 二梯队 SMT0 真核走廊 + SMT0 优先工作池 + 500 ms 自适应 EWMA 追焦与动态梯队提权 | 8 核及以上平台《CS2》《无畏契约》等强双核竞技游戏 |
| **磐阵 · 纯核零扰** | 免进 BIOS 单游戏纯物理真核阵列，面向 1% / 0.1% Low 对比 | 仅对当前游戏剥离同核超线程（SMT1）以减少同核 L1/L2 与执行端口争抢，后台仍保留完整超线程；可用物理大核不足 6 颗时自动触发防饥饿保底保留超线程（无超线程平台与双擎核心域一致） | 支持 SMT/HT 的 8 核 / ≥6P 核平台上对比团战 1% / 0.1% Low 帧表现 |

### 配套隔离与进程守护机制
- **免重启「动态核心热隔离」与可选内核 `ReservedCpuSets`**：默认推荐免重启软件隔离（对浏览器/语音/直播提供豁免与非饥饿池，支持仅白名单非 PPL Session 0 噪声服务收敛）；高级用户也可在“核心隔离”卡片配置需重启生效的 `ReservedCpuSets`（反作弊内核拦截游戏建议保持清空）。
- **多架构拓扑适配与状态还原**：覆盖单/双 CCD X3D、非 X3D 双 CCD、AMD Strix Point（`4× Zen 5 + 6/8× Zen 5c`）、Intel P+E / P+E+LP-E 与无超线程 Arrow Lake / Lunar Lake；自动探测外部第三方调度器冲突并在游戏退出或停用规则时按持久化记录还原亲和性、`EcoQoS` 与优先级。

---

## 核心能力矩阵与工程权衡说明

### 1. 双平台 CPU 调校与自动寻优（Auto-OC / Auto-UV）
- **AMD 平台**：支持经校准桌面/HX 系列 PPT / TDC / EDC、Boost 频率上限、PBO Scalar、VSOC 与分核 **Curve Optimizer** 实时调校，支持通过 `AMD_ACPI` 事务写入主板固件（含 SVI3 `[0, 511]` 精准编解码）及 5 阶段自动分核负压寻优（监测有效频率防拉伸、温度墙与处理器 WHEA）；移动 APU（含 Strix Point `CodeName=31`）支持已验证的 MP1/RSMU 功耗与温度上限调节。
- **Intel 平台**：支持 12/13/14 代与 Core Ultra 200S/200HX（Arrow Lake）通过 PawnIO `IntelMSR.bin` 安全调节功耗墙、ICCMAX、TCC、倍频桶与电压偏移，并支持自动降压寻优与开机 45 秒观察窗熔断。

### 2. DDR5 / LPDDR5X 内存分析与时序调校
- 桌面 DDR5/DDR4 提供主/副时序校验、颗粒 `tRFC1` 纳秒折算、FCLK/VSOC 安全护栏、社区预设解析清洗、阶梯方案与主流主板 BIOS 抄作业单；移动端板载 **LPDDR5 / LPDDR5X** 自动切换至只读识别 + `NativeMemBench` 带宽/延迟实测与快速稳定性校验模式。

### 3. 系统低延迟配置与工程口径透明声明
- **0.500 ms 系统时钟分辨率（`NtSetTimerResolution`）**：调整的是 Windows 内核定时中断与线程 `Sleep` / 定时等待的唤醒粒度（Win11 22H2+ 需配合 `GlobalTimerResolutionRequests=1` 并重启后对后台请求全局生效），**不等同于 0.5 ms 的端到端键鼠输入延迟**；实际体感与帧时间变化因系统版本、平台硬件与游戏帧同步实现而异，且会略微提高待机唤醒频率。
- **高风险内核项（如关闭 Spectre / Meltdown 缓解）**：默认隔离在高级确认区并明确提示安全隔离级别降低的权衡；现代具备硬件缓解机制的处理器上游戏收益通常有限，不建议默认启用。
- **写前差异预览与快照回滚**：系统调优、NVAPI 3D 配置、IFEO 优先级与核心隔离写入均支持 DryRun 预览并在 `%LOCALAPPDATA%\CoreForgeStudio\snapshots\` 保存时间戳写前快照；配套只读游戏资产预热（`FileAccess.Read`）与智能安全待机内存净空（30 分钟保护窗联动）。

---

## 快速上手

### 运行前提
- **操作系统**：Windows 10（21H2 及以上）或 Windows 11（64 位 `x64`）
- **运行权限**：以**管理员身份**运行（底层硬件读数、系统配置与核心调度 API 必需）
- **运行库与驱动**：安装包与便携版均内嵌微软签名 **WebView2** 引导器与开源签名 **PawnIO** 驱动（按需引导部署，不含 WinRing0）

### 使用流程
1. **独立校验并运行**：按下方校验命令核对 SHA-256，运行单文件安装包或解压绿色版并以管理员身份启动 `CoreForge.Host.exe`。
2. **整机硬件与系统体检**：在 **「总览看板」** 执行一键体检，查看显示器刷新率、内存模式、时钟粒度与驱动就绪状态。
3. **配置五档调度并用 PresentMon 实测验证**：在 **「核心调度」** 页按 CPU 与游戏类型挑选模式，结合内置 PresentMon 工作台先录制 Windows 默认基线（`off`），再对比不同档位并导出报告包核验真实收益。
4. **按需微调 CPU / 内存与系统项**：在 **「CPU 超频」** / **「内存调优」** / **「系统调试」** 中先查看能力边界与 DryRun 预览再应用。

> **风险提示**：CPU 负压（CO / Undervolt）与 DDR5 高频低时序调校强依赖散热与个体体质。写入主板固件前请通过稳定性压力测试并确认主板的 `Clear CMOS` 复位方法。

---

## 官方下载与文件校验（SHA-256）

> 当前公开 Release 版本为 **`v1.5.7`**（构建日期：`2026-12-09`）；全部版本及 `SHA256SUMS.txt`、`build-provenance.json`、`SECURITY-AND-TRUST.md` 均可在 [GitHub Releases](https://github.com/timexingxin/Syrgrid/releases) 获取。

| 安装方式 | 文件名 | 大小 | 下载地址 | SHA-256 校验值 |
| :--- | :--- | :--- | :--- | :--- |
| **Pro 单文件快速安装包（推荐）** | `Syrgrid-Setup-win-x64.exe` | `182.70 MB` | [下载 v1.5.7 安装包](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.7/Syrgrid-Setup-win-x64.exe) | `ef616843643433756c8bd8e2361c86431b6bd39a3e41ad4b1bd2283dd65ffe6c` |
| **Pro 绿色免安装压缩包** | `Syrgrid-Portable-win-x64.zip` | `110.03 MB` | [下载 v1.5.7 绿色版](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.7/Syrgrid-Portable-win-x64.zip) | `79fe46bccebeb4a57ae78e1334043e3d25bb29e055b7741d91a02151516e5e3d` |
| **Lite 零内核驱动轻量便携版** | `SyrgridLite-Portable-win-x64.zip` | `70.44 MB` | [下载 v1.5.7 Lite 零驱动版](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.7/SyrgridLite-Portable-win-x64.zip) | `93939171afa613c38562a46393cea621ed934457b4673ae340419c8a60217e11` |

运行前独立核验命令（PowerShell）：

```powershell
# 1. 校验下载包 SHA-256 是否与上表及 SHA256SUMS.txt 一致
Get-FileHash -Algorithm SHA256 .\Syrgrid-Setup-win-x64.exe, .\Syrgrid-Portable-win-x64.zip, .\SyrgridLite-Portable-win-x64.zip -ErrorAction SilentlyContinue

# 2. 确认本机未注册高危 WinRing0 服务
Get-Service -Name "WinRing0_1_2_0" -ErrorAction SilentlyContinue
```

---

## 全平台 CPU（台式 / 笔记本）× 游戏类型调度参考矩阵

> 下表为结合拓扑结构给出的**初始对比建议**，实际最优档位因游戏版本、显卡负载与系统配置而异，建议结合内置 PresentMon 对比本机 Windows 默认基线（`off`）后决定。

### 1. 按 CPU 平台选档参考

| CPU 平台类型 | 代表型号 | 初始推荐 | PresentMon 对比备选 | 关键注意项 |
| :--- | :--- | :--- | :--- | :--- |
| **AMD 单 CCD X3D 台式机** | `9800X3D` / `7800X3D` / `5800X3D` | **穹顶 · 全域追焦** | 竞技 FPS 对比 **磐阵**（7 纯真核）；UE5/3A 对比 **双擎**；温和直通选 **柔光** | Core 0 留后台；反作弊网游建议保持清空 `ReservedCpuSets` |
| **AMD 双 CCD X3D 桌面 / 旗舰本** | `9950X3D` / `9900X3D` / `7950X3D` / `9955HX3D` | **穹顶 · 全域追焦** / **磐阵** | 对比 **磐阵**（CCD0 纯 V-Cache 真核，CCD1 留后台）；《三角洲行动》选 **柔光** / **双擎** | 五档均支持跨核池自动收敛至 V-Cache CCD |
| **AMD 异构移动 APU（Strix Point / Krackan）** | `AI 9 H 365`（`4 Zen5 + 6 Zen5c`） / `AI 9 HX 370`（`4+8`） | **双擎 · 异核并驱** | 强双核网游对比 **穹顶**；稳 Low 对比 **磐阵**（8–10 纯真核）；零拆核选 **柔光** | 保留全 Zen 5 + 多数 Zen 5c 防 4 核饥饿，仅划末位 1–2 颗 Zen 5c 给后台；勿勾「首核强绑」 |
| **AMD 8 核非 X3D 桌面 / 标压本** | `9700X` / `7700X` / `7840HS` / `8845HS` | **穹顶 · 全域追焦** | FPS 对比 **磐阵**；重多核 3A 对比 **双擎** | 笔记本勿勾「首核强绑」，保留同簇逃生应对功耗/温度墙 |
| **AMD 12–16 核非 X3D 双 CCD** | `9950X` / `9900X` / `7950X` | 竞技对比 **穹顶**（单 CCD0）；3A 选 **双擎** | 竞技对比 **磐阵**（单 CCD0 纯真核） | 竞技网游可实测单 CCD0 减少跨 CCD 通信延迟 vs 全核差异 |
| **AMD 6 核桌面 / 游戏本** | `9600X` / `7500F` / `5600` / `7640HS` | **凝锋 · 单核独占** | 可对比 **双擎** / **柔光** | 空出 Core 0 后仅余 5 核，「磐阵」会自动触发保底保留超线程 |
| **Intel 13/14 代 8P 桌面 &amp; HX 旗舰本** | `14900K` / `14700K` / `13900K` / `14900HX` / `14700HX` | **穹顶 · 全域追焦** / **磐阵** | 竞技 FPS 对比 **磐阵**（纯 P 核去 HT）；3A 对比 **双擎** | E 核承接后台（浏览器豁免）；HX 笔记本勿勾「首核强绑」 |
| **Intel 6P 桌面 &amp; Core Ultra 100H** | `14600K` / `13600K` / `Ultra 9 185H`（`6P+8E+2LP-E`） | **穹顶 · 全域追焦** | 多核 3A 选 **双擎**；单核网游选 **凝锋**；竞技对比 **磐阵**（6 纯 P 真核） | Core Ultra 三层异构自动避开 SoC LP-E 拥堵，由计算 E 核承接后台 |
| **Intel Core Ultra 200S / 200HX（无 HT）** | `Ultra 9 285K` / `Ultra 7 265K` / `Ultra 9 285HX` | **穹顶 · 全域追焦** / **双擎** | 对比 **磐阵**（纯 P 核去 E 核） | 原生无超线程，磐阵与双擎在核心池上均运行于物理核，区别在于 6P 保护阈值与动态提权策略 |
| **Intel 4P 游戏本 / 轻薄本 / Lunar Lake** | `13500H` / `12500H` / `Core Ultra 200V`（`4P+4LP-E`） | **凝锋 · 单核独占** | 温和对比 **柔光** | 仅 4 颗 P 核，Lunar Lake（4T 无 HT）自动并入部分 E/LP-E 进游戏池防饥饿；主线程固定优先 P 核 |

### 2. 按游戏类型与典型场景参考

| 游戏类型 | 代表游戏 | 初始推荐 | PresentMon 对比备选 | 核心考量 |
| :--- | :--- | :--- | :--- | :--- |
| **高帧竞技 FPS** | 《无畏契约 Valorant》《CS2》《PUBG》《逃离塔科夫》《Apex》 | **穹顶 · 全域追焦** | **磐阵 · 纯核零扰** / **柔光** | 对比单/双金核追焦 vs 纯物理真核减少 SMT 争抢对 1% / 0.1% Low 的实际差异；对拆核敏感切「柔光」 |
| **单核负载集中型网游 / MOBA / MMORPG** | 《英雄联盟》《DOTA2》《魔兽世界》《剑网3》《DNF》 | **凝锋 · 单核独占**（≤6 核）<br>**穹顶 · 全域追焦**（8 核+） | 8 核+ 可对比 **磐阵** | 瓶颈集中在单条主线程时，单主核独占 + 保留宽工作池通常更稳健 |
| **现代 DX12 / Vulkan / UE5 多核大作** | 《三角洲行动》《黑神话：悟空》《赛博朋克 2077》《战地》《怪物猎人：荒野》 | **柔光 · 通用进程** / **双擎 · 异核并驱** | **穹顶 · 全域追焦** | 《三角洲行动》建议先用零拆核「柔光」对照「双擎」；其他重多核 3A 优先「双擎」保留自由 Job 池 |
| **《永劫无间》** | 《永劫无间》 | ≥8 游戏大核对比 **磐阵**；其余选 **双擎**；≤6 核选 **凝锋** | 配合只读资产预热 + `boot.config` + PresentMon A-B-A 实测 | 结合工作池物理核数匹配 `job-worker-count` 并通过实测验证团战 1% Low |
| **内核级反作弊保护网游** | Vanguard / EAC / ACE 游戏 | 按上方场景选五档默认软调度 | — | 默认仅用软 `CpuSets` + `IdealProcessor`，**切勿勾选「进程强绑 / 首核强绑」且建议清空 `ReservedCpuSets`** |
