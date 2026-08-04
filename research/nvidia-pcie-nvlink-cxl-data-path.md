# NVIDIA 端到端数据路径：PCIe、NVLink、NVSwitch、CXL 与 GPUDirect

> 本文不把互连做成峰值表，而是沿一次真实数据移动追踪：数据在哪里、谁发起 DMA、经过哪些交换、在哪里同步、哪一段最窄。PCIe/CXL 的标准能力不等于某个 NVIDIA 产品已实现全部特性；产品行为以对应用户指南为准。

## 一、端到端总图

```text
远端存储/节点
      │  Ethernet/RoCE 或 InfiniBand
      ▼
 NIC/HCA/BlueField ── PCIe ── CPU Root Complex / PCIe switch ── GPU
      │                                                   │
      │ GPUDirect RDMA / Storage                          ├─ HBM/GDDR
      └────────────────────────────── DMA ────────────────┘
                                                          │
                                               NVLink / NVSwitch
                                                          │
                                                    其他 GPU HBM

Grace Hopper / Grace Blackwell 内部：CPU ── NVLink-C2C coherent ── GPU
```

一条训练数据可能从并行文件系统进入 NIC/DPU，经主机页缓存/CPU 预处理，再通过 PCIe/C2C 到 GPU；也可能借助 GDS 直接 DMA 到 GPU 缓冲。反向传播产生的梯度先在机柜内通过 NVLink/NVSwitch归约，跨柜部分再由 HCA 通过 RDMA fabric 交换，最终写回 GPU HBM。每一段都有独立带宽、队列、错误与同步语义。[NP35][NP36][NP39]

## 二、PCIe：通用 I/O 骨架

### 2.1 lane、代际与方向

PCIe 是分组化、点到点、全双工串行互连。常见 GPU 使用 x16，NIC/HCA/DPU 可能使用 x16/x8 等；实际链宽和速率由端点、主板走线、switch、CPU Root Port 与 BIOS 共同协商。规范原始传输率不能直接当应用 payload GB/s，编码、协议头、流控和软件都会降低有效值。[NP33]

粗略建模时应明确：

- 单向还是双向同时传输；
- 每秒 gigatransfers、Gbit/s 还是 GB/s；
- Gen4/Gen5/Gen6 编码与 FLIT/协议开销；
- x16 是否实际降为 x8，是否降代；
- 事务大小、读写方向与 completion 往返。

不要把“PCIe Gen5 x16 理论双向聚合”与“GPU 单向 H2D 有效带宽”写成同一指标。

### 2.2 Root Complex 与 NUMA

GPU 和 HCA 若位于同一 PCIe switch/Root Complex，GPUDirect 路径通常更短；若跨 CPU socket，流量可能经过 CPU 间互连；某些平台不支持跨 Root Complex 的 P2P。CUDA GPUDirect 文档把 PCIe 拓扑距离列为核心设计条件。[NP35][NP46]

进程也要匹配 NUMA：负责提交、网络进度和数据准备的 CPU 线程应靠近相关 GPU/HCA。否则即使 GPU-HCA DMA 很直接，控制路径、队列和主机内存仍可能跨 socket。

### 2.3 PCIe switch 与 oversubscription

PCIe switch 可扩展端点数并提供 P2P，但上行总带宽可能低于所有下行之和。GPU、NIC 和 NVMe 同时满载时，上行 oversubscription 会暴露。系统 block diagram 应标出每条上行，而不是只列端口数量。

### 2.4 ACS、IOMMU 与 ATS

ACS 可把 P2P 请求重定向到 Root Complex，影响直接路径；IOMMU 提供地址转换与隔离，但不合适配置会阻碍 GPUDirect。虚拟机通常依赖 ACS，不能简单关闭；NCCL 官方建议在相应虚拟化场景由 NIC 使用 ATS，并确认容器/VM 看到正确 `/sys` PCI 拓扑。[NP46][NP63]

生产环境不应照抄“用 `setpci` 关 ACS”而忽略安全与虚拟化。应先确认平台/IOMMU/驱动支持矩阵，评估隔离影响，并通过受支持 BIOS/OEM 配置变更。

## 三、BAR、映射与 P2P

PCIe BAR 将设备资源暴露到系统地址空间。GPU 显存的可映射窗口、Resizable BAR、驱动页表与 IOMMU 共同影响 CPU/第三方设备访问。GPUDirect RDMA 需要把 GPU 内存页注册并映射给 peer device，不能把任意 CUDA 指针直接交给 NIC 就假设生效。[NP35]

