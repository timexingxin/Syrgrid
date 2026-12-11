<div align="center">
  <img src="assets/logo.png" width="128" alt="Syrgrid Logo" />
  <h1>Syrgrid</h1>
  <p>
    <strong>面向 AMD / Intel Windows 平台的双平台硬件性能工程、原生显卡超频温控、FlexCore 五档核心调度与可复现 PresentMon 基准工作台</strong>
  </p>
  <p>
    原生 NVIDIA 显卡超频与温控（零 RTCore64） · 系统重装与驱动连续性工作台（离线 WinPE） · AMD &amp; Intel CPU 调校与自动寻优 · DDR5 / LPDDR5X 内存分析 ·「柔光 / 凝锋 / 双擎 / 穹顶 / 磐阵」五档核心调度 · Syrgrid Lite V4 零 Ring-0 驱动轻量版 · 可导出 PresentMon A-B-A 评测报告
  </p>
  <p>
    <code>v1.5.12</code> ·
    <code>Windows 10 / 11 x64</code> ·
    <code>AMD &amp; Intel · Desktop &amp; Laptop</code> ·
    <code>零 WinRing0 · 零 RTCore64 · Pro(PawnIO) / Lite(零驱动)</code>
  </p>
  <p>
    <a href="https://github.com/timexingxin/Syrgrid/releases/latest"><strong>下载 v1.5.12</strong></a> ·
    <a href="#v1512-更新亮点">v1.5.12 更新亮点</a> ·
    <a href="#安全架构与权限透明">安全架构与信任说明</a> ·
    <a href="#性能实测与可复现数据规范">PresentMon 可复现评测</a> ·
    <a href="#自研核心调度引擎柔光--凝锋--双擎--穹顶--磐阵">五档核心调度</a> ·
    <a href="#官方下载与文件校验sha-256">下载与校验</a>
  </p>
</div>

---

## v1.5.12 更新亮点

> 构建日期：`2026-12-10`

### 1. 五档核心调度 2.0 全链路加固：热隔离防泄漏闭锁、下沉池重避让与无残留热切换
- **磐阵 2.0（极限稳 Low 帧）与双擎 2.0（3A 多核满吞吐）**：在纯物理核单 LP 末位噪声下沉（`NoiseSink`）与全宽超线程引擎任务池基础上，强化首核回退后的 `NoiseSink` 动态重避让、普通 SMT 模式半拆保留核 `SMT1` 自动剔除，以及非托管 `HardBindProcess` 分支实时音频线程（`AudioRealtime`）零限核豁免。
- **热隔离尾核防泄漏闭锁与柔光 2.0 热切换清理**：显式闭锁后台自定义语音分组（如 Discord / KOOK）在动态热隔离与磐阵 2.0 下的尾核防溢出策略（仅柔光 2.0 豁免）；消除穹顶 2.0 未检出第三管线时的窄域双写抖动，并在热切换至柔光 2.0 时自动还原前序模式线程级绑定残留。

### 2. 系统重装工作台三级磁盘风险判定、显卡甜点待机低功耗与 Standby 预热护航
- **系统重装三级物理风险判定与续传完整性硬化（Pro）**：多硬盘环境自动优选异盘缓存；主流**单 SSD 双分区（`C:` + `D:` 同属 `Disk 0`）**完整支持使用 `D:` 下载镜像、备份驱动与单分区还原并以 `Warning` 明确同盘注意事项，仅在 `UEFI/MBR` 或 `LegacyBIOS/GPT` 整盘转表冲突时硬性 `Blocked`；强化无校验器/不定长流断点续传防损坏、工作区重解析点跨盘逃逸拦截与多扩展名 DOS 保留设备名重命名。
- **显卡甜点锁频 P8 低功耗待机与残余崩溃哨兵保护（Pro）**：V-F 甜点削顶保留基础低频下限而不锁死恒定高电压，确保桌面待机回落 P8 低功耗；支持 `100% TGP` 封顶显卡向下调节功耗墙，传感器全失效时触发 `100%` 紧急风扇兜底，并保护前次蓝屏遗留的 `gpu-applying.sentinel` 不被提前退出实例误删。
- **两段式 Standby 预热期护航、游戏扫描词边界匹配与 Lite 快照回滚隔离（Pro &amp; Lite）**：`GamePreCache` 预热进行中自动抑制 30s 待机净空定时器，补充采样退化守卫；游戏库扫描改用词边界匹配并过滤未装完/DLC 清单；Lite 快照与检查点回滚逐项复验安全白名单并阻断底层硬件类快照回滚。

