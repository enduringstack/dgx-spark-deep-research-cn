# NVIDIA GPU 服务器与机柜系统：从 PCIe 节点、HGX/DGX 到 GB200/GB300 NVL72

> 快照日期：2026-08-04。本文的“节点”“托盘”“机柜”“NVLink 域”“Scalable Unit（SU）”“SuperPOD”均为不同层级。规格引用 NVIDIA 当前用户指南和参考架构；GB200 与 GB300 的网络、显存和功率数字不混用。

## 一、五级系统边界

```text
GPU/超级芯片
  └─ 板卡或模组（PCIe / SXM / Grace Blackwell compute board）
      └─ 节点或计算托盘（CPU、GPU、NIC、DPU、NVMe、BMC）
          └─ 机柜 / NVLink L1 域（NVL72 或传统多节点机柜）
              └─ 集群 / SU / SuperPOD（计算 fabric、存储、管理与控制平面）
```

如果不先声明层级，“系统有多少显存”“NVLink 有多大带宽”“功耗是多少”都会产生数量级错误。72 GPU 的机柜聚合值不能写到单 GPU 行；机柜约 120/142kW 也不是某个 GPU 的 TDP。[NP39][NP41]

## 二、传统 PCIe GPU 服务器

传统服务器由一或两路 x86/Arm CPU、PCIe Root Complex/switch、若干 PCIe GPU、NIC/HCA、NVMe、BMC 与风冷/液冷组成。优点是 OEM 选择广、卡型多、单机可承担推理/虚拟化/训练；限制是 GPU-GPU P2P 受 PCIe/NUMA 拓扑约束。

典型验收要回答：每张 GPU 实际链宽/代际；GPU 与 HCA 是否处于适合 GPUDirect 的同一 PCIe 层级；跨 CPU socket 是否经过 UPI/Infinity Fabric；ACS/IOMMU 是否让 P2P 绕行；所有卡满载时是否降频。[NP35][NP38]

PCIe 服务器的“8 GPU”不等价于 HGX 8-GPU。若没有 NVSwitch，任意两 GPU 的带宽、跳数和 P2P 可用性可能不同；集合通信需要根据拓扑选择环/树，并尽量保持进程与 CPU/NIC 的 NUMA 亲和。

## 三、HGX：OEM 服务器的 GPU 基础平台

HGX 通常把 SXM GPU、NVSwitch、基板和高速 I/O 组织为数据中心计算底座，由 OEM 加入 CPU、内存、NIC、存储、机箱、电源、BMC 和冷却。它不是一个统一整机 SKU，因此相同“HGX H100”服务器仍可能因 CPU、NIC 比例、PCIe switch、固件和风道产生差异。

采购 HGX 系统时，要同时索取 OEM block diagram、GPU/NIC affinity、支持的 ConnectX/BlueField 料号、NVSwitch 管理方式、BMC/Redfish schema、最大持续功耗和维修流程。NVIDIA GPU 数据表不能替代 OEM 系统规格。

## 四、DGX：经过整机集成验证的参考系统

DGX 在 GPU 基础平台之上固定 CPU、NIC、NVMe、固件、DGX OS/软件栈、遥测与支持边界。其价值不仅是 GPU 数量，还包括经过验证的拓扑、容器、驱动、诊断和参考架构。DGX B200 等传统节点仍可装入标准机柜；DGX GB200/GB300 则进入原生机柜级设计。[NP40][NP44]

“DGX”也不是永恒不变的同一形态。DGX Spark 是桌面级 GB10 系统，DGX H100/B200 是多 GPU 服务器，DGX GB200/GB300 是机柜级 Grace Blackwell 系统。运维手册和故障域必须按具体产品族选择。[NP23][NP39]

## 五、NVL72 物理构成

### 5.1 GB200/GB300 共通骨架

当前 DGX GB Rack Scale Systems 硬件指南定义一个 NVL72 机柜含：

- 18 个 1RU 计算托盘，每托盘 2 个 Grace CPU 与 4 个 Blackwell GPU；
- 9 个 1RU NVLink switch tray；
- 2 个机顶管理交换机；
- 无源铜缆 cartridge/backplane、供电 shelves 与 bus bar；
- 贯穿机柜的液冷 manifolds，以及用于其他部件的风冷路径。[NP39]

因此整柜共有 36 个 Grace CPU 和 72 个 GPU。计算托盘通过背部连接器进入 NVSwitch 托盘，机柜后部还承载线缆管理、液冷进出水、cartridge 与电源母排。维护空间不只是机柜正面的 RU 数，还包括后部管路、铜缆和电源操作半径。[NP39]

