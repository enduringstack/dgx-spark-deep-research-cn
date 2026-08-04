# NVIDIA GPU 内存系统：从寄存器、HBM 到一致性统一内存

> 本文把“内存”拆为编程可见空间、片上层级、封装显存、虚拟内存、一致性与多 GPU 远端访问。核心原则：**同一地址空间不等于同一物理介质，一致性不等于相同延迟，能访问不等于适合频繁访问。**

## 一、先区分六种经常混用的“统一”

| 术语 | 实际含义 | 是否自动消除搬运 | 典型例子 |
|---|---|---|---|
| Unified Virtual Addressing（UVA） | CPU/GPU 指针处在统一虚拟地址视图 | 否 | CUDA 64 位进程中的主机与设备指针 |
| Unified Memory / managed memory | 运行时和驱动管理可由 CPU/GPU 访问的分配与页放置 | 否，可能迁移或远端访问 | `cudaMallocManaged` [NP27] |
| 物理共享内存 | CPU/GPU 访问同一组 DRAM | 可减少显式副本，但仍有缓存/带宽成本 | GB10 的 128GB LPDDR5x [NP23] |
| 硬件一致性 | 互连维护参与者的缓存/内存一致视图 | 不消除延迟和争用 | Grace Hopper NVLink-C2C [NP28][NP31] |
| P2P 可访问 | 一个 GPU 能直接访问另一个 GPU 显存 | 只绕过主机 staging | NVLink 或受支持 PCIe P2P [NP37] |
| 逻辑内存池 | 软件把分片张量/对象呈现为统一资源 | 仍有远端通信 | 张量并行、参数分片、分布式 KV cache |

把这些概念分开，才能解释为什么“总共有 8×80GB”不代表单个未修改 CUDA 分配可以获得 640GB，也能解释为什么共享 128GB 的 GB10 容量较大，却没有 HBM GPU 的 TB/s 级近端带宽。

## 二、CUDA 编程模型中的内存空间

CUDA 将寄存器、local、shared、global、constant、texture 等空间赋予不同作用域、寿命、缓存路径和访问规则。[NP25]

### 2.1 寄存器

寄存器是每线程的最快状态存储，数量有限。寄存器使用过多会降低可同时驻留的 warp/block 数；编译器无法保留的值可能 spill 到 local memory。所谓 local 是线程私有的地址语义，物理上通常位于设备内存并经过缓存，不是“每线程片上 SRAM”。[NP25]

优化时不能只追求最少寄存器。强行降低寄存器上限可能增加 spill，使 HBM 流量反而上升。应结合 occupancy、指令依赖、实际延迟隐藏和 profiler 的 local load/store 指标判断。

### 2.2 Shared memory 与 L1

Shared memory 是一个 thread block 内显式管理的片上空间，适合数据复用、tile、归约与线程协作。现代架构常让 L1/shared 使用同一片物理资源并支持容量划分，但二者语义不同。bank conflict、对齐和同步决定它能否接近高带宽。[NP25][NP26]

使用 shared memory 的价值不是“它比 global 快”这一句，而是把会重复读取的 global 数据只加载一次，再由 block 内线程复用。若没有复用，额外搬运和同步可能得不偿失。

### 2.3 L2 与 global memory

Global memory 是所有线程可见的设备地址空间，通常落在 HBM/GDDR/LPDDR；L2 是跨 SM 的共享缓存，也是原子、P2P 与内存一致性路径的重要汇合点。访问性能由合并程度、缓存命中、分区分布、读写比和并发共同决定。[NP25][NP26]

标称显存带宽是控制器总上限。一个内核的有效带宽应以实际读写字节除以时间估算，并结合 profiler 检查请求合并、缓存命中和吞吐利用。ECC、地址模式和功耗状态都会造成差异。

### 2.4 Constant 与 texture/read-only 路径