CUDA P2P 流程通常包括：查询 `cudaDeviceCanAccessPeer`，在上下文中启用 peer access，然后使用 P2P copy 或远端指针。支持矩阵受系统拓扑、MIG、虚拟化与驱动影响。[NP37]

### 3.1 数据可达与性能是两次验收

第一步验证正确性：peer access 是否可启用、数据是否一致。第二步验证路径：带宽、延迟、双向并发和拓扑是否符合预期。若驱动回退到主机 staging，程序仍可能给出正确结果，却消耗额外 CPU/内存带宽。

## 四、NVLink：GPU 高带宽邻域

NVLink 是 NVIDIA 的高速设备互连，不替代 PCIe 的通用枚举和 I/O 生态。不同代 NVLink 的链数、每 link 速率、连接对象和一致性能力不同；必须按具体 GPU/系统读取。[NP30]

### 4.1 直连 NVLink

早期 P100/V100/A100 系统可把 GPU 以 mesh/cube 等拓扑直连。任意两 GPU 可能有不同跳数或链数，NCCL 会根据拓扑组织 ring/tree。`nvidia-smi topo -m` 可展示 GPU、NIC、CPU affinity 与 NVLink/PCIe 关系。[NP15][NP16][NP18][NP38]

### 4.2 NVSwitch

NVSwitch 把多个 GPU 连接成交换域，减轻直连拓扑的不对称。HGX/DGX 8-GPU 系统和 NVL72 的交换规模不同；GB200/GB300 使用 9 个 NVLink switch tray，把 72 GPU 组成机柜 L1 域。[NP39][NP41]

NVSwitch 的“全互连”仍受每 GPU 注入带宽、交换端口、消息模式和目标 HBM 控制器限制。All-to-all、AllReduce 和单对单 copy 对 fabric 的压力不同，不能用一个 ping-pong 带宽代表所有集合通信。

### 4.3 NVLink 远端 load/store

GPU 可通过受支持的 P2P 地址直接访问远端显存，这有利于细粒度共享和通信库。但远端延迟/带宽不同于本地 HBM；原子和同步还需要相应内存模型。常用设计是批量化通信或由 NCCL/NVSHMEM 管理，而不是让普通内核无规则地遍历远端内存。

## 五、NVLink-C2C：一致性芯片间互连

NVLink-C2C 面向芯粒和 CPU-GPU superchip 连接，支持 Grace Hopper/Grace Blackwell 的一致性内存协作。它和 GPU-GPU NVLink 名称相近但层级不同：C2C 连接同一超级芯片中的处理器/芯粒，NVLink/NVSwitch 则构建 GPU 邻域或机柜域。[NP28][NP31]

一致性让 CPU/GPU 更容易共享复杂数据结构，减少显式 copy 和软件 cache management，但 CPU LPDDR 与 GPU HBM 仍有不同的本地性。应用应通过 profiler 检查实际访问落点，不应把整个一致性地址空间当成均匀内存。

## 六、CXL：标准能力与 NVIDIA 实现必须分开

CXL 建立在 PCIe 物理层之上，定义 CXL.io、CXL.cache、CXL.mem 等协议，用于设备发现/I/O、缓存一致性和内存语义。[NP34]

“服务器支持 PCIe Gen5”不能推出“支持 CXL.mem”；“CPU 支持 CXL”也不能推出 GPU 显存自动成为 CXL 内存扩展器。讨论 NVIDIA 平台时应列出：CPU/设备的 CXL 版本、支持的设备类型、固件/OS、内存映射、热插拔/RAS 和实际拓扑。若产品数据表未明确，写“未确认”，不从标准能力反推产品实现。

CXL 与 NVLink-C2C/NVLink可以共存：一个面向开放 I/O/内存生态，另一个为 NVIDIA GPU/CPU 提供专用高带宽路径。系统架构师应按设备互操作、带宽、延迟、一致性范围和供应商支持选择，而不是把它们看成单一排行榜。

## 七、GPUDirect RDMA：NIC 到显存的直接 DMA

### 7.1 传统路径

```text
远端 NIC → 主机内存 → CPU/运行时 → cudaMemcpy → GPU HBM
```

数据先落主机缓冲，再通过 PCIe 复制到 GPU。该路径兼容性好，但多一次内存流量和同步，CPU 参与更多。

### 7.2 GPUDirect RDMA 路径

```text
远端 NIC/HCA → PCIe P2P DMA → GPU HBM
```