### 5.2 计算托盘

计算托盘是可运行 OS 的节点。GB Rack 指南给出的 GB200 类托盘配置包括 4 个 ConnectX-7 400G 单口 NIC、2 个双口 400G BlueField-3、4 个 3.84TB E1.S NVMe 数据缓存、1 个 1.92TB M.2 启动盘以及 BMC/HMC 管理接口。[NP39]

GB300 的企业参考架构使用 ConnectX-8：每托盘 4 个 B300 GPU、2 个 Grace CPU、4 个 ConnectX-8 HCA 和一个 BlueField-3 DPU；官方组件页给出托盘聚合 1,152GB HBM3e，整机内 72 GPU 通过第五代 NVLink/NVSwitch 形成 L1 域。[NP41]

这正说明 GB200 与 GB300 不能共用一行网络/内存表。最终交付还会因 NVIDIA/OEM 版本与 fabric 选择不同，必须以锁定 BOM 和现场 `lspci`/BMC inventory 验证。

### 5.3 NVLink switch tray

每个交换托盘含 2 个 NVSwitch，单个 switch 有 72 个 NVLink 端口，并运行 NVOS、fabric manager/switch manager 与 BMC/安全组件。9 个托盘共提供 18 个 NVSwitch，使机柜内每个 GPU 接入相应交换结构。[NP39][NP41]

这里的交换结构是 GPU fabric，不是普通 Ethernet TOR。它承载 GPU 内存语义和 NCCL 本机柜集合通信；管理 TOR 只连接 BMC 等带外接口；跨机柜计算 traffic 则进入 ConnectX fabric。把三种交换机混称“网络交换机”会导致布线和容量规划错误。

## 六、三到四个独立网络平面

### 6.1 L1 NVLink 域

NVL72 的 72 GPU 在机柜内通过 NVLink/NVSwitch 形成高带宽域，用于 P2P 与集合通信。它不是 IP 网络，也不是跨任意数量机柜的无限 fabric。[NP39][NP41]

### 6.2 东西向计算网络

跨托盘但超出 NVLink 域、尤其跨机柜的训练/HPC 流量由 ConnectX HCA/NIC 进入 InfiniBand 或 Ethernet/RoCE fabric。GB300 参考架构把它称为 East/West compute traffic，并为每托盘配置多个 ConnectX-8，强调 GPU/NIC 均衡与 RDMA/GPUDirect。[NP41][NP42]

### 6.3 南北向客户/存储网络

数据集、checkpoint、对象/并行文件系统、用户入口和服务流量属于 North/South。GB300 参考架构以 BlueField-3 承担此类流量、存储加速、安全隔离和基础设施卸载，与计算 HCA 分工。[NP41][NP53]

### 6.4 带外管理网络

BMC、BlueField BMC、NVLink switch tray 管理接口和电源/液冷控制接入独立 OOB 网络。它用于 provisioning、Redfish、遥测和恢复，不应承载训练数据。管理 TOR 的冗余、地址、AAA、日志和固件访问策略属于关键基础设施。[NP39][NP44]

## 七、GB200 与 GB300 的口径对照

| 项目 | DGX GB200/NVL72 指南常见口径 | GB300 NVL72 参考架构口径 | 说明 |
|---|---|---|---|
| GPU/Grace | 72 Blackwell GPU / 36 Grace CPU | 72 Blackwell Ultra B300 / 36 Grace CPU | 代际和显存不同 |
| 计算托盘 | 18 × 1RU，每托盘 4 GPU/2 CPU | 同一 18 托盘骨架 | 具体 board/BOM 需核验 |
| NVLink 交换托盘 | 9 × 1RU，每托盘 2 NVSwitch | 9 个，第五代 NVLink | 形成 72 GPU L1 域 |
| 计算 NIC | 指南列 4 × ConnectX-7 400G/托盘 | 4 × ConnectX-8，最高 800Gb/s 级/托盘配置 | 不可跨代套用 |
| 存储/客户网络 | BlueField-3 双口 400G 口径 | 每托盘 BlueField-3 B3240 | 以交付 BOM 为准 |
| 托盘本地存储 | 4×3.84TB E1.S + 1×1.92TB M.2 | 4 E1.S cache + 1 M.2 OS | RAID/容量可能随版本 |
| 机柜功率 | 硬件指南约 120kW | 参考架构最高 142kW | 典型、额定、最大与冗余定义不同 |
| 冷却 | CPU/GPU 液冷，其他部件有风冷 | 液冷 MGX、集成泄漏检测 | 设施需按 OEM/现场设计 |