Constant memory 对 warp 内广播式访问有利；线程读取不同地址时可能串行化。Texture/read-only 路径提供特定缓存局部性、寻址与采样功能。现代编译器和统一缓存让边界比早期架构更灵活，但语义与访问模式仍决定收益。[NP25]

## 三、HBM、GDDR 与 LPDDR 的系统权衡

### 3.1 HBM

HBM 通过先进封装和宽接口提供高带宽，常见于 P100/V100/A100/H100/H200/B200/B300 等高端计算产品。它适合高算术吞吐需要持续供数的训练与 HPC，但容量、成本、封装和散热共同限制系统设计。[NP15][NP16][NP18][NP19][NP20]

HBM2、HBM2e、HBM3、HBM3e 是存储器代际，不足以单独确定产品带宽。堆栈数量、总线、速率、控制器和 SKU 屏蔽都会改变结果。对比时应使用具体 GPU 数据表，而不是给内存代际贴一个固定数字。

### 3.2 GDDR

GDDR 适合标准 PCIe 板卡与广泛服务器生态。T4 的 16GB GDDR6/320GB/s/70W 是一个典型的推理密度组合；某些视觉和推理卡会用更大 GDDR 容量换取成本、板卡设计和媒体能力优势。[NP17][NP24]

GDDR 产品不等于低端，HBM 产品也不自动适合所有任务。视频转码、渲染和中等规模推理可能受媒体引擎、容量或功耗限制，而非纯 HBM 带宽。

### 3.3 LPDDR 与一致性 SoC

DGX Spark 的 GB10 使用 128GB coherent unified LPDDR5x，CPU 与 GPU 动态共享，不设传统离散 GPU 固定 framebuffer carve-out，官方带宽为 273GB/s。[NP23]

它的主要收益是容量灵活和编程/数据准备便利：CPU 可在同一一致性内存系统上处理数据，GPU 直接访问；代价是 CPU 与 GPU 争用同一带宽，且绝对带宽低于数据中心 HBM。集成 GPU/SoC 的缓存一致性、I/O 一致性和内存类型仍取决于具体平台，不能把一种 Tegra/Grace/GB10 的规则无条件套给另一种系统。[NP32] 大模型“能装入”与“达到高 tokens/s”必须分别验证。

## 四、虚拟内存、页迁移与超额订阅

Managed memory 让分配可被 CPU/GPU 访问。离散 GPU 系统可能在首次访问时产生页故障并迁移页面，也可使用预取和访问建议改善放置；在支持并发访问的系统中，也可能出现远端访问或超额订阅。[NP27]

### 4.1 页迁移为什么会抖动

若 CPU 与 GPU 轮流写同一批页面，页面可能来回迁移；随机访问会放大故障与小粒度迁移；工作集超过显存时，驱逐和回迁可能形成 thrashing。统一内存解决的是可编程性与可访问性，不违反带宽和容量物理规律。

### 4.2 可操作优化

1. 在阶段边界使用 `cudaMemPrefetchAsync` 把已知工作集放到下一执行者附近。
2. 用访问建议表达 read-mostly、preferred location 或 accessed-by 意图，但以 profiler 验证。
3. 避免 CPU/GPU 高频写同一 cache line/page。
4. 对规则大批量传输，显式异步 copy 可能更可预测。
5. 将内存峰值、页故障、迁移字节和内核 stall 一起记录，而非只看是否 OOM。[NP27]

## 五、Grace Hopper/Blackwell 的一致性内存

Grace Hopper Superchip 通过 NVLink-C2C 连接 Grace CPU 与 Hopper GPU，提供高带宽一致性路径。GPU 可访问 CPU LPDDR，CPU 也可访问 GPU HBM；统一地址与一致性降低显式数据编排负担。[NP28][NP31]

但 HBM 与 LPDDR 仍是不同物理层级。Hopper 对本地 HBM 的带宽/延迟与通过 C2C 访问 Grace 内存不同。合理的软件会把高复用、带宽敏感数据放在 HBM，把更大或 CPU 主导的数据放在 LPDDR，并利用硬件一致性简化共享，而不是假设所有字节等价。

