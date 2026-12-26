<p><kbd><a href="../README.md">← 返回主页</a></kbd> &nbsp; <strong>简体中文</strong> · <a href="./HARDWARE-COMPATIBILITY-MATRIX.en.md">English</a></p>

# Syrgrid (v1.8.5) 多平台硬件与反作弊兼容性矩阵

本文档定义 Syrgrid `v1.8.5`（含零内核驱动版 **Syrgrid Lite** 与完整硬件版 **Syrgrid Pro**，全系内置中/英双语实时切换）在主流 AMD / Intel 处理器拓扑、显卡架构、桌面与移动内存子系统以及主流内核级反作弊环境下的**真实支持能力、降级边界与推荐配置**。

关联文档：
- 项目总览主页：[../README.md](../README.md)（English: [../README.en.md](../README.en.md)）
- 安全架构与驱动/权限边界：[../SECURITY-AND-TRUST.md](../SECURITY-AND-TRUST.md)
- 可复现基准测试 SOP 与 Beta 众测招募：[./BENCHMARK-AND-BETA-PROTOCOL.md](./BENCHMARK-AND-BETA-PROTOCOL.md)
- 公开核验清单、签名手册与商业 IP 边界：[./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md](./PUBLIC-VERIFICATION-AND-IP-BOUNDARY.md)

---

## 1. 验证状态分级定义（严禁混淆仿真测试与实机量产报告）

为确保工程诚实性，本矩阵将各硬件平台的状态严格划分为以下四级，绝不把单元测试仿真伪装为多机群实机帧率报告：

| 状态标签 | 工程含义 | 当前证据基础 |
|---|---|---|
| `Real-HW Verified` | **实机闭环已验证**：已在真实物理硬件上完成拓扑探测、调度下发、传感器/超频回读及 PresentMon A-B-A 采样闭环 | 实机硬件日志、快照回读与 PresentMon 原始 CSV（含 SHA-256） |
| `Contract & Sim Verified` | **自动化契约与拓扑回归已验证**：已在 `1,500+` 自动化测试集中覆盖该平台的真实 `EfficiencyClass` / L3 / CCD / VBIOS / SMBIOS 拓扑与安全护栏断言 | `CoreForge.Core.Tests` + `CoreForge.Engine.Tests` 全量回归（同步开放社区 Beta 实机采样槽位） |
| `Graceful Read-Only` | **诚实只读 / 优雅降级**：硬件底层不支持或固件焊死（如非 NVIDIA 显卡超频、板载 LPDDR5X 时序写入），服务端显式返回 `OpStatus.Unavailable` 并保留只读遥测与通用调度 | 服务端硬门控 + WMI / `SetupDi` / `NativeMemBench` 只读路径 |
| `Open Beta Slot` | **社区 Beta 实机招募中**：功能与安全护栏已就绪，正在按标准 A-B-A 协议征集更多 OEM 主板/笔记本机型的实机基准数据包 | 见 [BENCHMARK-AND-BETA-PROTOCOL.md](BENCHMARK-AND-BETA-PROTOCOL.md) 招募表 |

---

## 2. CPU 多平台拓扑与调优兼容性矩阵

Syrgrid 的 **五档核心调度 2.0** 规划器与 **CPU 调优工作台**按物理核心拓扑、缓存层级（3D V-Cache / 非对称 L3）、微软 `EfficiencyClass` 异构分级与超线程（SMT/HT）形态动态自适应：

