<div align="center">
  <img src="assets/logo.png" width="116" alt="Syrgrid Logo" />
  <h1>Syrgrid</h1>
  <p><strong>把繁琐的装机、超频与调优，做成一套可验证的桌面性能工作台</strong></p>
  <p>
    一键重装精简电竞系统 · 满压自动超频与免进 BIOS 直写 · FlexCore 五档核心调度 · 原生显卡超频温控 · 零驱动 Lite 轻量版
  </p>
  <p>
    <code>v1.6.0</code> ·
    <code>Windows 10 / 11 x64</code> ·
    <code>AMD &amp; Intel · 台式机 / 笔记本</code> ·
    <code>零 WinRing0 · 零 RTCore64</code> ·
    <code>Pro (PawnIO) / Lite (零驱动)</code>
  </p>
  <p>
    <a href="https://github.com/timexingxin/Syrgrid/releases/tag/v1.6.0"><strong>下载 v1.6.0</strong></a> ·
    <a href="#核心能力一览">核心能力</a> ·
    <a href="#pro-与-lite-双版本选择">Pro 与 Lite 怎么选</a> ·
    <a href="#flexcore-五档核心调度与游戏优化">核心调度选档参考</a> ·
    <a href="#安全架构与文件校验">安全与 SHA-256 校验</a>
  </p>
</div>

<br />

<div align="center">
  <img src="assets/overview.png" width="96%" alt="Syrgrid Pro 硬件总览与防坑体检" />
  <p><sub>Syrgrid Pro 硬件总览：整机硬件档案、一键赛博防坑体检、360Hz 刷新率直切与分核实时频率/负压监测</sub></p>
</div>

---

## 为什么做 Syrgrid

调一台真正跟手的 Windows 游戏主机，往往要在五六个工具之间来回折腾：找纯净镜像重装系统、担心重装完没网卡驱动、进 BIOS 一遍遍试负压、用脚本烤机、手动设进程亲和、再找小飞机调显卡。

**Syrgrid 把这条链路收进一个原生桌面工作台**，并且坚持三条底线：

- **拒绝玄学，用实测说话**：自动超频给满六算法压测与全核瞬态切核；核心调度内置 PresentMon 帧时间采集与 A-B-A 对比，收益看得见。
- **拒绝黑盒高危驱动**：绝不捆绑高危 `WinRing0` 或 `RTCore64`。Pro 版采用现代白名单驱动 `PawnIO` 与系统原厂 `nvapi64.dll`；Lite 版物理零驱动、免 UAC 直接运行。
- **每一步都可回退**：改 BIOS、改系统项、改调度前自动拍下原值快照；超频异常重启自动定位故障物理核并安全回调。

---

## 核心能力一览

### 1. 满压自动超频 + 免进 BIOS 硬件直写（AMD & Intel）

告别“轻压虚稳、进游戏黑屏”，也告别反复进主板 BIOS 手抄参数的麻烦。

- **满压多维压测引擎**：提供快速 / 标准 / **满压验收**三档严谨度，编排 `y-cruncher` 六大负载向量（`BKT`、`BBP`、`SFTv4`、`N63`、`FFTv4`、`VT3`）叠加 **CoreCycler 风格全核变占空比瞬态切核**，连带捕捉重负载掩盖的低载切核黑屏（WHEA 18/19）与虚频拉伸（Clock Stretching）。
- **两阶段 `+FMax` 真高频寻优**：请求正向加速频偏（`+100 / +150 / +200 MHz`）且主板开机受 AGESA 钳位时，先以 `CO = 0` 安全写入频偏与可选 PBO 功耗墙至 BIOS，引导重启并在**真实高频下**完成逐核负压寻优，杜绝“低频测通、高频蓝屏”。
- **一键自动写入主板 BIOS 与重启回读验收**：基于 `AMD_ACPI` 原子事务与单槽隔离降级机制，支持验收通过后自动或一键将分核 CO、FMax、PPT/TDC/EDC 固化进主板固件，并在下次冷启动时自动回读核验是否持久化生效（同时识别华硕 `Ai Tweaker`、微星 `OC`、技嘉 `Tweaker` 等顶层菜单优先级覆盖冲突）。
- **手动精调与强制覆写**：支持手动逐核调节、实时下发 SMU 并直接写入 BIOS，内置「强制覆写全部参数」模式，解决此前已在 BIOS 写入过参数导致无法修改或无法复位 Auto 的痛点；同步内置 **Intel 引导式自动降压（含 IA CEP 吞吐防塌陷）**、**原生 NVIDIA 显卡超频/V-F 锁频/风扇曲线**与 **DDR5 时序分析调校**。

