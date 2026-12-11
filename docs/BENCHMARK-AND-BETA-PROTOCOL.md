<p><kbd><a href="../README.md">← 返回主页</a></kbd> &nbsp; <strong>简体中文</strong> · <a href="./BENCHMARK-AND-BETA-PROTOCOL.en.md">English</a></p>

# Syrgrid (v1.7.1) 可复现多平台游戏基准测试 SOP 与 Beta 众测招募协议

本文档为硬件评测媒体、独立安全/性能审计人员与社区 Beta 众测玩家提供**标准化、可第三方复核、零个人隐私（Zero-PII）**的游戏性能基准测试标准作业程序（SOP）及众测提交流程。

关联文档：
- 项目总览主页：[../README.md](../README.md)（English: [../README.en.md](../README.en.md)）
- 多平台硬件与反作弊兼容性矩阵：[./HARDWARE-COMPATIBILITY-MATRIX.md](./HARDWARE-COMPATIBILITY-MATRIX.md)
- 安全架构与权限透明说明：[../SECURITY-AND-TRUST.md](../SECURITY-AND-TRUST.md)
- 公开核验清单、代码签名与商业 IP 边界：[./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md](./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md)

---

## 1. 基准测试诚实性红线（禁止孤立截图与伪造数据）

任何核心调度或系统优化工具若仅展示“单次最高帧截图”或“先跑默频冷机、后跑优化热机（或反之）”的单向数据，均无法排除**显卡/CPU 热降频、着色器首次编译卡顿、战局人数波动与随机误差**。Syrgrid 所有官方与社区公开基准数据必须严格遵守以下四条红线：

1. **严禁单向测试，强制执行 A-B-A 三明治顺序**：必须按 **`A1（Windows 默认 off） -> B（Syrgrid 目标模式） -> A2（回到 Windows 默认 off）`** 顺序在同一会话中连续采集，用首尾两次 `off` 基线夹心验证机器未发生热衰减或场景漂移。
2. **严禁混入预览模拟数据**：所有采样原始 CSV 与伴生 `<capture>.meta.json` 中 `isPreviewSimulated` 必须为 `false`（内置 `PresentMonReportBuilder` 一旦检测到预览模拟标记，会自动在报告顶部打上“包含预览模拟数据”警告水印，社区校验门槛直接拒收）。
3. **严禁污染 Windows 默认基线（`off`）**：采集 `off` 基线时，对应游戏调度规则必须关闭，**用户态「动态核心热隔离」必须为关闭状态**（`hotIsolationEnabled: false`），且除专门测试内核隔离对照组的实验外 `ReservedCpuSets`（`bootReservedLps`）应保持为空。
4. **严禁虚构未实测平台数据**：尚未收齐有效 A-B-A 原始 CSV 证明包的硬件平台，在公开文档中一律如实标注为 **`OPEN — 待实机众测采集`**，绝不用估算值填充。

---

## 2. 严格 A-B-A 基准测试执行协议

### 2.1 测前环境锁定清单
- **画质与帧率上限锁定**：关闭垂直同步（V-Sync）、关闭游戏内与驱动层帧率上限（FPS Cap）、关闭动态分辨率缩放；DLSS / FSR / XeSS 档位在 A-B-A 全程保持严格一致；**帧生成（DLSS FG / FSR FG）建议关闭**以测量真实引擎渲染与调度帧时间（若开启帧生成，必须在场景备注中显式标注 `FG=ON`，不得与原生帧数据混排对比）。
- **着色器与地图预热**：正式录制第 1 轮前，必须先在目标测试地图完整跑完 **1 轮不计分的预热路线**，排除首次加载纹理与 PSO 着色器编译造成的偶发长帧。
- **后台负载一致性（双赛道可选）**：
  - **Track-Clean（纯净基准赛道）**：关闭无关浏览器、下载器、RGB 灯控动态特效与第三方调度软件（如 Process Lasso，内置环境快照会自动检测 `externalSchedulerDetected`）。
  - **Track-Multitask（实战多任务赛道）**：固定开启标准化后台负载（如 OBS `1080p60` 本地录制或浏览器固定本地循环视频 + 语音客户端），在 `A1 / B / A2` 全程保持后台负载恒定不变，用于检验异构核心/双 CCD 后台噪音隔离收益。