支持的 NIC/HCA 直接 DMA 到已注册 GPU 内存，减少主机 staging。控制面仍由 CPU/驱动提交 work request、维护队列和处理完成；“direct”不等于 CPU 从系统中消失。[NP35][NP46]

### 7.3 必要条件

- 支持的 GPU、驱动、NIC/HCA、固件与内核模块或 DMA-BUF 路径；
- 合适的 PCIe 拓扑和 IOMMU/ACS 配置；
- GPU 内存注册、pin/mapping 与注册缓存；
- CUDA 与 NIC DMA 的正确同步；
- 容器/VM 获得设备、内存锁定、IPC、`/sys` 拓扑等权限。[NP35][NP63]

### 7.4 为什么“日志写 GDR”仍要测

即使 NCCL 日志显示 GDR，实际吞吐仍可能受 PCIe 降宽、NUMA、NIC rail、交换拥塞或消息尺寸限制。应同时采集 NCCL transport 日志、PCIe link 状态、HCA port counter 和端到端 bus bandwidth。

## 八、GPUDirect Storage：存储到 GPU

GDS 通过 cuFile 与兼容文件系统/块设备路径减少存储数据经 CPU bounce buffer 的复制，让 NIC/NVMe DMA 更直接地服务 GPU 缓冲。[NP36]

但数据预处理、解压、解析、shuffle 和增广可能仍需要 CPU/DPU/GPU kernel；文件系统元数据和小 I/O 也不会因 GDS 自动消失。验收要区分：原始块吞吐、文件系统吞吐、cuFile 读到 GPU 的吞吐、数据加载器有效样本/s 和 GPU 等待时间。

如果 GDS 条件不满足，库可能使用兼容回退路径。正确性不等于 direct path 已生效，应检查 GDS 日志/状态与 CPU 内存带宽。

## 九、七种典型路径

### 9.1 CPU pageable memory → GPU

运行时可能先复制到 pinned staging，再 DMA 到 GPU。适合易用性，不适合大量频繁小拷贝。优化方向是批量化、固定页内存、异步 stream 与双缓冲。[NP26]

### 9.2 CPU pinned memory → GPU

DMA 可直接使用固定页，带宽与异步性更可预测；过量 pin 会影响 OS 内存管理。NUMA 放置仍重要。

### 9.3 同节点 GPU → GPU，经 PCIe

若 P2P 支持，直接传输；否则经 host staging。路径受 switch/Root Complex/ACS 约束。[NP37][NP63]

### 9.4 同域 GPU → GPU，经 NVLink/NVSwitch

适合高频 P2P 和 NCCL 集合通信。需检查链路状态、拓扑、远端 HBM 与通信重叠。[NP30][NP38]

### 9.5 跨节点 GPU → GPU，经 RDMA

GPU buffer 注册给 HCA，HCA 通过 InfiniBand/RoCE 发送，远端 HCA DMA 到目标 GPU。瓶颈可能位于两端 PCIe、NIC、leaf/spine、拥塞控制或目标 HBM。[NP35]

### 9.6 存储 → GPU，经 GDS

NVMe 或网络文件系统数据经兼容 DMA 路径进入 GPU。数据格式若需要 CPU 解码，整体 pipeline 仍可能 CPU-bound。[NP36]

### 9.7 Grace CPU memory ↔ GPU HBM，经 C2C

硬件一致性改善共享指针和异构任务编排，但 placement 决定性能。适合用统一地址表达复杂结构，再将热工作集保留在执行者的本地内存。[NP28]

## 十、带宽记账方法

### 10.1 统一单位

网络常写 Gb/s，内存常写 GB/s。先除以 8，再扣编码/协议/包头，才能与单向 payload 比较。不要把 full-duplex 聚合值当单向吞吐。

### 10.2 最窄链路

对一条路径，粗略上限是各串行段有效带宽的最小值：

`B_path ≤ min(B_storage, B_NIC, B_PCIe, B_NVLink, B_memory)`

若有多 rail 或多 GPU 并行，还要考虑共享上行、交换阻塞与目标端注入率。端点数量乘以单端口速率只给出无共享时的理论和。

### 10.3 延迟与小消息

小消息受软件调用、doorbell、队列、PCIe transaction、网络 hop 和同步支配，峰值带宽无意义。集合通信应在应用实际消息尺寸和并发下测，而非只用 1GB buffer。

### 10.4 双向与争用