### 3. 承继核心能力（自 v1.5.7 – v1.5.11 持续演进）
- **10 款精选系统下载库 + 预置/启动单飞互斥硬化（Pro）**：内置千恋 QLWH 23H2/26H2、DunOS Win11/Win10 纯净版、ApexOS Win10 极致性能版、XOS 11 及官方专业版共 10 款系统下载库（预置 64 位 `SHA-256` 校验）；强化预置、回滚与启动单飞互斥锁、GBK 编码预检与 `TPM/LabConfig` 独立开关拆分。
- **原生显卡超频与温控工作台 + `StartupGpuGuard` 45 秒掉驱动（TDR）熔断（Pro）**：直接调用系统签名 **`nvapi64.dll` + `nvml.dll`**（**零 `RTCore64.sys`、零 `WinRing0`**），覆盖 RTX 50 Blackwell 及 RTX 20 / 30 / 40 系核心/显存频偏、功耗墙与温度墙联动、**V-F 定点降压锁频曲线**、三模风扇曲线（`>=85°C` 强制升温护栏、退出自动交还 VBIOS）与 5 槽位预设。
- **Syrgrid Lite V4 零 Ring-0 驱动版与双版物理隔离**：物理剥离 `CoreForge.HardwareWorker.exe` 与 `PawnIO_setup.exe`，标准用户 `asInvoker` 零 UAC 开箱启动，内置 Steam / Epic / Riot / WeGame 游戏自动扫描、2 档反作弊友好调度与安全低延迟优化，数据目录、计划任务与更新通道同 Pro 彻底隔离。
- **双平台 CPU / DDR5 调校、高 DPI 自适应缩放与 PresentMon 基准导出**：覆盖 AMD 9 大已核验 SMU 家族（含 Strix Point `CodeName=31`、AM5 SVI3 VSOC 编解码）与 Intel 12/13/14 代及 Core Ultra 200S/200HX 调校、DDR5 / 板载 LPDDR5X 分析、受控 `WebView2.ZoomFactor` + Windows ClearType 原生锐利中文字体渲染，以及含 SHA-256 哈希的 PresentMon A-B-A 评测报告包。

---

## 安全架构与权限透明

我们理解：**闭源桌面工具 + 管理员权限 + 底层硬件交互**天然需要可核验的信任基础。完整审计说明请查阅 [SECURITY-AND-TRUST.md](./SECURITY-AND-TRUST.md)，核心边界摘要如下：