| 处理器平台分类 | 代表型号 | 核心分配与游戏调度适配策略（Lite & Pro） | 底层硬件调优与传感器支持（仅 Syrgrid Pro） | 当前验证状态 |
|---|---|---|---|---|
| **AMD 单 CCD X3D 台式机** | Ryzen 7 `9800X3D`、`7800X3D`、`5800X3D`；Ryzen 5 `7600X3D`、`5700X3D` | `SingleCcdReserveCore0`：剥离承载系统 DPC/ISR 中断的物理 Core 0（`LP 0–1`）安置后台进程，其余 3D V-Cache 物理核全留给游戏；支持 `G0 / S1 / D2 / X3 / P0` 全五档，结合 CPPC 首选核与本机实测硅片校准优选主核（避免单纯依赖并列 CPPC 误选弱核）。 | `9800X3D / 7800X3D` 支持经家族核验的 RSMU / `AMD_ACPI` 分核 CO、PBO（PPT/TDC/EDC）、Zen 5 Curve Shaper 与 `StartupCpuGuard` 45 秒开机熔断；`5800X3D` 自动遵循硬件倍频锁与安全负压边界。 | `Real-HW Verified`（`9800X3D` 基线）+ 其余型号 `Contract & Sim Verified` |
| **AMD 双 CCD X3D 台式机与旗舰本** | 台式机：`9950X3D`、`9900X3D`、`7950X3D`、`7900X3D`<br>移动端：`9955HX3D`、`7945HX3D` | `DualCcdVCache`：自动识别大缓存 3D V-Cache CCD（如 `96 MB` L3 簇）并将游戏严格收敛于该 CCD，消除跨 CCD Infinity Fabric 延迟；提供 `LowPower`（后台压至游戏 CCD Core 0，使副 CCD 深度休眠省电）与 `Isolation`（后台压至副 CCD 前两颗物理核如 `LP 16–19`，实现跨硅片物理隔离）双模式；`G0 柔光` 下通过软 `CpuSets` 无感收敛至 V-Cache CCD0。 | 支持双 CCD 分核 CO、PBO 功耗墙与分簇有效频率/温度监测（PawnIO `RyzenSMU.bin`）；建议在 Windows Game Bar 正常识别基础上避免同时叠加第三方硬绑核工具。 | `Contract & Sim Verified` + `Open Beta Slot`（重点征集 `9950X3D` / `9955HX3D` A-B-A 包） |
| **AMD Zen 4 / Zen 5 非 X3D 台式机与 HX/HS 移动版** | 台式机：`9600X`–`9950X`、`7600X`–`7950X`<br>移动端：`7945HX`、`8945HS`、`8845HS`、`7840HS` | 单 CCD（6C/8C）自动空出 Core 0 跑后台；双 CCD 非 X3D（`9900X / 9950X`）保持同 CCD 缓存局部性并利用同簇热距分散双首线程（`D2 / X3`）；`P0`（磐阵 · 纯核零扰）内置 `>= 6` 可用高性能物理核护栏，防止少核机型剥离 SMT1 后线程饥饿。 | 台式机 / HX 系列支持分核 CO、BoostLimit、Scalar 与 PBO；Hawk Point / Phoenix / Rembrandt / Cezanne 等 HS/H 移动处理器按校准家族开放移动功耗上限与温控墙，不暴露未支持桌面寄存器。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **AMD AM4 台式机（Ryzen 1000–5000）** | Zen 3：`5950X`–`5500`、`5700G / 5600G / 5600GT`<br>Zen 2 APU：`4700G / 4600G`<br>Zen–Zen 2：`1000 / 2000 / 3000` 系列 | 按物理核、CCD 与 L3 分组调度，规则与上面同类拓扑相同。 | Zen 3：分核 CO 与 PBO 可实时调；加速频偏 SMU 没有实时命令，只在写入 BIOS 并重启后生效。`4000G`：只支持全核统一 CO，写入后无法回读。Zen / Zen+ / Zen 2（`1000–3000` 系列）：没有 Curve Optimizer，也没有实时调节，AI 超频会拒绝启动。6 核与 12 核型号有屏蔽核，核号与硬件槽位的对应待真机确认。没有可靠来源的 TDC / EDC 默认值以 SMU 读数为准。 | `Contract & Sim Verified`，**没有 AM4 真机验证** |
| **AMD 异构 Zen 5 + Zen 5c 移动 APU** | Strix Point：`Ryzen AI 9 HX 370 / 365`（`4×Zen5 + 8/6×Zen5c`）<br>Krackan Point：`Ryzen AI 7 350`（`4×Zen5 + 4×Zen5c`）<br>Phoenix2（`Zen4 + Zen4c`） | `IsAmdHeterogeneousApu` 双路拓扑识别（同时兼容 Windows 差异化 `EfficiencyClass` 与部分 OEM BIOS 折叠为统一 `Standard` 但保留双 CCX 非对称 L3 的固件形态）：鉴于 `Zen 5c` 具备完整 Zen 5 同代高 IPC，**绝不机械照搬 Intel 小核策略将游戏限制在 4 颗经典大核**，而是仅剥离最弱 `1–2` 颗 `Zen 5c` 承载后台，其余核心全部留给游戏池，并强制将主/副首线程锚定在高频 `Zen 5` 核上。 | 支持移动 APU 校准功耗与温度上限调节；板载焊死 LPDDR5X 机型自动硬拦截桌面 DDR5 APCB 写入。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **Intel 12 / 13 / 14 代酷睿 P+E 异构台式机与 HX/H 移动版** | 台式机：`i5-12600K` 至 `i9-14900K / 14900KS`<br>移动端：`i9-13900HX / 14900HX`、`i7-13700H`、`i5-13500H` | `HybridPCoreGame`：只要 P 核逻辑线程 `>= 6`（含 `13500H` 等 `4P/8T + 8E` 机型），游戏池保持 100% 纯 P 核，后台进程完全隔离至 E 核池；`8P` 机型开启 `P0` 可免进 BIOS 实现单游戏纯 P 核 `SMT0` 物理真核阵列。 | 通过签名 `IntelMSR.bin` 调节 PL1 / PL2 / Tau、TCC 温度偏移、IccMax、电压偏移与倍频（倍频仅限 K/KF/KS 与 HK/HX；写入时不会置位功耗墙锁 `0x610[63]` 与温度墙锁 `0x1A2[31]`），写入后回读核对，主板固件禁止的项目保持不变并说明原因。自动降压可用。自动加频默认关闭，只限桌面 K / KF / KS（第 13、14 代还要求微码 `12B` 或更新），过程中不提高电压，未经真机验证。只读检查微码版本（第 13、14 代过旧时提示更新 BIOS）、倍频上限是否可写与欠压保护，读不到就标为未知（欠压保护预计读不到）。可选桥接本机官方 Intel XTU CLI，配备 `StartupCpuGuard` 45 秒熔断。 | `Contract & Sim Verified` + `Open Beta Slot`，**超频写入没有 Intel 真机验证** |
| **Intel 第 9 / 10 / 11 代酷睿 K/KF 台式机** | `i9-9900K`（LGA1151）、`i9-10900K` 与 `i9-11900K`（LGA1200） | 没有 E 核，按物理核与超线程分组调度，规则与其他单簇处理器相同。 | 与 12–14 代用同一套写入通道：功耗墙、温度墙偏移、电压偏移、核心与 Ring 倍频、自动降压；自动加频同样默认关闭，只限 K / KF / KS。这几代处理器是否接受同样的电压命令还没有在真机上核实，以写入后的回读为准。BIOS 指引按第 6–9 代、第 10 代、第 11 代分开写。 | `Contract & Sim Verified`，**没有真机验证** |
| **Intel Core Ultra 100H（Meteor Lake 三层异构）** | `Core Ultra 9 185H`、`Core Ultra 7 155H`、`Core Ultra 5 125H`（`P + E + SoC LP-E`） | `ClassifyHybridCore` 三档 `EfficiencyClass` + L3 归属联合分类：**仅将最高 `EfficiencyClass` 归为 Performance (P 核)**，严格避免三层异构下中档 Crestmont E 核因高于最低档被误判为 P 核；同时精准识别无共享 L3 的 SoC `LP-E` 超低功耗岛核，防止游戏工作线程掉入 SoC 低频核。 | 支持白名单功耗墙（PL1/PL2/Tau）与温度状态监测；OEM 固件锁定的电压寄存器自动按只读处理。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **Intel Core Ultra 200S / 200HX（Arrow Lake 无超线程 P+E）** | 台式机：`Core Ultra 9 285K`、`Ultra 7 265K`、`Ultra 5 245K`<br>移动端：`Core Ultra 9 275HX` | 原生无超线程（`1 LP / P-Core`，如 `8P/8T + 16E/16T`）拓扑适配：零 SMT1 兄弟线程假定，游戏池独占全部 Lion Cove P 核，主/副首线程按 CPPC 与物理间距分配，16 颗 Skymont E 核专职隔离后台与录制推流负载。 | 支持功耗墙 / 温度偏移读取与设置；倍频与电压偏移可手动写入并回读，但这一代的倍频寄存器布局没有公开的官方说明，**未经真机验证**，也不提供自动加频。内存工作台适配 Arrow Lake / CUDIMM 高频阶梯 BIOS 引导模式（`6400+ MT/s`）。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **Intel Core Ultra 200V（Lunar Lake `4P + 4 LP-E` 无超线程）** | `Core Ultra 9 288V`、`Core Ultra 7 258V`、`Ultra 5 228V` | **4 线程饥饿防护护栏**：针对 `4P（无 HT，仅 4 线程）+ 4 LP-E（无共享 L3）` 共 8 线程架构，自动保留全部 4 颗 Lion Cove P 核并吸收最强 2 颗 Skymont E 核扩充为 **6 线程游戏工作池**（避免现代 DX12 / UE5 游戏因仅剩 4 线程卡顿），将最弱 2 颗 `LP-E` 划为后台隔离池，且主/副首线程（`LP 0–3`）100% 锁定在 P 核。 | 封装级 MoP 焊死 LPDDR5X 内存与 SoC 紧耦合供电，自动运行于安全功耗观测与 `NativeMemBench` 只读测速模式。 | `Contract & Sim Verified` + `Open Beta Slot` |

