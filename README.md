<div align="center">
  <img src="assets/logo.png" width="116" alt="Syrgrid Logo" />
  <h1>Syrgrid</h1>
  <p>
    <picture><source media="(prefers-color-scheme: dark)" srcset="assets/lang-zh-active-dark.svg"><img src="assets/lang-zh-active-light.svg" height="28" alt="简体中文 · 当前"></picture>&nbsp;&nbsp;<a href="./README.en.md"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/lang-en-switch-dark.svg"><img src="assets/lang-en-switch-light.svg" height="28" alt="Read in English"></picture></a>
  </p>
  <p><strong>Windows 游戏核心调度与全链路硬件深度调试桌面工作台</strong></p>
  <p>
    <strong>Lite 零驱动版</strong>：纯粹的一键低延迟调试优化 + 《三角洲行动》&amp;《CS2》专属优化 + 独立核心池与 <code>S1 凝锋 2.0</code> / <code>G0 柔光 3.0</code> 直接稳帧（二进制零 <code>PawnIO</code>）<br />
    <strong>Pro 完整工作台</strong>：五档核心调度 3.0（S1 凝锋 2.0 / X3 穹顶 3.0 / G0 柔光 3.0） · 《三角洲行动》/《CS2》双专属游戏专调与 DLSS 4.5 · 满压自动超频与免进 BIOS 直写 · 原生显卡超频温控 · 一键重装系统
  </p>
  <p>
    <code>v1.8.3</code> ·
    <code>Windows 10 / 11 x64</code> ·
    <code>内置中/英双语界面</code> ·
    <code>AMD &amp; Intel · 台式机 / 笔记本</code> ·
    <code>零 WinRing0 · 零 RTCore64</code> ·
    <code>Lite (物理零驱动) / Pro (签名 PawnIO)</code>
  </p>
  <p>
    <a href="https://syrgrid.vercel.app/"><strong>官方网站</strong></a> ·
    <a href="https://github.com/timexingxin/Syrgrid/releases/tag/v1.8.3"><strong>下载 v1.8.3</strong></a> ·
    <a href="#pro-与-lite-双版本定位10-秒选对版本">Pro 与 Lite 怎么选</a> ·
    <a href="#核心分配与五档游戏调度">核心分配与五档游戏调度</a> ·
    <a href="#全方位硬件深度调试">全方位硬件深度调试</a> ·
    <a href="#兼容矩阵与可独立核验信任体系">兼容矩阵与众测协议</a> ·
    <a href="#官方下载与离线安全验真">离线安全验真</a>
  </p>
</div>

<br />

<div align="center">
  <img src="assets/overview.png" width="96%" alt="Syrgrid Pro 硬件总览与诊断体检" />
  <p><sub>Syrgrid Pro 硬件总览：整机硬件档案、显示器刷新率与 PCIe 链路体检、分核实时有效频率与负压监测</sub></p>
</div>

---

## 为什么做 Syrgrid

把一台 Windows 游戏主机调到真正跟手稳定，过去往往要在五六个工具之间来回折腾：找纯净镜像重装系统、担心重装完断网缺驱动、进主板 BIOS 一遍遍试分核负压、开脚本烤机、手动改进程亲和掩码、再装第三方工具调显卡曲线。

对于只想安稳打网游的大众玩家，许多综合工具又捆绑了老旧内核驱动与繁杂硬件写入口，既增加系统风险，也容易引起内核级反作弊误判。

**Syrgrid 用同源构建、物理隔离的双发行版一次性解决这两类需求**，并严守三条工程底线：