### 2.2 标准采集轮次与基线漂移门禁
| 阶段 | 模式标签（`ModeTag`） | 最低轮次与单轮时长 | 判定门禁与复测规则 |
|---|---|---|---|
| **Phase A1（前置基线）** | `off`（Windows 默认调度） | **>= 3 轮**（或夹心前 2 轮 + 后 1–2 轮合计 >= 3 轮），单轮有效采集 **>= 30 秒**（推荐 **60 秒**，延迟启动 `5 秒`） | 记录初始热平衡下的系统原生帧时间分布。 |
| **Phase B（待测策略）** | `gentle` / `v7` / `v8` / `v9` / `v10` | **>= 3 轮**，单轮有效采集 **>= 30 秒**（推荐 **60 秒**，与基线严格等长） | 切换策略后等待 `10–15 秒` 让线程收敛稳定再开始计时采集；若对比多个档位，可排为 `A1 -> B1 -> B2 -> A2`。 |
| **Phase A2（后置闭合基线）** | `off`（切回 Windows 默认调度） | **>= 1–3 轮**（推荐首 2 轮 + 尾 2 轮 `off`，单轮与 A1 等长） | **基线漂移硬门禁**：首尾 `off` 基线的 `Avg FPS` 极差漂移必须 **`<= 5.0%`**（社区众测准入门槛）；实验室严苛级报告由 `PresentMonReportBuilder` 按 **`Avg FPS` 极差 `<= 3.0%`、`1% Low` 极差 `<= 6.0%`** 自动执行漂移审计。若漂移超标，说明笔记本/机箱发生热积聚降频或场景不一致，整组数据作废，待风扇散热平衡后重测。 |

---

## 3. 七大代表性游戏标准化复现场景规范

为保证不同玩家与评测室的数据具备横向可比性，请在对应游戏中采用以下固定路线或确定性回放场景（严禁使用战局人数随机变化的真人匹配对局直接做 A-B-A 对比）：

| 游戏名称 | 目标进程名（`ExeName`） | 反作弊与约束 | 推荐对比档位 | 标准化可复现测试场景（`>= 30–60s × 3`） |
|---|---|---|---|---|
| **Counter-Strike 2 (CS2)** | `cs2.exe` | VAC | `V8`（双擎）/ `V9`（穹顶）/ `V10`（磐阵，Pro >=6 大核） | **确定性 Demo 回放或创意工坊基准图**：使用本地录制的 5v5 烟闪交火 `.dem` 录像（控制台 `playdemo <name>`，跳过前 15 秒加载后固定采集同一 `60s` 时间轴窗口）或 CS2 FPS Benchmark 固定镜头脚本；启动项不改线程数，锁定画质预设。 |
| **永劫无间 (Naraka: Bladepoint)** | `NarakaBladepoint.exe` | NEAC（`HardBind=OFF`） | 台式机 >=6 大核：`V10` / `V9`<br>笔记本 / Lite：`V8` / `V7` | **聚窟州自由练习岛 / 自定义单人演练房固定路线**：锁定 DX12、关闭帧生成，从出生点沿固定钩锁跳跃 + 3 名 AI 靶机连续振刀/奥义特效路线循环采集 `60s × 3`；若同时测试 `boot.config`，须拆分为 `off` vs `仅调度` vs `调度 + boot.config` 三组独立记录。 |
| **三角洲行动 (Delta Force)** | `DeltaForceClient-Win64-Shipping.exe`（含 `_BE.exe`） | ACE（国服）/ BattlEye（国际服）<br>**强制 `HardBind=OFF`、`ReservedCpuSets=OFF`** | **`Gentle 2.0`（柔光）**（首选 Syrgrid Lite 或 Pro 柔光档） | **靶场 / 全面战场离线演练固定动线**：完成着色器预编译后，在靶场满靶位连续开镜射击 + 投掷烟雾弹折返跑动固定 `45–60s` 路线，每档连测 `3` 轮。 |
| **无畏契约 (VALORANT)** | `VALORANT-Win64-Shipping.exe` | Riot Vanguard<br>**强制 `HardBind=OFF`、`ReservedCpuSets=OFF`** | **`Gentle 2.0`（柔光）**（推荐 Syrgrid Lite 零驱动版） | **训练场（The Range）固定技能压测序列**：开启“练习机器人（Practice Bots）”，释放冰墙 + 3 颗烟雾弹后沿固定横移急停射击路线持续 `45s × 3`；保持“原始输入缓冲（RawInputBuffer）”开关前后完全一致。 |
| **英雄联盟 (League of Legends)** | `League of Legends.exe` | ACE（国服）/ Vanguard（全球服）<br>**强制 `HardBind=OFF`、`ReservedCpuSets=OFF`** | **`Gentle 2.0`（柔光）** 或软 `CpuSets` 下的 `V7`（凝锋） | **客户端 `.rofl` 录像 `1.0x` 后期大龙团战回放**：选取一场 25 分钟后 5v5 满技能龙坑团战录像，锁定视角跟随同一英雄，精确掐取同一游戏内时间戳（例如 `26:10–26:55` 共 `45s`），解除帧率上限，重复回放采集 `3` 轮。 |
| **赛博朋克 2077 (Cyberpunk 2077)** | `Cyberpunk2077.exe` | 无内核反作弊（检验异构多核/双 CCD 吞吐与尾帧） | `V8` / `V9` / `V10` | **游戏内置基准测试（Built-in Benchmark）**：全程自动运镜约 `64s`，建议采用对 CPU 调度敏感的 `1080p` 或 `1440p` + **人群密度：高（Crowd Density: High）**，关闭帧生成，每种模式连续运行 `3` 次内置基准并采集有效运镜段。 |
| **黑神话：悟空 (Black Myth: Wukong)** | `b1-Win64-Shipping.exe` | 无竞技反作弊（UE5 Lumen/Nanite 高并发流式加载代表） | `V8` / `V9` / `Gentle 2.0` + 两段式低优先级 Standby 护航 | **官方性能测试工具 / 固定土地庙跑图路线**：使用官方内置基准固定运镜（`>= 60s × 3`）或黑风山固定溪流跑图路线；测试核心调度延迟时建议关闭帧生成（或明确标注 `FG=OFF/ON`）。 |