- **双版本物理隔离（Lite 零驱动 vs Pro 签名驱动）**：Syrgrid Lite 物理不含 `CoreForge.HardwareWorker.exe` 与 `PawnIO`，以标准用户启动，服务端与启动流程均严禁触碰任何底层硬件或显卡超频写入；Syrgrid Pro 将底层 CPU/主板硬件读写隔离在独立子进程 `worker\CoreForge.HardwareWorker.exe`（绑定至 Win32 Job Object，可在顶栏随时启停以释放驱动句柄），命名管道仅授权 `Administrators` 与 `SYSTEM` 并执行 PID/镜像路径校验与 256-bit 一次性令牌握手。
- **零 WinRing0 · 零 RTCore64**：**不附带、不安装、不加载**存在已知高危漏洞（CVE-2020-14979 等）的 `WinRing0x64.sys`，也**不使用**传统第三方显卡超频内核驱动 `RTCore64.sys`。Pro 的原生显卡超频与温控直接通过系统签名 `nvapi64.dll` + `nvml.dll` 双通道完成；CPU/SMU/MSR 交互仅使用开源官方签名的 **PawnIO**，且所有内嵌引导与模块组件（`PawnIO_setup.exe`、`MicrosoftEdgeWebview2Setup.exe`、`IntelMSR.bin`）均在加载前校验固定 SHA-256 与签名主体。
- **调度调用边界**：FlexCore 仅调用 Windows 标准用户态调度与配置 API（`SetProcessDefaultCpuSets`、`SetThreadSelectedCpuSets`、`SetThreadIdealProcessorEx`、`SetPriorityClass`、`D3DKMTSetProcessSchedulingPriorityClass`、`NtSetProcessIoPriority`、`SetProcessPriorityBoost` 及可选 `HKLM` IFEO `PerfOptions`），**不注入游戏 DLL、不 Hook 渲染管线、不读写游戏进程内存**；实际反作弊兼容性始终以各游戏厂商现行策略为准。
- **零遥测与受限网络行为**：不包含埋点上报或账号追踪代码；仅在检查 GitHub Releases 更新、用户触发应用内下载（关闭无校验自动重定向，镜像强制 SHA-256 校验）或缺失 WebView2 兜底时发起 HTTPS 请求，断网下全部本地功能与离线 `ES256` 验签均可运行。
- **代码签名状态如实披露**：当前社区构建尚未配置商业 EV/OV 代码签名证书，`Syrgrid-Setup-win-x64.exe`、`CoreForge.Host.exe`、`CoreForge.HardwareWorker.exe` 与 `SyrgridLite.exe` 为**未签署 Authenticode 证书的二进制**，Windows SmartScreen 可能会提示“未知发布者”。发布流水线已内置 `SHA256SUMS.txt`、`build-provenance.json` 与签名连续性守卫，用户可在运行前先用 PowerShell 独立校验文件哈希（详见下方校验命令与 [SECURITY-AND-TRUST.md](./SECURITY-AND-TRUST.md)）。

---

## 性能实测与可复现数据规范

核心调度、显卡降压/超频与系统调优的实际帧率及帧时间收益受 **CPU 架构（单/双 CCD X3D、Intel 混合核、AMD 异构 APU）、显卡型号与体质、显卡瓶颈比例、Windows 版本、驱动版本与游戏线程模型** 影响显著，因此 Syrgrid **不发布未经环境标注的单一绝对提帧承诺**，而是将可复现评测工具直接内置在客户端中：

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

> 支持 **浅色 / 霜钛银蓝 / 雾砂浅陶 / 曜石碳墨** 四套工作台主题切换、受控 `WebView2.ZoomFactor` 等比缩放与 Windows ClearType 原生渲染、低开销托盘驻留、**安全与驱动信任清单** 以及 GitHub Releases 应用内下载校验与原位覆盖更新。

---

## 自研核心调度引擎（柔光 / 凝锋 / 双擎 / 穹顶 / 磐阵）

基于硬件 CPPC + 单核实测双源顺位，将游戏主线程、渲染子线程与后台噪声按需分区，面向不同核数规模与游戏线程模型提供五套策略：