- **拒绝玄学，用实测闭环说话**：核心调度内置 PresentMon 帧时间采集与 A-B-A 首尾双基线对比；自动超频执行六向量满压与全核瞬态切核验收，收益与稳定性均可复核。
- **拒绝高危黑盒驱动**：全系彻底不含存在已知提权漏洞的 `WinRing0` 与第三方显卡驱动 `RTCore64.sys`。Lite 版物理零内核驱动、免 UAC 直接运行；Pro 版仅按需调用开源签名驱动 `PawnIO` 与系统已签名的 `nvapi64.dll` / `nvml.dll`。
- **每一步都有原值快照与熔断回退**：修改系统配置、核心调度、显卡参数或写入主板 BIOS 前均自动落盘时间戳快照；CPU 与显卡开机配置均配备 45 秒崩溃 / 掉驱动（TDR）自动熔断保护。

---

## Pro 与 Lite 双版本定位（10 秒选对版本）

Syrgrid Lite 与 Syrgrid Pro 同源构建并在同一官方 Release 发布，**全系桌面客户端（Pro &amp; Lite）原生内置简体中文 / English 双语界面实时切换**。两个版本拥有各自独立的数据目录与更新通道，可在同一台电脑共存；**在 Lite 中配置好的游戏调度规则，日后升级至 Pro 时可一键无缝导入**。

### Syrgrid Lite — 纯粹的一键调试优化 + 核心分配/核心调度直接优化游戏（零内核驱动大众首选）

不碰 BIOS、不调电压、**物理零内核驱动**（编译期与打包期双重剥离硬件子进程与一切 `.sys` / `.bin` 驱动模块），标准用户权限免 UAC 双击即开，专注把网游与日常游戏最核心的两件事做到位：

1. **纯粹的一键低延迟调试优化**：集成 `0.500ms` 系统时钟唤醒粒度保持、两段式零驱逐待机内存净空（仅回收低优先级 Standby 页，绝不调用 `EmptyWorkingSet` 驱逐游戏热内存）、游戏资产只读预热（PreCache）以及键鼠输入与画面直通配置；所有项目执行前自动生成原值快照，随时可一键回退。
2. **核心分配与核心调度直接优化游戏**：自动扫描本机 Steam / Epic / Riot / WeGame 已装游戏；游戏启动瞬间自动将后台杂务隔离出主力大核，按当前 CPU 拓扑直接分配核心并拉起 CPU / GPU / I/O / 内存四维优先级守护，退出游戏即刻无痕还原。全程纯用户态零注入、不读写游戏进程内存，天然适配《三角洲行动》ACE、《无畏契约》Vanguard 等强反作弊环境。

### Syrgrid Pro — 全方位硬件、BIOS、显卡、内存与系统深度调试工作台（硬核极客 / 发烧友完整版）

完整包含 Lite 的一键优化与自动扫游守护体验，并开放从主板固件到操作系统内核的全链路深度调试能力：

1. **完整五档核心调度 + PresentMon A-B-A 帧时间实测对比**：在 `G0 柔光` / `S1 凝锋` / `D2 双擎` 基础上，解锁 **`X3 穹顶`（三轨 RHI 渲染独占与加载噪声下沉）** 与 **`P0 磐阵`（免进 BIOS 单游戏纯物理真核 `SMT0` 稳 Low 堡垒）**，支持交互式核心池拓扑编排与双口径 `1% Low` / `0.1% Low` 实测对照。
2. **AMD & Intel 满压六向量自动超频 + 免进 BIOS 硬件直写**：编排 `y-cruncher` 六大负载向量叠加全核变占空比瞬态切核压测，支持两阶段 `+FMax` 真高频分核寻优、基于 `AMD_ACPI` 原子事务的主板 BIOS 固件固化与下次冷启动自动回读核验，同步涵盖 Intel 引导式自动降压（含 IA CEP 吞吐防塌陷与 13 个白名单 MSR）。
3. **原生 NVIDIA 显卡超频、V-F 甜点降压锁频与自定义风扇温控**：直接调用系统签名的 `nvapi64.dll` + `nvml.dll`（零 `RTCore64`），支持 RTX 20–50 系核心/显存频偏、`100%` 锁上限卡向下限功、三模风扇曲线（`>= 85°C` 强制满转保护，退出自动交还 VBIOS）与 45 秒掉驱动开机熔断。
4. **DDR5 / 板载 LPDDR5X 时序分析与带宽延迟基准**：支持桌面 DDR5 SPD / UMC SMN 时序解码、数学约束校验、三阶梯参数单与 HTML 救砖卡；移动与板载焊死 LPDDR5X 自动运行零风险只读 `NativeMemBench` 测量各级缓存延迟与多线程带宽。
5. **Windows 底层内核 / 中断 / DWM / 电源精细调试矩阵**：覆盖调度量子、BCD 时钟、消息信号中断（MSI）、网络协议栈与电源隐藏策略，全量支持 DryRun 差异预览与快照回滚。
6. **内置 10 款精简/原版系统库 + 离线 WinPE 一键重装与驱动连续性续传**：重装前自动导出本机有线网卡、Wi-Fi、NVMe 与芯片组驱动，进新桌面不断网；强制非目标盘缓存物理隔离与防误格 U 盘护栏。