官方硬件指南与 GB300 参考架构的数字服务于不同版本与设计点。工程文件应把“资料版本—具体 BOM—设施设计值”三者绑定，不能只保留一个无来源数字。[NP39][NP41]

## 八、功率与液冷：机柜部署的第一性约束

### 8.1 功率不能只看平均值

GB Rack 指南写约 120kW，并描述 8 个 power shelves、每 shelf 6 个 5.5kW PSU、母排配电及冗余；GB300 企业参考架构给出全柜最高 142kW。[NP39][NP41]

设施设计需分别记录：IT 最大值、典型模型稳态、瞬态、冗余方式、输入电压、PDU/whip、bus bar、上游 UPS/发电、维护旁路和可接受降额。把 PSU 名义总和直接当持续 IT 负载，或把典型功率当断路器设计值，都会有风险。

### 8.2 液冷边界

计算托盘的 CPU/GPU 冷板接入机柜 manifolds；网络、存储等组件仍可能由风扇冷却。[NP39] 因而数据中心同时需要满足液路的供回水温、流量、压差、水质、接头与泄漏检测，也要满足残余风冷和机房热排放。

CDU 是设施水与技术冷却回路之间的重要边界。应核验额定/冗余 CDU 能力、泵故障、过滤、补液、凝露控制、泄漏联锁、排水和维护期间的降载策略。液冷 ready 不等于把水管接上即可。

### 8.3 重量与地板

高密度机柜还需检查运输路径、承重、地板点载荷、抗震、门/电梯尺寸、后部服务空间和铜缆最小弯曲半径。精确数值以最终 OEM site planning guide 为准；本文不从不同机柜版本推测通用重量。

## 九、布线和 fabric 设计

### 9.1 机柜内铜缆背板

NVLink passive copper cartridge/backplane 属于系统的一部分，不应像普通网络跳线那样任意替换。安装/维护应遵守序列、标签、插拔寿命和训练/健康检查，避免在未下电或未隔离 fabric 时操作。[NP39]

### 9.2 跨柜计算 fabric

InfiniBand 或 Ethernet/RoCE 的 leaf/spine 端口数、rail 数、阻塞比、光模块、线缆长度和路由策略必须从每托盘 HCA 数反推。若每 GPU 计算能力升级而网络不同比例升级，AllReduce/All-to-All 会迅速成为瓶颈。[NP41][NP43]

双平面/多 rail 可提高总带宽和故障隔离，但需要 NCCL、路由和作业放置协同。仅插上两张 NIC 不保证应用自动均匀使用；必须用端口计数器和 NCCL 日志验证。

### 9.3 存储 fabric

checkpoint 和训练输入会制造突发流量。存储网络应按并发作业、恢复窗口、checkpoint 大小和频率设计，而不是按单节点顺序读取峰值。BlueField/GDS 可减少 CPU staging，但后端文件系统、交换与 NVMe 仍需提供端到端带宽。[NP36][NP41]

## 十、故障域与可维护性

| 层级 | 典型故障 | 影响范围 | 首要观测/动作 |
|---|---|---|---|
| GPU/HBM | ECC、row remap、降频、Xid | 单 GPU，可能拖住 communicator | DCGM、驱动日志、隔离/诊断 [NP45] |
| 计算托盘 | CPU、NIC、DPU、NVMe、冷板 | 4 GPU/2 CPU 节点 | BMC/HMC、排空作业、FRU 流程 |
| NVLink switch/link | link training、switch ASIC/control plane | 部分或整个 72-GPU 域 | NVOS/NMX/fabric manager、拓扑健康 |
| 计算 fabric | HCA、光模块、交换端口、拥塞 | 跨节点/跨柜作业 | 端口错误/ECN/PFC、RDMA 测试、NCCL RAS |
| 电源 shelf/bus bar | PSU、feed、断路器 | 柜内多个托盘 | 冗余状态、负载转移、设施联动 |
| 液冷 | 泵、泄漏、流量、温度 | 托盘到整柜 | 传感器、联锁、降载/停机 |
| 管理平面 | BMC、TOR、认证、控制节点 | 无法部署/恢复，计算可能仍运行 | OOB 冗余、备份配置、break-glass |

可服务性不是“硬件能热插拔”一个属性。它包括作业排空、fabric 重配置、固件兼容、FRU 库存、液路隔离、重新训练链路、重新加入调度器和性能回归。DGX Mission Control/DCGM 等覆盖部分流程，但仍需现场 runbook。[NP44][NP45]