| 调度策略 | 核心定位 | 线程编排与护栏机制 | 适用场景 |
| :--- | :--- | :--- | :--- |
| **柔光 2.0 · 进程域净化** | 零拆核 + Core 0 非对称后台围栏 + 反作弊零侵入软引导 | 单 CCD 全核零拆核并保留 Core 0 非对称后台围栏；双 CCD / Intel 混合架构自动净化至主簇/纯 P 核，Top-2 金核软引导遇 ACE 拒签单次熔断零重试，叠加四维 IFEO | 《三角洲行动》(ACE)、《无畏契约》(Vanguard) 等强内核反作弊游戏首选 |
| **凝锋 · 单核独占** | 单金核独占主线程 + 次席渲染走廊，核数紧凑与单核网游优先 | 将最重 1 条主线程锁定至单颗最强物理核，紧随金核分配次席渲染 SMT0 软走廊并保留宽工作池；双 CCD X3D 自动收敛至大三缓簇 | 4P/6 核平台、低线程混合本及 DX11 单主核重负载网游（如句柄未剥离时的《英雄联盟》/ DNF） |
| **双擎 2.0 · 异核并驱** | 3A 多核满吞吐专精：热距双金核 + 全宽 SMT 引擎池 + 流式噪声下沉 | 主/副双金核热距解耦（`\|ΔCore\|>=2`）+ 双向防互换护盾 + 零二梯队侵入全宽超线程任务池 + 跑图流式加载/编译下沉至末位弱核 + 最冷洁净逃生核 + 零全局 Boost 锁死 | 《黑神话：悟空》《赛博朋克 2077》《怪物猎人：荒野》《艾尔登法环》等 DX12/UE5 多核 3A 大作与《绝地求生》 |
| **穹顶 2.0 · 全域追焦** | 8 核+ 新一代电竞主力：热距双金核 + 三轨 RHI 自适应 + 噪声下沉 | 热距双金核 + 三轨 RHI 智能自适应（7 核软引导 / ≥8 核三物理核独立独占）+ 编译/加载噪声下沉 + 最冷洁净逃生核 + 零全局 Boost 锁死 + 5s 稳态轻巡检 | 8 核及以上平台《CS2》《Apex》《漫威争锋》《永劫无间》兼顾最高均帧与稳 Low |
| **磐阵 2.0 · 纯核零扰** | 免进 BIOS 单游戏纯物理真核阵列，冲刺最高最稳 1% / 0.1% Low | 单游戏剥离同核超线程（SMT1）消除 L1/L2 与端口争抢（后台照常使用超线程）+ 单 LP 末位弱真核噪声下沉 + 硬排噪声核的热距逃生簇 + 零全局 Boost 锁死 | 支持 SMT/HT 的 8 核 / ≥6P 核平台《永劫无间》团战拼刀及高刷电竞极限稳 Low 帧 |

### 配套隔离与进程守护机制
- **免重启「动态核心热隔离」与可选内核 `ReservedCpuSets`**：默认推荐免重启软件隔离（对浏览器/语音/直播提供豁免与非饥饿池，支持仅白名单非 PPL Session 0 噪声服务收敛）；高级用户也可在“核心隔离”卡片配置需重启生效的 `ReservedCpuSets`（反作弊内核拦截游戏建议保持清空）。
- **多架构拓扑适配与状态还原**：覆盖单/双 CCD X3D、非 X3D 双 CCD、AMD Strix Point（`4× Zen 5 + 6/8× Zen 5c`）、Intel P+E / P+E+LP-E 与无超线程 Arrow Lake / Lunar Lake；自动探测外部第三方调度器冲突并在游戏退出或停用规则时按持久化记录还原亲和性、`EcoQoS` 与优先级。

---

## 核心能力矩阵与工程权衡说明

### 1. 原生 NVIDIA 显卡超频与温控工作台（Pro）
- **零第三方驱动**：直接通过系统签名的 `nvapi64.dll` + `nvml.dll` 控制 RTX 20/30/40 与 RTX 50 Blackwell 核心/显存频偏、功耗墙、温度墙、V-F 定点降压锁频与三模风扇曲线，无需 `RTCore64.sys`。
- **多层容错保护**：写前 `"gpu-oc"` 时间戳快照、`>=85°C` 强制风扇安全护栏、程序退出自动交还 VBIOS 温控权，以及 `StartupGpuGuard` 45 秒观察窗开机掉驱动（TDR）崩溃熔断。实际稳定频偏与降压幅度取决于每张显卡的芯片体质、供电与机箱风道，建议配合游戏实测或压力测试逐步收敛。