PCIe/NVLink/NIC 可全双工不代表所有内部资源完全独立。DMA engine、PCIe switch 上行、HBM 读写、NIC packet processing 和 fabric 都可能争用。用同时双向基准和应用 trace 验证。

## 十一、观测工具与证据链

| 层 | 观测 | 要回答的问题 |
|---|---|---|
| GPU/NVLink | `nvidia-smi topo -m/-p2p`、链路状态、DCGM | P2P 是否允许，拓扑/链路是否健康 [NP38][NP45] |
| PCIe | `lspci -tvv`、BDF、LnkCap/LnkSta、ACS/ATS | 是否降代/降宽，GPU-HCA 距离，重定向是否存在 |
| CUDA | `p2pBandwidthLatencyTest`、profiler | 实际 P2P 路径、copy/远端访问耗时 |
| RDMA | `ibv_devinfo`、`rdma link`、perftest、端口计数器 | HCA/端口状态、GID、RDMA 带宽/错误 |
| NCCL | `NCCL_DEBUG=INFO`、拓扑/NET 日志、nccl-tests | 选择了 P2P/SHM/NET 哪条 transport [NP57][NP60] |
| 存储 | GDS status/log、cuFile samples、文件系统计数器 | direct path 还是 compatibility mode [NP36] |
| 应用 | Nsight Systems/框架 profiler | 计算、copy、collective 是否重叠，瓶颈在哪一层 |

调试变量应短期、可追踪使用。完成定位后删除强制算法/禁用 P2P 等变量，以免配置永久掩盖自动拓扑选择。[NP57]

## 十二、设计决策树

1. **数据是否在同一 GPU？** 是：优化片上/HBM；否：继续。
2. **是否同一 NVLink/NVSwitch 域？** 是：优先 P2P/NCCL，经实测验证；否：继续。
3. **是否同一主机且 PCIe P2P 可用？** 是：使用直接 P2P；否：评估 host staging。
4. **是否跨主机？** 选择 InfiniBand 或 Ethernet/RoCE，验证 GPUDirect RDMA。
5. **数据源是否是存储？** 评估 GDS，同时确认文件系统与预处理链。
6. **是否 Grace 一致性系统？** 用一致性简化共享，但保留 placement 策略。
7. **是否考虑 CXL？** 只依据具体平台正式支持项，不从 PCIe 版本推测。

## 十三、常见误区

- “NVLink 比 PCIe 快，所以系统不需要 PCIe”：错误。GPU/NIC/NVMe 枚举和大量 I/O 仍依赖 PCIe。
- “72 GPU NVLink 域等于 72 GPU 共享 HBM”：错误。需要软件分片/通信，远端访问有成本。
- “RDMA 是一种交换机”：错误。RDMA 是远程内存访问语义/传输能力，可运行于 InfiniBand 或 RoCE。
- “GPUDirect 就是完全零拷贝、零 CPU”：错误。DMA 仍搬数据，CPU/驱动仍有控制面工作。[NP35]
- “CXL 设备都能给 GPU 扩显存”：错误。协议类型、产品实现和软件支持都要确认。[NP34]
- “理论 lane 速率就是 NCCL 带宽”：错误。集合通信还含算法流量放大、协议与同步。[NP60]
- “关闭 ACS 总能提速”：危险。虚拟化/安全依赖 ACS，应按平台支持方案处理。[NP63]

## 十四、验收最小集

1. 导出完整 PCIe tree、GPU/NIC NUMA 与 NVLink 拓扑。
2. 校验每个端点实际链宽/代际，无意外降级。
3. 测 CPU↔GPU pinned copy、每对 GPU P2P、双向 P2P。
4. 测每 HCA/rail RDMA host memory 与 GPU memory，两者对照。
5. 运行单节点与跨节点 nccl-tests，覆盖小/中/大消息。
6. 若用 GDS，比较 direct/compatibility path 与 CPU 使用率。
7. 运行目标模型，确认通信计算重叠和长时间错误计数。
8. 保存 BIOS、IOMMU、ACS/ATS、驱动、固件和拓扑作为基线。

## 十五、结论

PCIe、NVLink、NVSwitch、NVLink-C2C、CXL 和 GPUDirect并不是互相替代的一组总线，它们分别承担通用 I/O、GPU 高带宽邻域、交换域、一致性芯片间连接、开放内存/I/O 协议和直接 DMA 优化。端到端性能来自这些层的正确拼接；最可靠的方法始终是从一个具体缓冲区出发，画出它实际经过的每一跳并测量最窄处。