---

## 4. 强制披露指标口径与防篡改哈希清单

通过 Syrgrid 内置 PresentMon 工作台（或手动放置官方 PresentMon 至 `engines\` 目录）完成采集并点击导出后，系统会自动生成**原始 `.csv` + 伴生 `<capture>.meta.json` + 聚合报告 `report.md` / `report.json`**。所有有效报告必须完整包含以下指标（严禁裁剪不利指标）：

| 指标分类 | 必报字段 | 计算口径与工程意义 |
|---|---|---|
| **吞吐与双口径尾帧** | `Avg FPS`（中位数 / 均值 / 标准差 / `CV%`）<br>`1% Low (P99)` = `1000 / P99FrameTimeMs`<br>`1% Low Avg`（最慢 1% 帧均值折算 FPS）<br>`0.1% Low (P99.9)` = `1000 / P999FrameTimeMs` | **双口径并列披露**：`P99 / P99.9` 分位点反映稳定尾帧边界，最慢 `1%` 均值反映极端长卡顿拖尾严重度，同时公开可有效避免“单帧抖动掩盖”或“口径挑选”。 |
| **帧时间分布与顿卡计数** | `P95 / P99 / P99.9 FrameTime (ms)`<br>`FrameTimeStdDevMs`（帧时间标准差）<br>`Stutter >25ms`、`>50ms`、`>2x Avg` 帧计数 | 直接量化玩家体感可察觉的微卡顿（`>25ms`）与硬顿卡（`>50ms`）次数变化，以及 `Hardware: Independent Flip` 独立翻转呈现占比。 |
| **Syrgrid 自身资源开销** | `CoreForgeHostAvgCpuPct` / `PeakCpuPct` & `AvgWorkingSetMb`<br>`CoreForgeWorkerAvgCpuPct` / `AvgWorkingSetMb`（Lite 为 `0`）<br>`CoreForgeTotalAvgCpuPct` & `SystemAvgAvailableRamMb` | 透明证明调度器自身未吃掉可观 CPU 算力或内存（典型全屏游戏期宿主总 CPU 开销应远低于 `0.5%`）。 |
| **环境快照与原始 CSV 指纹** | CPU 拓扑（物理核/逻辑核/CCD/X3D/Hybrid）、GPU 与驱动版本、内存摘要、OS Build、时钟粒度、`HAGS / GameMode / VBS / HVCI` 状态、每个原始 `.csv` 的 **64 位 SHA-256** | 确保任何第三方复核者均可校验 `report.json` 中的统计值确实由未篡改的原始 PresentMon `.csv` 逐帧计算得出。 |

第三方复核者与众测管理员可直接使用独立公开核验脚本 [`../tools/Verify-SyrgridTrust.ps1`](../tools/Verify-SyrgridTrust.ps1) 一键重算 `.proof.json` 的 `ProofSealSha256` 防篡改封签、核验 A1-B-A2 双基线漂移 `<= 5.0%`（`VerifiedReproducible`）并比对磁盘上每份原始 PresentMon `.csv` 的真实 SHA-256，或用以下单行命令手动核对：

```powershell
# 方式 A（推荐）：调用独立只读核验脚本完成 ProofSealSha256 封签重算、A-B-A 漂移门禁与原始 CSV SHA-256 全链路校验
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 `
    -BenchmarkProofJson .\capture.proof.json `
    -CsvPaths .\captures\