GB10 也是 CPU/GPU 一致性系统，但具体内存控制器、带宽、功耗和产品目标与 Grace Hopper 不同。不能因两者都称“coherent unified memory”就互换性能模型。[NP23][NP28]

## 六、多 GPU：NVLink 能访问远端，不等于免费内存池

### 6.1 PCIe/NVLink P2P

CUDA 可查询设备对是否支持 peer access，并显式启用。数据可通过 P2P copy 或远端 load/store 传输；实际路径可能是 NVLink，也可能是主板允许的 PCIe P2P。[NP37]

远端访问通常慢于本地 HBM，且会占用互连和远端内存控制器。算法应尽量做大粒度通信、重叠传输与计算、保持参数/激活局部性，而不是把远端指针当本地指针密集随机访问。

### 6.2 NVSwitch 域

NVSwitch 为多 GPU 提供交换连接，让 NCCL 和 P2P 不必局限于直连环。GB200/GB300 NVL72 通过 9 个交换托盘把 72 GPU 组织成机柜级 NVLink 域。[NP39][NP41]

这仍然不意味着一个传统 `cudaMalloc` 自动跨 72 GPU 分配。软件需要显式分片、对称内存、NVSHMEM、分布式框架或特定统一内存能力来组织远端资源。故障和性能也必须区分本地 HBM、NVLink 交换路径与跨机柜 NIC 路径。

### 6.3 张量并行与容量

张量并行把权重/激活分片到多个 GPU，能突破单 GPU 容量，但每层可能产生 AllReduce/AllGather/ReduceScatter。流水线并行减少部分高频集合通信，却引入 stage 气泡和负载平衡问题；专家并行会引入 all-to-all。所谓“聚合显存”总是伴随一种通信图。

## 七、MIG：把内存带宽与计算故障域一起切分

MIG 在支持的 GPU 上把 SM、显存分区、L2/cache 路径等资源组织为隔离实例，帮助多租户获得更可预测的容量和故障边界。[NP29]

使用 MIG 前需核对：GPU 型号与固件是否支持、允许的 profile 组合、实例间 P2P/媒体能力、重配置是否需要停机、容器调度如何表达 profile、DCGM 指标按物理 GPU 还是实例采集。MIG 不是软件任意百分比分割，也不是所有 workload 的最佳利用方式。

## 八、DMA、BAR1 与 GPUDirect

离散 GPU 显存可通过 PCIe BAR 映射窗口暴露给 CPU 或第三方设备。GPUDirect RDMA 允许支持的 NIC/HCA DMA 到 GPU 显存，减少经主机 bounce buffer 的一次或多次复制；GPUDirect Storage 让兼容存储路径更直接地与 GPU 缓冲交互。[NP35][NP36]

“零拷贝”是容易误导的简称。数据仍由 DMA 引擎在链路上传输，内存仍需注册/钉住，GPU 与 NIC 必须满足同步和可见性规则，拓扑/IOMMU/ACS 会影响路径。正确表述是“避免不必要的 CPU staging 和复制”。[NP35]

### 8.1 内存注册缓存

RDMA 需要把内存注册给设备。注册/取消本身昂贵，生产通信库通常缓存注册结果。缓存必须处理虚拟地址复用、释放回调和安全边界；盲目长期 pin 大量内存会挤压系统可用内存。[NP46]

### 8.2 同步语义

GPU kernel、CUDA copy 和第三方设备 DMA 对同一显存的可见性必须通过受支持 API/同步点建立。CPU 看见某个操作提交，不代表 NIC 写入已经对后续 GPU kernel 可见。竞态可能表现为偶发数据错误，而不只是性能下降。[NP35]

## 九、容量与带宽模型

### 9.1 容量预算

`可用容量 = 标称容量 - 驱动/显示保留 - 常驻上下文 - 框架池 - 通信缓冲 - 安全余量`