<div align="center">
  <img src="assets/lite-home.png" width="92%" alt="Syrgrid Lite 零内核驱动轻量版首页" />
  <p><sub>Syrgrid Lite 零内核驱动版：免 UAC 启动、开玩前 4 项快速自检、一键低延迟调试与自动扫游核心调度守护</sub></p>
</div>

| 对比维度 | **Syrgrid Lite（零内核驱动大众首选）** | **Syrgrid Pro（全方位深度调试完整版）** |
| :--- | :--- | :--- |
| **核心定位** | 纯粹的一键低延迟调试 + 核心分配直接优化游戏 | 全方位硬件、BIOS、显卡、内存、内核与重装工作台 |
| **驱动与启动权限** | **物理零内核驱动**（零 `.sys` / 零硬件子进程），标准用户免 UAC 即开 | 开源签名驱动 `PawnIO`（顶栏可随时停用释放句柄）+ 系统签名 `nvapi64` / `nvml` |
| **核心分配与游戏调度** | 自动扫游 + 三档用户态调度（`S1 凝锋` / `D2 双擎` / `G0 柔光`）+ 免重启热隔离 | 完整五档核心调度（新增 `X3 穹顶` &amp; `P0 磐阵`）+ 交互核心池 + PresentMon A-B-A 实测 |
| **系统与内存低延迟优化** | 一键安全竞技优化、《三角洲行动》&amp;《CS2》专属一键优化（含 DLSS 4.5 与 NVIDIA App 配套）、`0.500ms` 时钟、两段式待机内存净空、只读资产预热、快照回退 | 全部 Lite 优化项 + 统一「游戏专调」双专页（《三角洲行动》ACE 安全全套 + 《CS2》12 项程序专属驱动优化）+ 「系统调试」永劫无间一键全链路低延迟 + 底层内核 / 中断 / DWM / 电源矩阵 |
| **CPU / BIOS / 显卡 / 内存调校** | 物理剥离（服务端默认拒绝全部硬件写接口，极简零打扰） | **满压自动超频 + 免进 BIOS 固件直写**、原生 NVIDIA 显卡超频温控、DDR5 阶梯与 `NativeMemBench` |
| **一键重装系统与驱动续传** | 物理剥离 | **内置 10 款精简/原版系统库 + 离线 WinPE + 网卡/NVMe/Wi-Fi 驱动自动续传** |
| **配置共存与双语体验** | 独立 `%LOCALAPPDATA%\SyrgridLite` 目录 · 原生中/英双语界面 | 独立 `%LOCALAPPDATA%\CoreForgeStudio` 目录 · 原生中/英双语界面 · **支持一键导入本机 Lite 游戏规则** |

---

## 核心分配与五档游戏调度