<div align="center">
  <img src="assets/cpu-auto-oc.png" width="96%" alt="Syrgrid 满压自动超频与主板 BIOS 直写工作台" />
  <p><sub>CPU 超频与 BIOS 固化：三档自动分核寻优、自定义 FMax/PBO 联动、主板 BIOS 直写能力体检与实时分核精调</sub></p>
</div>

---

### 2. FlexCore 五档核心调度与电竞低延迟优化

针对现代异构大核、AMD 双 CCD / 3D V-Cache 以及内核级反作弊网游，打造纯用户态、零游戏注入的精细化调度体系。

- **五档架构按需匹配**：
  - **穹顶 · 全域追焦（V9 2.0）**：热距双金核 + 三轨 RHI 渲染自适应 + 加载噪声下沉 + 零全局 Boost 锁死，兼顾高平均帧与稳健 1% / 0.1% Low。
  - **双擎 · 异核并驱**：热距双金核 + 主副互换护盾 + 全宽工作池，适合多核 3A 与重团战网游。
  - **柔光 2.0（反作弊友好）**：单 CCD 零拆核 + Core 0 非对称后台围栏 + ACE/Vanguard 零侵入软引导，专为《三角洲行动》《无畏契约》等强反作弊网游设计。
  - **凝锋 / 磐阵**：面向 4–6 核单核网游或极致纯物理真核去超线程对照。
- **免重启动态热隔离 + 永劫无间一键竞技优化**：游戏启动瞬间自动隔离无关后台进程并拉起高优调度，退出立即无痕复原；集成 0.500ms 高精度时钟、键盘最短重复延迟、`boot.config` 线程精准匹配、游戏资产只读预热、待机内存护航与画面直通自愈。
- **内置 PresentMon 帧时间基准**：支持一键暂挂规则录制纯净 Windows 基线，同屏横向对比 Avg FPS、1% Low（P99）、0.1% Low 与呈现模式（独立翻转 vs DWM 合成）。

<div align="center">
  <img src="assets/scheduler.png" width="96%" alt="FlexCore 五档核心调度与游戏规则引擎" />
  <p><sub>FlexCore 核心调度：五档调度策略、四维优先级回读确认、交互式核心池拓扑与开机自动守护</sub></p>
</div>

---

### 3. 一键重装精简电竞系统与驱动连续性工作台

重装一次干净的电竞系统，不再需要自己找 U 盘刻录、满世界搜镜像，也不用担心装完进桌面断网找不到驱动。

- **内置 10 款精选系统下载库**：涵盖千恋 QLWH 23H2 / 26H2、DunOS Win11 / Win10 纯净版、ApexOS Win10 极致性能版、XOS 11 及微软官方专业版，预置 `SHA-256` 校验，也支持直接导入本地 `.iso` / `.wim` / `.esd` 镜像分卷。
- **离线 WinPE + 关键驱动自动续传**：重装前自动扫描并备份本机网卡、Wi-Fi、NVMe 存储与芯片组驱动，重装进新系统后无缝继承网络与存储环境，告别“装完系统上不了网”。
- **多层防误操安全护栏**：自动识别并拦截 USB 移动盘防止误格式化；强制将系统镜像与驱动缓存隔离在非目标安全分区；支持无人值守预置一键配置与无损撤销回滚。

<div align="center">
  <img src="assets/os-reinstall.png" width="96%" alt="Syrgrid 一键重装精简电竞系统工作台" />
  <p><sub>系统重装与驱动连续性：直接选盘与安全缓存隔离、防误格 U 盘护栏、10 款精简/原版系统库与离线驱动续传</sub></p>
</div>

---

## Pro 与 Lite 双版本选择

Syrgrid 提供同源构建的双版本，均在同一官方 Release 发布，核心调度与游戏优化体验保持一致，按你的使用深度按需选择：

<div align="center">
  <img src="assets/lite-home.png" width="92%" alt="Syrgrid Lite 零内核驱动轻量版首页" />
  <p><sub>Syrgrid Lite 轻量版：零内核驱动、免 UAC 启动、开玩前 4 项快速自检与极简游戏守护界面</sub></p>
</div>

| 能力维度 | **Syrgrid Lite（零驱动轻量版）** | **Syrgrid Pro（完整旗舰工作台）** |
| :--- | :--- | :--- |
| **适合人群** | 只想稳帧优化、注重反作弊纯净度的网游玩家 | 需要装机、超频、深度调校与实测对比的硬核玩家 |
| **内核驱动与权限** | **物理零内核驱动**，标准用户免 UAC 直接运行 | 现代安全驱动 `PawnIO` + 原厂 `nvapi64.dll`（零 WinRing0） |
| **游戏核心调度** | Steam / Epic / Riot / WeGame 自动扫游 + 核心调度守护 + 免重启热隔离 | 完整五档调度（柔光 2.0 / 凝锋 / 双擎 / 穹顶 2.0 / 磐阵）+ 交互核心池 + PresentMon 实测 |
| **竞技低延迟优化** | 永劫/竞技一键优化、0.5ms 时钟、内存待机清理、资产预热、原值快照回滚 | 全部 Lite 优化项 + 底层系统调试精细矩阵 |
| **CPU / GPU / 内存超频** | 物理剥离（极简零打扰） | **满压自动超频 + 免进 BIOS 写入**、手动分核调校、原生 NVIDIA 显卡超频、DDR5 调优 |
| **一键重装电竞系统** | 物理剥离 | **10 款精简/原版系统库 + 离线 WinPE + 驱动连续性续传** |