> **Syrgrid Lite 版本说明**：上述全部 CPU 拓扑识别与 `Gentle / S1 / D2` 三档用户态核心调度在 **Syrgrid Lite** 中均无需任何内核驱动即可工作（基于公开 Win32 `GetLogicalProcessorInformationEx` 与 `GetSystemCpuSetInformation` 探测拓扑）。

---

## 3. GPU 显卡兼容性与非 NVIDIA 优雅降级矩阵

Syrgrid Pro 的原生显卡超频与温控工作台基于操作系统已安装的 NVIDIA 官方签名用户态库 **`nvapi64.dll` + `nvml.dll`** 构建，**零第三方 `RTCore64.sys` 或 `WinRing0` 驱动**；Syrgrid Lite 在编译期与 `LiteRpcAllowlist` 层物理关闭全部 `gpu.oc.*` 写控接口（仅保留只读显卡体检、刷新率切换与安全驱动预设）。

| 显卡家族与架构 | 代表型号 | 频率 / 电压 / V-F 控制（Pro） | 功耗墙与 `100%` 锁上限向下调节（Pro） | 三模风扇温控与安全熔断（Pro） | 调度 / 体检 / PCIe 链路诊断 | 状态分级 |
|---|---|---|---|---|---|---|
| **NVIDIA RTX 50 系列（Blackwell · GDDR7）** | `RTX 5090 / 5080 / 5070 Ti / 5070`（桌面与移动版） | 完整支持核心/GDDR7 显存频偏、Boost 锁频与 V-F 定点降压；原生识别 NVML Arch `10` 与 `GDDR7` 显存颗粒，当显存偏移 `> +1500 MHz` 时触发 GDDR7 链路 ECC/EDC 重传静默掉帧预警。 | 支持解锁版 AIB 向上拉满功耗墙；对 VBIOS 锁定上限为 `100%` 的 MSRP 卡或笔记本 GPU，自动由 NVML 毫瓦约束推导下限百分比，开放 **`< 100%` 向下节能/控温功耗限制**（固件完全锁死 `min == max == 100%` 时如实提示锁定）。 | 支持 `Auto` / `FixedPercent` / `CustomCurve`（仅自定义曲线激活 `2.5s` 轮询，默认 `3°C` 迟滞，`>= 85°C` 强制 `100%` 满转硬件级热保护，退出自动交还 VBIOS）+ 写前 `"gpu-oc"` 快照 + **45 秒 `StartupGpuGuard` 开机 TDR 熔断**。 | 完整支持 NVAPI DRS 3D/DLSS 配置、PCIe Gen/Width 实时与最大速率对比、24h `nvlddmkm` TDR 统计及 `D3DKMT` GPU 调度优先级。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **NVIDIA RTX 40 系列（Ada Lovelace · GDDR6X/GDDR6）** | `RTX 4090 / 4080 Super / 4070 Ti Super / 4070 / 4060`（桌面与 Laptop GPU） | 完整支持核心/显存频偏（含 GDDR6X `> +1500 MHz` ECC 回退预警）、V-F 甜点降压锁频与电压百分比调节（随 VBIOS 开放度动态探测）。 | 完整支持双通道功耗/温度墙联动与优先级切换；同样支持 `100%` 锁上限 VBIOS 的向下功耗百分比调节。 | 完整三模风扇控制、`>100% PL + <35% 定速` 危险散热组合硬拦截、`>= 85°C` 满转保护、退出交还 VBIOS 与 45 秒开机 TDR 熔断。 | 完整支持（`RTX 4090` 已纳入 A-B-A 基准环境快照验证）。 | `Real-HW Verified`（40 系桌面）+ 移动版 `Contract & Sim Verified` |
| **NVIDIA RTX 30 / RTX 20 / GTX 16 系列（Ampere / Turing）** | `RTX 3090 Ti`–`3060`、`RTX 2080 Ti`–`2060`、`GTX 1660 Super` | 支持核心/显存频偏、Boost 锁频与 V-F 曲线（按驱动及架构实际导出能力自适应开关）。 | 支持可调范围功耗/温度上限及 `100%` 锁上限卡向下限功。 | 支持硬件风扇通道探测（单/双/三风扇独立回读与同步下发，支持 0-RPM 停转上限 `52°C` 校验）与 45 秒 TDR 熔断。 | 完整支持 NVAPI DRS 3D 配置、PCIe 链路诊断与 `D3DKMT` 调度优先级。 | `Contract & Sim Verified` + `Open Beta Slot` |
| **AMD Radeon RX 独显** | `RX 9070 XT / 9070`、`RX 7900 XTX`–`7600`、`RX 6950 XT`–`6600` | **诚实禁用（`OpStatus.Unavailable`）**：返回 `GPU_OC_UNSUPPORTED` 并说明工作台基于 NVAPI/NVML 构建，绝不执行非公开寄存器硬写。 | 禁用（由 AMD Adrenalin 官方驱动接管）。 | 禁用（保持显卡 VBIOS 原生温控，0 后台轮询开销）。 | **完整支持**：WMI + `SetupDi` 型号/显存/驱动版本识别、PCIe 拓扑祖先回溯链路宽度诊断（如排查显卡掉 `x8/x4`）、24h Display TDR 诊断、最高刷新率一键设置及 Syrgrid 核心调度 `D3DKMT` GPU 优先级。 | `Graceful Read-Only` |
| **Intel Arc 独显** | `Arc B580 / B570`（Battlemage）、`Arc A770 / A750 / A380`（Alchemist） | **诚实禁用（`OpStatus.Unavailable`）**：返回 `GPU_OC_UNSUPPORTED`。 | 禁用（由 Intel Graphics Software 官方驱动接管）。 | 禁用（0 后台轮询开销）。 | **完整支持**：WMI + `SetupDi` 硬件清单、PCIe 链路速率核验、显示器刷新率诊断与 Syrgrid 全部 CPU/GPU 进程级核心调度。 | `Graceful Read-Only` |
| **核芯显卡（AMD / Intel iGPU）** | `Radeon 890M / 780M / 680M`、`Intel Arc 140V / Iris Xe / UHD` | **诚实禁用（`OpStatus.Unavailable`）**：双显卡笔记本优先绑定 NVIDIA 独显；纯核显轻薄本/掌机自动进入无独显只读模式。 | 禁用。 | 禁用（0 后台轮询开销）。 | **完整支持**：核显型号识别、双显卡环境独显优先仲裁、显示器刷新率切换与 Syrgrid 核心调度。 | `Graceful Read-Only` |