## 十一、部署验收分阶段

### 阶段 A：设施

- 验证电源 feed、相位/负载、冗余、接地、EPO 与维护旁路。
- 验证 CDU、流量、温度、压力、水质、泄漏与凝露联锁。
- 验证地板、运输路径、机柜固定、前后维护空间。

### 阶段 B：物理资产

- 盘点 18 个计算托盘、9 个 NVLink switch tray、power shelves、TOR、线缆和固件。
- 将序列号、BMC/HMC、GPU/NIC/DPU/NVSwitch inventory 写入 CMDB。
- 核对实际 BOM 是 GB200 还是 GB300 版本，不从机柜外观推断。[NP39]

### 阶段 C：单托盘

- 运行 CPU、内存、GPU、E1.S/M.2、NIC/DPU 和冷却压力测试。
- 校验 PCIe 链宽/速率、GPU/NIC affinity、时钟、温度、功率和错误计数。
- 记录每托盘基线，便于之后识别 outlier。

### 阶段 D：NVLink 域

- 验证 72 GPU 拓扑、所有 link、NVSwitch 健康与 P2P 带宽矩阵。
- 运行单柜 NCCL collectives，检查 rank 对称性、busbw 和错误。
- 注入单 link/单 GPU/单托盘隔离演练，验证可诊断性。

### 阶段 E：跨柜 fabric

- 分 rail 测 RDMA 单向/双向、消息率、延迟和拥塞。
- 运行多柜 NCCL，并与单柜结果分层比较。
- 同时压测存储 checkpoint，确认计算与存储平面不会意外互相挤占。

### 阶段 F：应用与恢复

- 使用目标模型、并行策略、精度和序列长度做 soak test。
- 演练节点重启、HCA/交换端口故障、作业 checkpoint/restart 和控制平面恢复。
- 固化驱动、CUDA、NCCL、firmware 与容器版本，建立升级回滚门禁。

## 十二、容量规划公式

### 12.1 GPU 与内存

`机柜 GPU 数 = 18 托盘 × 4 GPU = 72`

`整柜名义 HBM = 单 GPU HBM × 72`

名义总量不等于单 rank 可直接分配容量，应用仍需分片并承担通信。[NP39][NP41]

### 12.2 计算网络

`所需 leaf 端口 = 每托盘启用 HCA 端口 × 托盘数 × 机柜数 + 冗余/扩展余量`

还需按 rail 物理隔离、breakout、spine 上联和阻塞比展开。端口数正确但 oversubscription 过高，仍无法支撑全局集合通信。

### 12.3 存储恢复窗口

`checkpoint 所需平均吞吐 = 总 checkpoint 字节 ÷ 目标写入窗口`

若 N 个作业可能同时 checkpoint，应按并发和尾延迟设计。恢复读取、元数据、纠删码/复制和网络协议会增加后端负担。

### 12.4 设施余量

设施容量不能简单用 IT 峰值乘固定百分比。应将冗余模式、环境设计点、泵/风扇、CDU、配电损耗、瞬态与未来扩展纳入电气/机械工程计算，并由具资质团队审核。

## 十三、采购问题清单

1. 报价对应 GB200 还是 GB300，具体 revision/BOM/firmware 是什么？
2. 每托盘 HCA/DPU 型号、端口、速率、InfiniBand/Ethernet 模式是什么？
3. 72 GPU NVLink 域的健康管理、固件兼容和更换流程是什么？
4. 机柜功率数字是典型、最大、设施输入还是 IT 输出？冗余如何定义？
5. CDU、facility water、二次回路和泄漏责任边界由谁承担？
6. 光模块、DAC/AOC、交换机、rail 和线缆是否包含，支持距离是多少？
7. 控制、管理、计算和存储网络各自的交换与地址设计是什么？
8. 到货验收是否包含单托盘、单柜、多柜 NCCL/RDMA 和目标应用基线？
9. GPU、NVSwitch、HCA、DPU、电源和液冷 FRU 的 SLA/库存在哪里？
10. 软件/固件升级由谁认证，失败如何回滚，是否需要整柜停机？

## 十四、结论

NVIDIA GPU 系统已从“服务器里插几张加速卡”演进到由计算托盘、NVLink 交换域、RDMA fabric、DPU、存储、电源、液冷和控制软件共同定义的机柜级计算机。NVL72 的高性能来自这套共同设计；部署成功也必须以整套系统为验收单位，而不是看到 72 张 GPU 在线就算完成。