针对 AMD 单/双 CCD 3D V-Cache、移动异构 Zen 5 + Zen 5c、Intel 12–14 代 P+E 与 Core Ultra（含无超线程 Arrow Lake 及 `4P + 4 LP-E` Lunar Lake）构建纯用户态、零游戏注入的核心分配体系。仅调用公开 Windows `CpuSets` 与四维优先级接口，不注入 DLL、不 Hook 渲染管线、不读写游戏内存。

- **`S1 凝锋 2.0`（单主核追焦 · Lite 主打 &amp; Pro）**：升级双 CCD（如 `9950X3D`）自动选用 CCD1 后台隔离、`4C4T` 全核重叠软围栏与 `6C` 低核 `>= 2` LP 后台下限；在 `AlgorithmRevision >= 3` 时解耦整进程 `DisablePriorityBoost`（保持 OS 动态提权与主线程 `+1 AboveNormal` 提权），`>= 5` 大核配 2 条次席副核并启用 `SoftCorridor` 挑战线程豁免。
- **`D2 双擎`（异核热距并驱 · Lite &amp; Pro）**：按物理热距同时锁定主/副双金核并施加防互换迟滞护盾，保留全宽工作池应对重团战网游与多核 3A 开放世界。
- **`X3 穹顶 3.0`（三轨独占全域追焦 · Pro 8核+主力）**：统一 `EvaluateWorkerBudget` 工作池预算评估（严格保留 `>= 6` 个干净物理工作核，双 CCD / `8P+16E` 独立后台核场景将 NoiseSink 上限收紧至 `<= 1` 核），修复降序最强逃生核过滤并排除低功耗 `LP-E` / AMD `Zen 5c` 紧凑核心参与三轨大核预算，显式保护 CS2 与永劫无间并行工作池，兼顾极限均帧与稳健尾帧。
- **`P0 磐阵`（纯物理真核稳 Low 堡垒 · Pro）**：在 `>= 6` 高性能物理核平台上免进 BIOS 为单款游戏构建纯物理真核（`SMT0`）执行域，消除同核超线程兄弟争抢与小核抖动，退出游戏立即恢复系统全线程。
- **`G0 柔光 3.0`（零重叠进程域净化与反作弊首选 · Lite &amp; Pro）**：单 CCD `>= 6` 核默认采用 `C1..N` 游戏域 + `Core 0` 零重叠后台围栏（自动无感迁移旧版柔光规则并关闭浏览器尾核外溢），叠加零侵入金核软引导（遇 ACE 剥离单次静默熔断）与 Vanguard 全生命周期零 `OpenThread`（覆盖《无畏契约》与《英雄联盟》），双 CCD / Intel 大小核自动净化至 3D V-Cache CCD0 / 纯 P 核。

<div align="center">
  <img src="assets/scheduler.png" width="96%" alt="Syrgrid 五档核心调度与游戏规则引擎" />
  <p><sub>Syrgrid 核心调度工作台：五档调度策略、四维优先级回读确认、交互式核心池拓扑与开机自动守护</sub></p>
</div>

> 以下为按处理器拓扑与典型游戏给出的初始选档参考；实际表现受散热与游戏补丁影响，建议结合 Pro 内置 PresentMon A-B-A 工作台与 Windows 默认基线（`off`）实测确认。