---

## 4. 内存子系统兼容性矩阵（台式机 DDR5/DDR4 vs 移动端 SO-DIMM / 焊死 LPDDR）

内存超频不当极易造成无法开机（No-POST）或文件系统损坏。Syrgrid 对不同物理形态的内存实施严格的硬件前置门控：

| 内存物理形态 | 适用平台 | SPD / 时序解码与数学校验 | Auto-RAM-OC 阶梯与固件交互（仅 Pro） | `NativeMemBench` 原生只读带宽/延迟测速 | 安全护栏与限制说明 |
|---|---|---|---|---|---|
| **台式机零售 DDR5 UDIMM** | AMD AM5（X870E / X870 / B850 / X670E / B650） | 支持 SMBus DDR5 SPD + JEDEC / EXPO / XMP 3.0 解码（含 CRC16 校验）及 UMC SMN 实测运行频率/主小参只读回读；内置完整时序数学约束校验器。 | **完整闭环支持**：保底档 -> 甜点档 -> 摸顶档三阶生成，支持 `AMD_ACPI` 原子事务预置、主板品牌 BIOS 抄作业单、CatGirl JSON 解析净化、重启后 UMC SMN 核验、`y-cruncher` VT3 压测与 DIMM 温升 `tREFI` 闭环。 | **完整支持**：单线程绑金核 `64B` Sattolo 随机单环指针追逐（`16 KB–512 MB` L1/L2/L3/DRAM 延迟）+ `4 MiB` 动态分块 `Vector256` 多线程读/写/复制带宽。 | 强制 VSOC / VDD / VDDQ 电压红线护栏并自动生成 HTML 救砖卡（含主板 Clear CMOS 指引）。 |
| **台式机零售 DDR5 UDIMM / CUDIMM** | Intel LGA1700（12–14 代）& LGA1851（Core Ultra 200S Arrow Lake） | 支持 DDR5 SPD / XMP 3.0 解码、CUDIMM 高频形态识别与 Intel 专属时序约束数学校验。 | **BIOS 引导闭环模式**：按 LGA1700 / Arrow Lake / CUDIMM 生成频率时序阶梯与华硕/微星/技嘉/华擎实名 BIOS 字段对照单，重启后自动通过 SMBIOS 核对生效速率并衔接 VT3 压测与温升闭环（不在 Windows 运行期强写 Intel IMC 私有寄存器）。 | **完整支持**（`4 MiB` 动态任务队列有效消除 Intel P+E 大小核静态均分导致的木桶拖尾偏差）。 | OEM 品牌整机锁 BIOS 主板自动提示仅使用 XMP 或只读测速。 |
| **游戏本 DDR5 SO-DIMM（含 PMIC 锁压与解锁 HX 本）** | AMD Dragon Range / Fire Range HX、Intel 12–14 代 HX/H、Core Ultra HX | 支持 SO-DIMM 形态检测（SMBIOS FormFactor `13`）；若 OEM 主板封闭 SMBus 则自动无损回退至 WMI 槽位 + 总线频率识别。 | `PresetSanitizer` 与 `RamLadderGenerator` 强制施加笔记本低压护栏（`VDD <= 1.35V`，`VDDQ/SOC` 移动上限）：检测到 **PMIC 锁压**时自动钳制速率至 `5600 MT/s` 仅优化安全时序；非锁压笔记本限速 `6000 MT/s`（Arrow Lake CUDIMM 移动上限 `6400 MT/s`），严防笔记本黑屏砖机。 | **完整支持**。 | Intel 笔记本默认阻断桌面级激进 Auto-RAM-OC，优先保障移动设备免拆机清 CMOS 安全性。 |
| **台式机 / 笔记本 DDR4** | AMD AM4、Intel DDR4 主板与笔记本 | WMI / SMBIOS 识别容量、通道、速率与槽位；硬件引擎就绪时读取 SPD 基础段（标准时序、单颗容量、单双面与颗粒厂商，含 CRC16 校验），不解码 XMP 2.0。不读取实时时序。DDR4 的参数范围与时序关系单独校验，不使用 DDR5 的规则。 | **只做 BIOS 引导**：对能识别型号的 AM4（Ryzen 1000–5000）和 Intel 第 6–14 代台式机，按代际生成最多三档 BIOS 对照单，由用户在 BIOS 里填写；重启后核对 SMBIOS 频率，再用 VT3 压测。时序和电压读不回来，需要用户自己核对。软件不从 Windows 写入任何 DDR4 参数，写入请求一律拒绝。笔记本、品牌机主板、LGA2066 平台，以及 `H310 / B360 / H410 / B460 / H510 / H610` 等不支持内存超频的芯片组不提供引导。阶梯数值取自公开资料，**没有真机验证**。 | **完整支持**（只读测量 L1/L2/L3/DRAM 实际纳秒延迟与多线程 GB/s 带宽）。 | 内存电压超过 `1.45V` 告警，超过 `1.50V` 不予采用；AM4 的 VSOC 超过 `1.20V` 告警。整机体检可正常诊断 DDR4 双通道对称性与 XMP/DOCP 是否未开启（运行于 `2133/2400` 默频提示）。 |
| **移动端 / 掌机板载焊死 LPDDR5 / LPDDR5X** | AMD Strix Point / Krackan / Phoenix / Hawk Point 轻薄本与掌机；Intel Lunar Lake / Core Ultra 轻薄本 | 自动识别 `LPDDR*` 类型及板载形态（SMBIOS FormFactor `12`），并在 `AmdSmnDdr5Decoder` 中过滤 LPDDR5X WCK 分频偏移防止误报异常小参。 | **硬阻断（`LPDDR_FIXED_FIRMWARE` / `OpStatus.Unavailable`）**：频率、时序与供电由 OEM 固件及 SoC 统一锁定，彻底封锁 DDR5 超频与主板 APCB 写入接口。 | **完整支持（推荐主路径）**：零硬件写入风险，直接以只读 `NativeMemBench` 评估板载高频 LPDDR5X 实际带宽、跨簇延迟与整机稳定性。 | UI 与 RPC 明确给出只读测速建议，绝不生成无效的桌面 DDR5 BIOS 参数单。 |