---

## FlexCore 五档核心调度与游戏优化

> 以下为按 CPU 拓扑与游戏引擎给出的初始推荐，实际最优档位建议结合 Pro 内置 PresentMon 对比 Windows 默认基线后确认。

| 硬件平台 / 典型游戏 | 初始推荐 | 备选对照 | 关键说明 |
| :--- | :--- | :--- | :--- |
| **AMD 单 CCD X3D**（`9800X3D` / `7800X3D`） | **穹顶 2.0** | 竞技 FPS 对比 **磐阵**；3A 对比 **双擎** | Core 0 承接后台；反作弊网游建议清空静态 `ReservedCpuSets` |
| **AMD 双 CCD X3D**（`9950X3D` / `9955HX3D`） | **穹顶 2.0** / **磐阵** | 《三角洲行动》选 **柔光 2.0** / **双擎** | 自动收敛至 3D V-Cache CCD，CCD1 承接后台 |
| **AMD 异构移动 APU / 6 核平台** | **双擎** / **凝锋** | 温和直通选 **柔光 2.0** | 避免强绑首核，保留宽工作池应对移动功耗墙 |
| **Intel 13/14 代 &amp; Core Ultra** | **穹顶 2.0** / **磐阵** | 重多核 3A 选 **双擎** | E 核自动承接后台（浏览器豁免），Ultra 100H 自动避开 LP-E 拥堵 |
| **《永劫无间》** | **双擎** / **穹顶 2.0** | 8 核+ 对比 **磐阵** | 联动 `boot.config` 线程匹配、只读资产预热与 0.500ms 时钟 |
| **《三角洲行动》《无畏契约》等强反作弊网游** | **柔光 2.0** | **双擎**（纯软调度） | 纯用户态 `CpuSets`，不注入 DLL、不读游戏内存、不强绑进程 |

---

## 安全架构与文件校验

- 完整驱动边界、权限清单、网络外联白名单与可审计说明详见 [SECURITY-AND-TRUST.md](SECURITY-AND-TRUST.md)。
- 全部历史与最新发行包、统一校验清单 `SHA256SUMS.txt` 均发布于 [GitHub Releases](https://github.com/timexingxin/Syrgrid/releases)。

| 发行资产 | 文件名 | 大小 | 下载直链（v1.6.0） | SHA-256 校验值 |
| :--- | :--- | :--- | :--- | :--- |
| **Pro 单文件安装包（推荐）** | `Syrgrid-Setup-win-x64.exe` | `185.07 MB` | [下载安装包](https://github.com/timexingxin/Syrgrid/releases/download/v1.6.0/Syrgrid-Setup-win-x64.exe) | `85672f3afe908de28df3519ff1dacd099c883e1d9fbf1b1ac62c25fc41af749e` |
| **Pro 绿色免安装版** | `Syrgrid-Portable-win-x64.zip` | `112.41 MB` | [下载 Pro 绿色版](https://github.com/timexingxin/Syrgrid/releases/download/v1.6.0/Syrgrid-Portable-win-x64.zip) | `33dba7edc532e843e1a854a73728d8f440e808293432a445b50e002dc26b9ea5` |
| **Lite 零内核驱动轻量版** | `SyrgridLite-Portable-win-x64.zip` | `74.79 MB` | [下载 Lite 零驱动版](https://github.com/timexingxin/Syrgrid/releases/download/v1.6.0/SyrgridLite-Portable-win-x64.zip) | `4a3a4acf63cc19194ea06ca9b23925c4a35b34f708619c67243db83e512da216` |

下载后可用 PowerShell 独立校验完整性并确认零高危驱动：

```powershell
Get-FileHash -Algorithm SHA256 .\Syrgrid-Setup-win-x64.exe, .\Syrgrid-Portable-win-x64.zip, .\SyrgridLite-Portable-win-x64.zip -ErrorAction SilentlyContinue
Get-Service -Name "WinRing0_1_2_0", "RTCore64" -ErrorAction SilentlyContinue
```

> **免责与硬件提示**：CPU 负压/提频、显卡超频与 DDR5 时序调校受个体体质、主板供电与散热条件影响；写入主板固件或重装系统前请先确认数据备份及 `Clear CMOS` 恢复方式。