| 硬件平台 / 典型游戏 | 初始推荐 | 备选对照 | 关键调度机制与注意事项 |
| :--- | :--- | :--- | :--- |
| **AMD 单 CCD X3D**（`9800X3D` / `7800X3D` / `5800X3D`） | **`X3 穹顶`**（Lite 选 **`D2 双擎`** / **`S1 凝锋`**） | 竞技 FPS 对比 **`P0 磐阵`** | 物理 Core 0 承接 DPC/后台杂务；强反作弊网游切 **`G0 柔光`** 并保持 `ReservedCpuSets` 为空 |
| **AMD 双 CCD X3D**（`9950X3D` / `7950X3D` / `9955HX3D`） | **`X3 穹顶`** / **`P0 磐阵`** | 反作弊网游选 **`G0 柔光`**；Lite 选 **`D2 双擎`** | 自动锁定大缓存 3D V-Cache CCD，后台压至副 CCD 物理隔离或省电休眠 |
| **AMD 异构移动 APU / 6 核平台**（`HX 370` / `9600X`） | **`D2 双擎`** / **`S1 凝锋`** | 强反作弊网游选 **`G0 柔光`** | 识别高 IPC `Zen 5c` 仅剥离末位 1–2 核跑后台，首线程锚定高频 `Zen 5` 防少核饥饿 |
| **Intel 12–14 代 &amp; Core Ultra**（`14900K` / `285K` / `258V`） | **`X3 穹顶`** / **`P0 磐阵`** | Lite 或多核 3A 选 **`D2 双擎`** | 游戏独占 P 核、E 核隔离后台；Core Ultra 100H 避开无 L3 `LP-E`，Lunar Lake 自动扩充 6 线程防饥饿池 |
| **《永劫无间》** | **`P0 磐阵`** / **`X3 穹顶`** | 笔记本 / Lite 选 **`D2 双擎`** | Pro 联动备份型 `boot.config` 线程数匹配、只读资产预热、两段式待机内存护航与 `0.500ms` 时钟 |
| **《三角洲行动》《无畏契约》等强反作弊网游** | **`G0 柔光`** | **`D2 双擎`**（保持 `HardBind=OFF`） | 纯用户态软 `CpuSets`，强制关闭硬亲和掩码与内核保留核，Lite 版可实现 100% 零内核驱动足迹 |

---

## 全方位硬件深度调试

面向硬核极客与超频玩家，Syrgrid Pro 将 CPU、主板固件、显卡与内存的验证闭环整合在同一工作台内：

- **满压六向量自动超频（AMD & Intel）**：提供快速 / 标准 / **满压验收**三档严谨度，编排 `y-cruncher` 六大向量（`BKT`、`BBP`、`SFTv4`、`N63`、`FFTv4`、`VT3`）叠加 **CoreCycler 风格全核变占空比瞬态切核**，捕捉重负载掩盖的低载切核黑屏（WHEA 18/19）与虚频拉伸（Clock Stretching）；支持两阶段 `+FMax` 真高频分核寻优，异常重启自动定位故障物理核并安全回调。
- **免进 BIOS 固件直写与冷启回读验收**：基于 `AMD_ACPI` 原子事务与单槽降级隔离，支持将验收通过的分核 CO、FMax、PPT/TDC/EDC 一键固化进主板固件，并在下次冷启动时自动回读核验是否持久化生效（自动识别华硕 `Ai Tweaker`、微星 `OC`、技嘉 `Tweaker` 等顶层菜单覆盖冲突），内置手动逐核实时精调与「强制覆写全部参数」复位模式；Intel 平台支持白名单 MSR 功耗墙/温度墙与引导式降压（含 IA CEP 吞吐防塌陷校验）。
- **原生 NVIDIA 显卡超频温控与 DDR5 内存基准**：直连系统签名 `nvapi64.dll` + `nvml.dll`（零 `RTCore64`），支持核心/显存频偏（含 GDDR6X/GDDR7 `+1500 MHz` ECC 重传掉帧告警）、V-F 甜点降压锁频、`100%` 锁上限卡向下限功、三模风扇曲线（`>= 85°C` 强制 `100%` 满转）与 45 秒 `StartupGpuGuard` 开机 TDR 熔断；配套桌面 DDR5 SPD/SMN 时序阶梯、HTML 救砖卡与全平台只读 `NativeMemBench` 缓存/内存带宽延迟基准。