---

## 5. 主流反作弊系统安全边界与推荐调度模式矩阵

### 反作弊合规基本原则
1. **绝对零入侵红线**：Syrgrid（无论 Lite 或 Pro）**绝不注入 DLL、绝不 Hook 图形渲染管线（DirectX / Vulkan / OpenGL）、绝不调用 `ReadProcessMemory` / `WriteProcessMemory` 访问游戏进程内存**。
2. **动态策略免责前提**：各游戏厂商的反作弊检测规则会随赛季补丁动态更新，任何系统工具均无法对第三方闭源反作弊作出永久免拦截承诺。对于内核级反作弊极其敏感的电竞环境，**首选物理不含任何内核驱动与 `HardwareWorker` 的 `Syrgrid Lite` 版本**，或在 `Syrgrid Pro` 顶栏一键停止 `HardwareWorker` 释放驱动句柄。
3. **两大关键开关何时必须保持关闭**：
   - **`HardBindProcess` / `HardBindLeadCores`（硬亲和掩码 `SetThreadAffinityMask`）**：多数现代内核反作弊（ACE / Vanguard / EAC / BattlEye）会自检自身保护进程与游戏主线程的硬亲和掩码，外部强加硬亲和可能被反作弊重置、拒绝或触发环境异常提示；在下列严格反作弊游戏中**必须保持关闭（`OFF`）**，仅使用默认非侵入的 Windows 软 `CpuSets`（`SetProcessDefaultCpuSets` / `SetThreadSelectedCpuSets`）与 `SetThreadIdealProcessorEx`。
   - **Windows `ReservedCpuSets`（需重启生效的内核保留核注册表项）**：一旦某组物理核心被写入 `ReservedCpuSets`，Windows 内核默认禁止未显式放行的进程进入保留核；部分反作弊保护壳或启动器在初始化时会因此无法调度到目标核或报启动异常，对内核反作弊网游**强烈建议保持清空（未启用）**，改用免重启的用户态「动态核心热隔离」收拢普通后台应用。