### 2. 双平台 CPU 调校与自动寻优（Auto-OC / Auto-UV）
- **AMD 平台**：支持经校准桌面/HX 系列 PPT / TDC / EDC、Boost 频率上限、PBO Scalar、VSOC 与分核 **Curve Optimizer** 实时调校，支持通过 `AMD_ACPI` 事务写入主板固件（含 SVI3 `[0, 511]` 精准编解码）及 5 阶段自动分核负压寻优（监测有效频率防拉伸、温度墙与处理器 WHEA）；移动 APU（含 Strix Point `CodeName=31`）支持已验证的 MP1/RSMU 功耗与温度上限调节。
- **Intel 平台**：支持 12/13/14 代与 Core Ultra 200S/200HX（Arrow Lake）通过 PawnIO `IntelMSR.bin` 安全调节功耗墙、ICCMAX、TCC、倍频桶与电压偏移，并支持自动降压寻优与开机 45 秒观察窗熔断。

### 3. DDR5 / LPDDR5X 内存分析与时序调校
- 桌面 DDR5/DDR4 提供主/副时序校验、颗粒 `tRFC1` 纳秒折算、FCLK/VSOC 安全护栏、社区预设解析清洗、阶梯方案与主流主板 BIOS 抄作业单；移动端板载 **LPDDR5 / LPDDR5X** 自动切换至只读识别 + `NativeMemBench` 带宽/延迟实测与快速稳定性校验模式。