# 方式 B：手动核对提交包内所有原始 PresentMon CSV 的真实 SHA-256 是否与 report.json / *.meta.json 完全一致
Get-ChildItem -Filter "*.csv" | ForEach-Object {
    $h = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    "{0}  {1}" -f $h, $_.Name
}
```

---

## 5. 多平台 Beta 众测招募槽位表与安全回滚规范

### 5.1 硬件平台众测招募槽位矩阵（v1.7.1 首批开放）

目前实验室已完成 `AMD Ryzen 7 9800X3D` 单 CCD X3D 参考管线与 `1,350+` 全拓扑自动化契约测试。为构建覆盖全阵营桌面与笔记本的公开实测数据库，现面向真实玩家开放以下 **10 类标准化硬件众测槽位**（每个槽位目标征集 `>= 3` 台不同主板/散热条件独立机器的完整 A-B-A 原始 CSV 包）：

| 槽位编号 | 目标硬件平台类别 | 代表处理器 / 机身形态 | 推荐测试版本与重点验证项 | 当前公开数据状态 |
|---|---|---|---|---|
| `BETA-CPU-01` | AMD 单 CCD X3D 台式机 | `9800X3D` / `7800X3D` / `5800X3D` | Pro & Lite：`Gentle 2.0`（反作弊网游）与 `V9 / V10`（CS2 / 永劫无间 / 2077）尾帧对比 | 实验室 `9800X3D` 参考管线已就绪；开放社区多机复核 |
| `BETA-CPU-02` | AMD 双 CCD X3D 台式机 | `9950X3D` / `7950X3D` / `9900X3D` | Pro & Lite：跨 CCD 收敛、`LowPower` vs `Isolation` 后台模式在直播/录制双负载下的 `1% Low` | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-03` | AMD 双 CCD X3D 旗舰游戏本 | `Ryzen 9 9955HX3D` / `7945HX3D` | Pro & Lite：移动端功耗受限场景下 `LowPower` 副 CCD 休眠对帧稳定性与机身温度的影响 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-04` | AMD Zen 4 / Zen 5 非 X3D | `9700X / 9600X / 9950X` / `8845HS` | Lite & Pro：6 核/8 核/16 核非大缓存机型 Core 0 后台剥离与两段式 Standby 净空收益 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-05` | AMD 异构 Zen 5 + Zen 5c APU | `Ryzen AI 9 HX 370` / `AI 7 350` | Lite & Pro：验证仅剥离 `1–2` 颗 `Zen 5c` 保留高 IPC 混合游戏池在 3A 与网游中的防饥饿表现 + `NativeMemBench` | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-06` | Intel 12/13/14 代 P+E 台式机 | `i9-14900K / 13900K`、`i7-14700K`、`i5-13600K` | Pro & Lite：纯 P 核游戏池 + E 核后台隔离、`V10` 免进 BIOS 纯 P 核 `SMT0` 阵列对比 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-07` | Intel 13/14 代 HX/H 游戏本 | `i9-14900HX / 13900HX`、`i7-13700H`、`i5-13500H` | Pro & Lite：移动散热墙下 E 核吃掉后台录制/浏览器负载后的 `0.1% Low` 顿卡改善 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-08` | Intel Core Ultra 100H 三层异构本 | `Core Ultra 9 185H` / `Ultra 7 155H` | Lite & Pro：验证 `P + E + SoC LP-E` 三层分级与阻止线程落入无 L3 `LP-E` 岛核的实机帧时间 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-09` | Intel Core Ultra 200S / 200HX (Arrow Lake) | `Core Ultra 9 285K` / `Ultra 7 265K` / `275HX` | Pro & Lite：无超线程（HT-less）P+E 架构下 `V8 / V9` 双首核热距排布与 CUDIMM 内存测速 | **`OPEN` — 公开招募实机 A-B-A 样本** |
| `BETA-CPU-10` | Intel Core Ultra 200V (Lunar Lake) | `Core Ultra 7 258V` / `Ultra 9 288V`（轻薄本/掌机） | **Syrgrid Lite** 首选：验证 `4P + 4 LP-E` 自动吸收 2 颗较强 E 核扩充至 6 线程游戏池的防饥饿效果 | **`OPEN` — 公开招募实机 A-B-A 样本** |