### 各大反作弊引擎精确推荐矩阵

| 反作弊系统 | 代表游戏 | 推荐发行版 | 推荐核心调度档位 | `HardBind`（进程/首核硬绑） | 内核 `ReservedCpuSets`（需重启） | 关键技术机理与实操注意事项 |
|---|---|---|---|---|---|---|
| **ACE（Anti-Cheat Expert · 腾讯反作弊）** | 《三角洲行动》（国服 / WeGame / Steam `DeltaForceClient-Win64-Shipping.exe`）、《英雄联盟》国服、《穿越火线》、《无畏契约》国服共存环境 | **Syrgrid Lite**（首选）或 Syrgrid Pro | **`G0 柔光`（柔光 · 通用进程）** | **必须关闭（`OFF`）** | **必须清空（`OFF`）** | ACE 对剥离 `CPU 0` 及收窄游戏进程亲和域高度敏感。`G0 柔光` 采用**零首核剥离 + 零进程域硬收窄**设计，保留 `CPU 0` 可访问性，仅下发四维优先级（CPU/GPU/IO/内存）、解除后台 EcoQoS，并在双 CCD X3D 上用软 `CpuSets` 引导至 V-Cache CCD0；内置 `Shipping.exe` 与 `_BE.exe` 伴生进程别名自动匹配。普通浏览器/通讯软件可用用户态后台分组温和收拢。 |
| **Riot Vanguard（`vgk.sys` 开机 Ring-0 驱动）** | 《无畏契约》（VALORANT 国际服/国服）、《英雄联盟》（全球服） | **Syrgrid Lite**（零驱动首选）或 Syrgrid Pro（可停用 Worker） | **`G0`（柔光）** 或软 `CpuSets` 下的 `S1 / D2` | **必须关闭（`OFF`）** | **必须清空（`OFF`）** | Vanguard 自系统引导期即驻留 Ring-0 并严格审查第三方内核驱动与跨进程硬亲和调用。使用 `Syrgrid Lite` 可实现 100% 零第三方 `.sys` 驱动足迹；若使用 Pro 版完成 BIOS/显卡调优后运行 Vanguard 游戏，建议保持 `G0 柔光` 并按需关闭实时硬件轮询子进程。 |
| **NEAC（网易反作弊）** | 《永劫无间》（`NarakaBladepoint.exe`） | Syrgrid Pro 或 Syrgrid Lite | 台式机 `>=6` 大核/X3D：**`P0`（磐阵 · 纯核零扰）** 或 **`X3`（穹顶）**<br>笔记本 / 少核 / Lite：**`D2`（双擎）** 或 **`S1`（凝锋）** | 游戏本体默认 **`OFF`**（仅普通后台防溢出按需用） | **建议关闭**（优先使用免重启**用户态动态核心热隔离**） | Unity 引擎对同物理核 SMT1 兄弟线程争抢及后台突发唤醒较敏感。Pro 版 `P0` 可免进 BIOS 为单游戏构建纯物理真核 `SMT0` 软域，并配套只读备份型 `boot.config` 工作台（计算匹配的 `job-worker-count` 参数供对比还原，每次修改前强制备份原文件）及两段式低优先级 Standby 净空。 |
| **Easy Anti-Cheat（EAC · Epic）** | 《Apex 英雄》（`r5apex.exe` / `r5apex_dx12.exe`）、《艾尔登法环》、《Rust》 | **Syrgrid Lite** 或 Syrgrid Pro | **`D2`（双擎 · 异核并驱）**、**`S1`（凝锋）** 或 **`G0 柔光`** | **必须关闭（`OFF`）** | **必须清空（`OFF`）** | EAC 保护壳在游戏启动后会锁定进程句柄权限，外部硬 `SetProcessAffinityMask` 会被拒绝（`ERROR_ACCESS_DENIED`）。Syrgrid 支持通过可选备份型 `HKLM` IFEO `PerfOptions`（游戏启动瞬间由 Windows 内核原生赋予 CPU/GPU/IO/Page 优先级，停用即精准回滚）结合受限句柄 `PROCESS_SET_LIMITED_INFORMATION` 软 `CpuSets` 合规生效。 |
| **BattlEye（`BEDaisy.sys`）& RICOCHET** | 《绝地求生》（PUBG）、《彩虹六号：围攻》、《逃离塔科夫》、《使命召唤 / 战区》、《三角洲行动》国际服（`_BE.exe`） | **Syrgrid Lite** 或 Syrgrid Pro | **`G0`（柔光）** 或 **`D2`（双擎 · 软 `CpuSets`）** | **必须关闭（`OFF`）** | **必须清空（`OFF`）** | BattlEye 与 RICOCHET 长期拦截含已知漏洞的 `WinRing0` / 旧版硬件驱动。Syrgrid 全系**彻底不含 `WinRing0` 与 `RTCore64.sys`**（Lite 版更是零驱动），在关闭 `HardBind` 与清空 `ReservedCpuSets` 的前提下，仅通过公开用户态软 `CpuSets` 与后台噪音池隔离减少团战掉帧。 |