<div align="center">
  <img src="assets/cpu-auto-oc.png" width="96%" alt="Syrgrid Pro 满压自动超频与主板 BIOS 直写工作台" />
  <p><sub>CPU 超频与主板 BIOS 固化：三档自动分核寻优、两阶段 FMax/PBO 联动、BIOS 直写能力体检与实时分核精调</sub></p>
</div>

---

## 一键重装精简电竞系统与驱动连续性工作台

重装干净系统不再需要找 U 盘刻录、到处搜镜像，也不用担心装完进桌面没有网卡驱动断网失联（仅 Syrgrid Pro 提供）：

- **内置 10 款精简 / 原版系统下载库**：涵盖千恋 QLWH 23H2 / 26H2、DunOS Win11 / Win10 纯净版、ApexOS Win10 性能版、XOS 11 及微软官方专业版，内置 `SHA-256` 流式校验与断点续传，同时支持直接导入本地 `.iso` / `.wim` / `.esd` 镜像分卷。
- **离线 WinPE + 关键驱动自动续传**：重装前自动扫描并导出本机有线网卡、Wi-Fi、NVMe 存储与芯片组驱动，进入新系统后无缝继承网络与存储驱动环境。
- **物理分区隔离与无损回滚护栏**：自动识别并硬拦截外置 USB 移动磁盘防止误格式化；强制将系统镜像与驱动缓存存放在非目标安全分区；第一阶段预置前自动备份原始配置，支持一键无损撤销回滚。

<div align="center">
  <img src="assets/os-reinstall.png" width="96%" alt="Syrgrid Pro 一键重装精简电竞系统工作台" />
  <p><sub>系统重装与驱动连续性：非目标盘安全缓存隔离、防误格 U 盘护栏、10 款精简/原版系统库与离线驱动续传</sub></p>
</div>

---

## 游戏专调（《三角洲行动》&amp;《CS2》）与可独立核验信任体系

`v1.8.3` 全系支持 **简体中文 / English 全栈实时双语界面**（覆盖 Pro、Lite、系统托盘与单文件安装器，首次启动自动按系统语言适配），全面升级 **智能游戏资产内存预热（PreCache）核心引擎与日常维护安全交互**，同时保留 **主线程独占核「严格纯 `CpuSets` 单核零漂移」** 与 **「游戏专调」双游戏工作台（《三角洲行动》&amp;《CS2》）**（全库受 `1,535` 项 Release 自动化契约与安全回归用例门禁保护：`947` Core + `588` Engine）：