### 4. 系统低延迟配置与工程口径透明声明
- **0.500 ms 系统时钟分辨率（`NtSetTimerResolution`）**：调整的是 Windows 内核定时中断与线程 `Sleep` / 定时等待的唤醒粒度（Win11 22H2+ 需配合 `GlobalTimerResolutionRequests=1` 并重启后对后台请求全局生效），**不等同于 0.5 ms 的端到端键鼠输入延迟**；实际体感与帧时间变化因系统版本、平台硬件与游戏帧同步实现而异，且会略微提高待机唤醒频率。
- **高风险内核项（如关闭 Spectre / Meltdown 缓解）**：默认隔离在高级确认区并明确提示安全隔离级别降低的权衡；现代具备硬件缓解机制的处理器上游戏收益通常有限，不建议默认启用。
- **写前差异预览与快照回滚**：显卡超频、系统调优、NVAPI 3D 配置、IFEO 优先级与核心隔离写入均支持 DryRun 预览或写前时间戳快照（保存在 `%LOCALAPPDATA%\CoreForgeStudio\snapshots\`）；配套只读游戏资产预热（`FileAccess.Read`）与智能安全待机内存净空（30 分钟保护窗联动）。

### 5. 系统重装与驱动连续性工作台（Pro）
- **目标盘与缓存盘物理隔离**：强制将下载镜像、驱动备份与无人值守配置隔离在非目标 `NTFS` 分区（`<缓存盘>:\SyrgridOSWorkspace`），联动 **EasyRCV3 离线 WinPE** 预载网卡与 NVMe/RAID 驱动并在新系统首次部署时自动恢复驱动与 Wi-Fi 凭证。
- **无损回滚与高危门禁**：第一阶段预置自动备份 `EasyRC.INI.syrgrid.bak` 并支持一键完整撤销；第二阶段启动装机须勾选格式化确认并手动输入 `FORMAT <盘符>` 口令。

---

## 快速上手

### 运行前提
- **操作系统**：Windows 10（21H2 及以上）或 Windows 11（64 位 `x64`）
- **版本选择与运行权限**：
  - **Syrgrid Lite（零内核驱动大众版）**：标准用户即可直接解压运行 `SyrgridLite.exe`（零 Ring-0 驱动、零开箱 UAC 弹窗），仅在执行系统级优化项时按需提权。
  - **Syrgrid Pro（硬件极客完整版）**：以**管理员身份**运行 `CoreForge.Host.exe`（用于底层硬件读数、显卡/CPU 调校、系统配置与核心调度 API）；安装包与便携版内嵌微软签名 **WebView2** 引导器与开源签名 **PawnIO** 驱动（按需引导部署，不含 WinRing0 与 RTCore64）。

### 使用流程
1. **独立校验并运行**：按下方校验命令核对 SHA-256，按需求选择 Lite 绿色版或 Pro 安装包/绿色版启动。
2. **整机硬件与系统体检**：在 **「总览看板」** 执行一键体检，查看显示器刷新率、内存模式、时钟粒度与驱动就绪状态。
3. **配置核心调度并用 PresentMon 实测验证**：在 **「核心调度」** 页（Lite 可通过自动扫描直接添加已装游戏）挑选模式，Pro 用户可结合内置 PresentMon 工作台先录制 Windows 默认基线（`off`），再对比不同档位并导出报告包核验真实收益。
4. **按需微调显卡 / CPU / 内存与系统项（Pro）**：在 **「显卡超频」** / **「CPU 超频」** / **「内存调优」** / **「系统调试」** 中先确认能力边界、写前快照与熔断保护后再逐步调校。
5. **系统重装与驱动备份（Pro）**：在 **「系统重装」** 页可提前备份本机网卡/NVMe/芯片组驱动与 Wi-Fi 配置，选择非目标安全缓存分区后下载或导入 `.wim` / `.esd` / `.iso` 系统镜像并完成无人值守预置。

> **风险提示**：显卡超频/降压、CPU 负压（CO / Undervolt）与 DDR5 高频低时序调校强依赖个体体质、供电与散热。启用开机自动应用或写入主板固件前，请先完成稳定性压力测试并确认主板 `Clear CMOS` 或安全模式恢复方式。

---

## 官方下载与文件校验（SHA-256）

> 当前公开 Release 版本为 **`v1.5.12`**（构建日期：`2026-12-10`）；全部版本及 `SHA256SUMS.txt`、`build-provenance.json`、`SECURITY-AND-TRUST.md` 均可在 [GitHub Releases](https://github.com/timexingxin/Syrgrid/releases) 获取。

| 安装方式 | 文件名 | 大小 | 下载地址 | SHA-256 校验值 |
| :--- | :--- | :--- | :--- | :--- |
| **Pro 单文件快速安装包（推荐）** | `Syrgrid-Setup-win-x64.exe` | `184.50 MB` | [下载 v1.5.12 安装包](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.12/Syrgrid-Setup-win-x64.exe) | `8f4bf94ea48c183bbc0de805be8b1c3332ef5c5f2c65dd4b9e2b15cfd5758605` |
| **Pro 绿色免安装压缩包** | `Syrgrid-Portable-win-x64.zip` | `111.84 MB` | [下载 v1.5.12 绿色版](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.12/Syrgrid-Portable-win-x64.zip) | `c0236e61d5dafdd5bef9ae02959a32a9d511599dc2b8e21ec8545c524838160d` |
| **Lite 零内核驱动轻量便携版** | `SyrgridLite-Portable-win-x64.zip` | `74.47 MB` | [下载 v1.5.12 Lite 零驱动版](https://github.com/timexingxin/Syrgrid/releases/download/v1.5.12/SyrgridLite-Portable-win-x64.zip) | `b34ff47a13c59886ad0f3739446d1b0121b0be1aebc6199d3e38227c339d849c` |

运行前独立核验命令（PowerShell）：

```powershell
# 1. 校验下载包 SHA-256 是否与上表及 SHA256SUMS.txt 一致
Get-FileHash -Algorithm SHA256 .\Syrgrid-Setup-win-x64.exe, .\Syrgrid-Portable-win-x64.zip, .\SyrgridLite-Portable-win-x64.zip -ErrorAction SilentlyContinue

# 2. 确认本机未注册高危 WinRing0 或第三方 RTCore64 服务
Get-Service -Name "WinRing0_1_2_0", "RTCore64" -ErrorAction SilentlyContinue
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