### 5.2 Beta 测试员安全准入与一键回滚检查单（必读）

参与众测前，请逐项确认以下安全保护机制处于激活状态，确保任何测试配置均可在 **10 秒内无损回滚至测试前状态**：

- [ ] **1. 校验发行包哈希并优先按需选版**：纯测试游戏核心调度、时钟粒度或反作弊网游兼容性的玩家，可直接下载零驱动免提权绿色包 **`SyrgridLite-Portable-win-x64.zip`**；测试显卡原生超频、PresentMon 内置自动化采集或 CPU/DDR5 调优的高级玩家使用 **`Syrgrid Pro`**，下载后先运行 `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Verify-SyrgridTrust.ps1 -ArtifactsDir .\artifacts`（或 `Get-FileHash -Algorithm SHA256`）核对官方 `SHA256SUMS.txt` 与零驱动清单（推荐档位可对照 [`./HARDWARE-COMPATIBILITY-MATRIX.md`](./HARDWARE-COMPATIBILITY-MATRIX.md) 查询）。
- [ ] **2. 创建测前基准快照并演练一键回滚**：进入「系统调优 / 快照中心」，手动创建一份命名为 `Pre-Beta-Baseline` 的全量快照（落盘于 `%LOCALAPPDATA%\CoreForgeStudio\snapshots\` 或 `%LOCALAPPDATA%\SyrgridLite\snapshots\`），确认随时可点击「一键回滚」还原注册表与 IFEO 项。
- [ ] **3. 摸底阶段严禁勾选“开机自动应用超频”**：测试 GPU 频偏/降压锁频或 CPU 负压（CO / Undervolt）时，**先做手动即时生效测试，保持开机自动下发为关闭状态**。即使后续启用开机守护，Syrgrid Pro 亦内置 **`StartupGpuGuard` 与 `StartupCpuGuard` 双 45 秒开机崩溃/掉驱动（TDR）观察窗熔断器**（`gpu-applying.sentinel` / `cpu-applying.sentinel`）：若 45 秒内发生黑屏硬重启或 `nvlddmkm` 掉驱动事件（Event ID `4101 / 14 / 153`），下次开机将自动熔断并恢复默频与 VBIOS 自动风扇，切勿人为删除 `.sentinel` 保护文件。
- [ ] **4. 内存进阶测试（仅台式机 DDR5 极客）前置救砖准备**：笔记本焊死 LPDDR5X / DDR4 仅运行零风险只读 `NativeMemBench`；台式机测试 DDR5 时序阶梯前，务必先导出并手机拍照保存本地 `rescue-card-*.html` 救砖卡，确认已知晓主板物理 `Clear CMOS` 按钮或跳线位置。
- [ ] **5. 测毕恢复默认状态验证**：完成 A-B-A 采集后，可将游戏规则切回关闭（或删除规则）、关闭动态热隔离、在显卡工作台点击「恢复出厂默认（Slot 0）」并退出软件，确认风扇自动交还 VBIOS、计划任务与系统状态干净无残留。

---

## 6. 零隐私（Zero-PII）脱敏提交模板与自检脚本

### 6.1 严禁上传的个人隐私（PII）范围
Syrgrid 导出的 `PresentMon` 报告默认仅记录硬件型号与帧统计，但测试员在整理压缩包或填写备注时，**严禁附带以下任何信息**：
- Windows 登录用户名或含真实姓名的绝对路径（如 `C:\Users\ZhangSan\...`）；
- 计算机主机名（Hostname）、局域网/公网 IP 地址、网卡 MAC 地址；
- 主板 / 显卡 / 硬盘硬件序列号（Serial Number / UUID）；
- 本地授权令牌（License Token）、游戏账号 ID 或聊天截图。

打包上传前，请在待提交的文件夹内运行以下 PowerShell 自检命令，确认输出为空（零隐私路径残留）：

```powershell
# 扫描待提交的 .md / .json / .csv 文件中是否意外含有 Windows 用户目录、令牌或序列号字段（输出应为空）
Select-String -Path .\*.md, .\*.json, .\*.csv -Pattern 'C:\\Users\\|Bearer\s+|licenseToken|SerialNumber' -CaseSensitive:$false
```

### 6.2 标准化脱敏众测提交模板（复制填写）

提交众测数据包时，请将同一组 A-B-A 采集的 **`原始 *.csv` + `*.meta.json` + `report.json` + `report.md`** 打包为 `.zip`，并附上以下脱敏摘要单：

```markdown
### Syrgrid v1.7.1 社区 Beta A-B-A 基准提交单（Zero-PII）