- **智能游戏资产内存预热（PreCache）核心重写与 Pro/Lite 维护体验升级（`v1.8.3`）**：修复《永劫无间》Unity `*_Data\StreamingAssets\` 无扩展名核心资产包漏扫并扩展 `.vpk`（`CS2`）/ `.pck` / `.wad` / `.cas` / `.rpf` 白名单（排除 `webviewsupport`/`cef` 浏览器 `.pak` 噪声）；移除 `FileOptions.SequentialScan` 并改用逐句柄 `SetFileInformationByHandle(FileIoPriorityHintInfo = IoPriorityHintVeryLow)` 仅降磁盘 I/O 而不拉低线程内存优先级，确保预热页以高优先级驻留 Standby List；改为游戏核心资产优先 + GPU 着色器补读（上限 `min(1024 MB, 预算/3)`，自动回填锁定配额）并回显真实 `StandbyDeltaMb` 缓存驻留增量；动态联动已安装游戏（先截断至最多 8 款再扫盘）并修正《无畏契约》嵌套目录命中；新增保护窗内「仅清低优废缓存（保留预热）」严格零升级保障（`allowEscalationToFull: false`）、着色器全量重置二次确认、中性青蓝 Standby 进度条与图例、Defender 目录逐项勾选与顺序无关去重，并修复 Lite 双版本共存横幅与页面标题重叠问题；Fail-Closed 二进制验证确认 Lite 便携包（`72.61 MB`）含 `0` 个 `.sys`、`0` 个 `HardwareWorker` 与 `0` 个 `*PawnIO*` 资源。
- **《CS2》一键 12 项程序专属驱动优化（Pro &amp; Lite）**：严格针对 `cs2.exe` 独立 NVAPI DRS 档案写入 12 项旧版驱动配置（不影响系统全局或其他任何游戏），含 **普通固定刷新屏（垂直同步关）** 与 **G-SYNC 兼容屏（兼容 G-SYNC + 垂直同步开）** 双分支、纹理过滤「高性能 / 性能」切换、驱动低延迟设为关交由游戏内 NVIDIA Reflex 接管，支持 12 项实时回读核验、写前快照回滚、一键还原驱动默认及拓扑感知的 `cs2.exe` 核心调度联动（规则保存成功后再触发热隔离），不额外添加未要求的启动项或游戏配置改动。
- **《三角洲行动》ACE 安全版一键优化 &amp; DLSS 4.5 模型选择（Pro &amp; Lite）**：提供 ACE 安全版系统低延迟预设（`0.500ms` 时钟、窗口化直通、键鼠最短延迟、网卡 TCP 低延迟，严格排除高危系统项；待机内存清理默认关闭按需手动触发）、自动联动纯用户态「柔光 3.0 / 双擎 2.0」核心调度与动态热隔离、静态 `ReservedCpuSets` 冲突一键清零；基于官方 NVAPI DRS（`0x10E41DF3`）直写 5 档 **DLSS 4 / 4.5 模型预设**（`Latest` / `Preset M` / `Preset K` / `Preset L` / `Default`），绝不篡改游戏 `.ini` 或替换 `.dll`，配套 16 项可勾选/可复制竞技画面核对清单。
- **NVIDIA App 两项配套设置融合（Pro &amp; Lite 双游戏页同步）**：在《三角洲行动》与《CS2》页面同步内置 NVIDIA App 两项关键检查（① `设置 → 功能 / 连接智能体和应用 → 关闭「允许 AI 智能体控制 NVIDIA App」`；② `系统 → 性能 → 开启「自动调优」安全扫描`），联动一键关闭 NVIDIA App 自动改画质并支持跨卡实时勾选同步。
- **Syrgrid Lite 独立「核心池 / Core Pool」纯用户态选核页（零内核驱动）**：新增侧栏独立「核心池」页面，按 CCD / 3D V-Cache / P+E 簇可视化展示物理核与单逻辑线程，支持 `全局默认 + 全部规则`、`仅凝锋 / 双擎` 或单款游戏独立选核；保存后直接热同步至已托管的 `flex-rules.json` 规则与运行中游戏，并通过 `GetProcessDefaultCpuSets` 实时回读校验。
- **《永劫无间》全链路低延迟保留在「系统调试」**：原「系统调试」内的永劫无间一键优化与 NVIDIA 3D 永劫档案完整保留，同时面向多款竞技游戏通用生效。
- **社区预设零信任沙箱与零 PII 脱敏导出**：客户端内置 `SYRGC1`（NIST P-256 `ES256`）签名预设沙箱体检，强制执行 `256 KB` / `16` 层解析上限，硬阻断越界危险电压（如 `VSOC > 1300mV`）、高温低转风扇陷阱、`AutoApplyOnStartup=true` 开机自启注入、任意脚本/注册表/路径穿越以及向 Lite 走私硬件超频字段，全程零硬件写入；本机导出分享预设时自动剥离 Windows 用户名路径、邮箱、IP/MAC、Wi-Fi 凭据与授权令牌。
- **多平台兼容矩阵分级与 A-B-A 众测防篡改封签**：自动识别本机 CPU / GPU / 内存标准兼容槽位并诚实标注非 NVIDIA 显卡或焊死 LPDDR5X 的只读降级边界；PresentMon 工作台支持对满足 `A1(off) -> B(调优) -> A2(off)` 且首尾双基线漂移 `<= 5.0%` 的实测会话签发 `ProofSealSha256` 防篡改封签与中英双语零隐私回执卡。
- **更新与镜像下载供应链加固**：应用内更新引入 `SYRGM1` 离线签名清单验签与防降级门禁、全通道强制 64 位 `SHA-256` 校验、绿色便携 `.zip` 解压后可执行文件 Authenticode 签名连续性核验，以及自定义镜像 URL 的 DNS 私网/回环反 SSRF 拦截。
- **公开技术规范与离线验真工具**：
  - [多平台硬件与反作弊兼容矩阵](./docs/HARDWARE-COMPATIBILITY-MATRIX.md)
  - [PresentMon A-B-A 基准 SOP 与 Beta 众测协议](./docs/BENCHMARK-AND-BETA-PROTOCOL.md)
  - [公开安全验证证据、签名手册与商业 IP 边界](./docs/PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md)
  - [安全架构、驱动清单与权限边界说明](./SECURITY-AND-TRUST.md)
  - [独立离线安全与基准封签核验脚本 (`tools/Verify-SyrgridTrust.ps1`)](./tools/Verify-SyrgridTrust.ps1)

---

## 官方下载与离线安全验真

全部正式发行包与统一校验清单 `SHA256SUMS.txt` 均发布于 [GitHub Releases](https://github.com/timexingxin/Syrgrid/releases/tag/v1.8.3)：

| 发行资产 | 文件名 | 大小 | 下载直链（v1.8.3） | SHA-256 校验值 |
| :--- | :--- | :--- | :--- | :--- |
| **Pro 单文件安装包（完整工作台）** | `Syrgrid-Setup-win-x64.exe` | `186.06 MB` | [下载安装包](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/Syrgrid-Setup-win-x64.exe) | `8e1fe07ea7796e24f10f8f3071ed024d64e00bc42e9565232bf103e4314f0e6b` |
| **Pro 绿色免安装版（完整工作台）** | `Syrgrid-Portable-win-x64.zip` | `113.40 MB` | [下载 Pro 绿色版](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/Syrgrid-Portable-win-x64.zip) | `84079a8246088b076131f1eac1c1c07a50607498526f1e4aa8ea911bbb5846da` |
| **Lite 零内核驱动版（大众首选）** | `SyrgridLite-Portable-win-x64.zip` | `72.61 MB` | [下载 Lite 零驱动版](https://github.com/timexingxin/Syrgrid/releases/download/v1.8.3/SyrgridLite-Portable-win-x64.zip) | `7edba5bc19fb7d18228c610ffd72cb3114677fe984d9da04ecaf18f1d78e05bc` |

下载后可在运行前通过 Windows PowerShell 独立校验 `SHA-256`、验证 Lite 压缩包零内核驱动条目并确认本机未注册高危驱动服务：

```powershell
# 1. 使用公开只读脚本一键核对 SHA256SUMS、Lite 零驱动归档条目与本机高危驱动缺席状态
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .

# 2. 或直接使用系统内置命令核对文件哈希与高危驱动服务
Get-FileHash -Algorithm SHA256 .\Syrgrid-Setup-win-x64.exe, .\Syrgrid-Portable-win-x64.zip, .\SyrgridLite-Portable-win-x64.zip -ErrorAction SilentlyContinue
Get-Service -Name "WinRing0_1_2_0", "RTCore64" -ErrorAction SilentlyContinue
```

> **工程边界与硬件免责提示**：`0.500ms` 系统时钟粒度调整的是 Windows 内核周期时钟与线程唤醒粒度，不等同于端到端外设输入延迟；CPU 负压/提频、显卡超频与 DDR5 时序调校受个体硅片体质、主板供电与散热条件影响，写入主板固件或重装系统前请确认重要数据已备份并知晓主板 `Clear CMOS` 恢复方式。