训练再加入权重、梯度、优化器、激活和临时工作区；推理加入权重、KV cache、激活、CUDA graph 和批处理暂存。框架内存池可能“已保留但未使用”，操作系统页缓存也可能被回收，因此单一时刻的 free 数值需要结合分配器指标理解。

### 9.2 Roofline 思路

算术强度 `I = 运算量 / 从慢层级搬运的字节数`。若 `I × 有效内存带宽` 低于可达计算吞吐，内核偏带宽受限；反之偏计算受限。关键是“从哪一层搬多少字节”：L2 命中时不应全部计入 HBM，跨 NVLink/RDMA 时还要分别计算互连强度。

### 9.3 多层最短板

端到端吞吐近似受以下最慢阶段限制：

`存储读取 → CPU/解压 → PCIe/C2C → HBM → GPU 计算 → NVLink 集合通信 → RDMA 跨节点 → 写回`

流水化可重叠阶段，但不能让每个阶段的资源消耗消失。应同时测 GPU 活跃度、HBM 吞吐、PCIe/NVLink 计数器、NIC 端口利用、CPU 使用和存储带宽。

## 十、常见症状与定位

| 症状 | 可能原因 | 首要验证 |
|---|---|---|
| 显存未满却 OOM | 连续块/碎片、workspace 峰值、分配器保留、MIG 边界 | 框架 memory snapshot、实际 profile |
| Unified Memory 突然变慢 | 页迁移、超额订阅、CPU/GPU 乒乓访问 | GPU page fault、迁移字节、prefetch 实验 |
| 多 GPU 总容量够仍无法加载 | 应用没有分片、单 rank 复制完整权重、临时峰值 | 每 rank 分配时间线与分片配置 |
| NVLink 存在但收益小 | 远端细粒度访问、通信未重叠、局部性差 | `nvidia-smi topo`、NCCL/应用 trace [NP38] |
| GPUDirect 回退 | 拓扑、ACS/IOMMU、驱动、DMA-BUF/peermem、容器权限 | NCCL 日志、P2P/RDMA 微基准 [NP46][NP63] |
| GB10 大模型很慢 | 容量可放下但 LPDDR 带宽/计算不足、CPU/GPU 争用 | 内存带宽、Tensor 利用、量化内核覆盖 |
| MIG 实例抖动 | profile 不合适、共享 CPU/NIC/存储瓶颈 | 实例级 DCGM + 主机/网络指标 [NP29][NP45] |

## 十一、验证清单

1. 画出物理内存：CPU DRAM/LPDDR、每 GPU HBM/GDDR、NIC/DPU 本地内存、NVMe。
2. 画出地址与一致性：UVA、managed、C2C coherent、P2P、RDMA registration。
3. 对每个大对象记录 owner、生命周期、读写方、目标层级和迁移/通信频率。
4. 用真实 shape 测 HBM 有效带宽、L2 命中和 shared bank conflict。[NP26]
5. 压测峰值 batch/context，留出通信与临时工作区余量。
6. 多 GPU 分别测单向 P2P、双向 P2P、集合通信与应用 trace。
7. 跨节点确认注册、DMA 路径和同步正确性，不把能跑当作已启用 GPUDirect。[NP35]
8. 对统一内存做冷启动、热稳态、超额订阅和 CPU/GPU 交替访问四组实验。
9. 对 MIG 记录 profile、GI/CI 拓扑、调度标签和重配置流程。[NP29]
10. 升级驱动/CUDA 后重跑内存正确性与性能基线。

## 十二、结论

NVIDIA 内存系统的真正价值在于多层协作：寄存器和 shared 提供线程局部复用，L2/HBM/GDDR/LPDDR承载不同容量与带宽，虚拟内存改善可编程性，NVLink-C2C 提供一致性，NVLink/NVSwitch 扩展 GPU 邻域，GPUDirect 把 NIC/存储带入 DMA 路径。任何一层的“统一”都没有消灭物理距离；优秀的系统设计是在统一语义下仍然尊重数据局部性。