- **对应招募槽位**：`BETA-CPU-XX`（例如 `BETA-CPU-02`）
- **测试发行版与版本号**：`Syrgrid Pro v1.7.1` / `Syrgrid Lite v1.7.1`
- **测试赛道**：`Track-Clean（纯净桌面）` / `Track-Multitask（固定后台：如 OBS 1080p60 本地录制）`

#### 1. 硬件与系统环境快照
- **CPU 型号与运行状态**：（例如 `AMD Ryzen 9 9950X3D`，BIOS 默认 EXPO / 或注明 PBO CO 设置）
- **主板芯片组与 BIOS 版本**：（例如 `X870E / AGESA 1.2.0.3a`）
- **内存规格**：（例如 `32GB (2x16GB) DDR5-6000 CL30` 或 `32GB 板载 LPDDR5X-8533`）
- **显卡与驱动版本**：（例如 `NVIDIA GeForce RTX 4080 Super / Game Ready 576.xx`）
- **Windows 版本与内核开关**：（例如 `Win11 24H2 Build 26100 | HAGS=ON | GameMode=ON | VBS/HVCI=OFF | Timer=0.5ms`）

#### 2. 游戏与 A-B-A 场景记录
- **游戏与进程名**：（例如 `Counter-Strike 2 / cs2.exe`）
- **画质 / 分辨率 / 帧生成状态**：（例如 `1920x1080 低预设 | V-Sync=OFF | FPS Cap=OFF | FG=OFF`）
- **复现场景描述**：（例如 `本地 5v5 录像回放 01:30–02:30 固定 60s 窗口，预热 1 轮后执行 offx2 -> v8x3 -> offx2`）
- **A1 vs A2 基线 Avg FPS 漂移率**：`X.XX%`（须 `<= 5.0%`）

#### 3. 聚合结果与开销摘要（直接取自 report.md）
| 模式 (`ModeTag`) | 轮次 | Avg FPS (中位数) | 1% Low P99 (FPS) | 1% Low Avg (FPS) | 0.1% Low P99.9 (FPS) | >25ms 顿卡均值 | Syrgrid 总 CPU% / 内存 MB |
|---|---|---|---|---|---|---|---|
| `off` (A1+A2 基线) | 4 | — | — | — | — | — | — |
| `<对比档位如 v8/gentle>` | 3 | — (`+X.X%`) | — (`+X.X%`) | — (`+X.X%`) | — (`+X.X%`) | — | — |

#### 4. 原始 PresentMon CSV SHA-256 校验清单
- `<file_off_1.csv>` : `<64位小写sha256>`
- `<file_mode_1.csv>`: `<64位小写sha256>`
- `<file_mode_2.csv>`: `<64位小写sha256>`
- `<file_mode_3.csv>`: `<64位小写sha256>`
- `<file_off_2.csv>` : `<64位小写sha256>`

#### 5. 反作弊兼容与异常观察反馈
- **是否出现反作弊弹窗、掉驱动（TDR）或回滚异常**：`无 / 如有请详述复现步骤`
```
