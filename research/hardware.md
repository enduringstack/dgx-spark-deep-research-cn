# NVIDIA DGX Spark：硬件、系统架构与性能边界

> 本章资料截止：2026-08-04（Asia/Shanghai）。<br>
> 适用对象：NVIDIA DGX Spark Founders Edition；凡涉及“GB10 合作伙伴系统”的结论均另行注明。<br>
> 引用格式：`[Hxx]` 对应 [sources-hardware.md](sources-hardware.md) 的来源台账。<br>
> 证据标签：**[事实]** = 有所列一手资料直接支持；**[推断]** = 由公开数值计算或由架构关系推出；**[实测]** = 必须在具体机器、软件版本和负载上测量。本章没有把作者未执行的测试伪装成实测结果。

章节路线：结论与证据口径（1–2）→ 核心规格和 SoC（3–6）→ 统一内存、存储与 I/O（7–9）→ ConnectX-7 与多机（10–11）→ 机械、电源、性能（12–13）→ 场景、验收、运维和选购（14–19）→ 证据索引与结论（20–23）→ 容量、命令、报告、术语附录（A–E）。

---

## 1. 先给结论：它是什么，又不是什么

NVIDIA DGX Spark 是一台围绕 **GB10 Grace Blackwell Superchip** 构建的小型桌面 Arm64 AI 系统。它把 20 核 Arm CPU、Blackwell 集成 GPU、128GB CPU/GPU 一致性统一内存、NVMe、ConnectX-7 高速网卡和消费级桌面 I/O 放进约 15cm 见方、5.05cm 高的机箱中。它真正罕见的价值，不是“桌面上出现了数据中心 GPU 的全部峰值”，而是单个地址空间里能让 CPU 与 GPU 共享相对大的 128GB LPDDR5x，同时保留完整 CUDA 软件路径和 200Gb/s 级多机网络。[H01][H02][H03]

理解这台机器必须同时抓住五个边界：

1. **容量大，但带宽不是 HBM 级。** 128GB 很适合“以前因显存容量而根本启动不了”的模型；273GB/s 则决定了大批密集推理很可能首先碰到内存带宽，而不是宣传页上的 FP4 Tensor 峰值。[H01][H02]
2. **“1 PFLOP”是有条件的理论值。** 官方脚注明确限定为 FP4、使用稀疏性时的理论 Tensor 性能。它不等于 FP16、BF16、FP32、CUDA core 峰值，更不等于 LLM 每秒 token 数。[H01][H02]
3. **统一内存不是 128GB 独占显存。** CPU、GPU、OS、显示保留、page cache、网络缓冲、容器和应用都从同一物理 DRAM 池取资源。容量可共享是优势，资源争用也是真实代价。[H03][H08][H09]
4. **双机不是一块 256GB 的硬件 UMA GPU。** 两台机器合计有 256GB 物理内存，但跨机数据经 ConnectX-7 Ethernet/RoCE 与软件通信；需要张量并行、流水并行、FSDP、MPI/NCCL 等显式分布式策略。故“能放 405B”不代表应用可以无修改地看到 256GB 连续 `cudaMalloc` 空间。[H04][H05][H11]
5. **Arm64 是系统属性，不是包装细节。** 原生 CUDA 内核可以很快，但宿主依赖、预编译 wheel、x86-only 容器、闭源插件、手写 AVX/AVX-512 都可能成为迁移阻力。购买前的软件清单核验，与看算力表同样重要。[H13][H14][H18]

用一句采购语言概括：**DGX Spark 是“容量优先、低功耗、CUDA 原生、可双机/多机扩展”的个人 AI 开发节点，不是桌面版 H100/H200/B200，也不是依靠峰值数字就能替代数据中心训练集群的通用服务器。**

---

## 2. 证据口径与阅读约定

### 2.1 为什么要区分事实、推断和实测

硬件文章最常见的错误，不是抄错一个型号，而是把不同证据层级混在一起。例如：官方说“最高 1 PFLOP”，这是带精度与稀疏条件的规格事实；用 1 PFLOP 除以模型参数量估算 token/s，是高度简化的推断；在某一版 TensorRT-LLM 下对具体模型测出的 token/s 才是实测。三者可以同时有价值，但绝不能互相替代。

本章使用以下规则：

- **[事实]** 只写官方明确披露且能在来源中定位的参数。不同官方页面冲突时，以更专门、更晚更新的文档为主，同时记录冲突。
- **[推断]** 必须公开公式、单位和假设。推断只能说明数量级、瓶颈方向或上界，不冒充承诺值。
- **[实测]** 只给出建议方法、应记录的环境和验收门槛。本章没有可接触的 DGX Spark 样机，因此绝不写“我们测得”。若引用 NVIDIA 自己的测试，只称“厂商测试/官方称”，并列明口径缺失。

### 2.2 “未公开”不是“没有”

若 NVIDIA 没有公开 GB10 的 SM 数量、各精度峰值、SSD 固定料号或风扇曲线，本章写“未公开/待验证”，而不从相近桌面 GPU、Jetson、GB200 或网上截图反推。尤其不能把整个 Blackwell 家族的 2080 亿晶体管、双 reticle die、10TB/s die-to-die 等参数强行套给 GB10；Blackwell 是架构家族，GB10 是面向这类紧凑系统的具体 SoC。[H12]

### 2.3 Founders Edition 与 OEM GB10 系统

DGX Spark 是 NVIDIA 自有 Founders Edition 的产品名；市场还有 Acer、ASUS、Dell、GIGABYTE、HP、Lenovo、MSI 等 GB10 系统。它们可能共享 GB10、128GB 和核心 CUDA 能力，却未必共享机箱、SSD、无线、端口布置、电源、散热、BIOS、支持期或更新节奏。NVIDIA 发行说明明确指出其中列出的系统版本只适用于 Founders Edition，合作伙伴系统更新不一定同步。[H09][H24]

因此，后文任何涉及尺寸、噪声、P4242 型号、240W 原装适配器、净空、4TB SSD、接口位置的结论，都默认只对 Founders Edition 成立。比较 OEM 时应重新收集对应厂商的数据表与维护政策。

---

## 3. Founders Edition 核心规格总表

| 子系统 | 官方规格 | 证据状态 | 关键解读 |
|---|---|---|---|
| SoC | NVIDIA GB10 Grace Blackwell Superchip | **[事实]** [H01][H02] | CPU、GPU 与其他引擎高度集成，不能按“可更换 CPU + 独立显卡”思路升级 |
| CPU | 20 核 Armv9.2：10×Cortex-X925 + 10×Cortex-A725 | **[事实]** [H01][H03] | 异构 P/E 核；吞吐、线程绑定和编译目标会影响结果 |
| CPU 拓扑 | 两个簇；每簇 5 个 X925 + 5 个 A725 | **[事实]** [H03] | 跨簇共享与同步代价需要 profile，不应把 20 核视作完全等价 |
| CPU 缓存 | X925 每核 2MB L2；A725 每核 512KB L2；P 簇 16MB L3、E 簇 8MB L3 | **[事实]** [H03] | 适合依据线程类型做亲和性与数据分块 |
| GPU | 集成 Blackwell；第五代 Tensor Core、第四代 RT Core | **[事实]** [H01][H02] | 具体 SM/Tensor/RT Core 数量未在专属规格中公开 |
| CUDA cores | 6144 | **[事实]** [H02] | 不能仅凭该数与不同架构产品横向推速度 |
| AI 峰值 | 最高 1000 TOPS / 1 PFLOP，FP4 且使用稀疏性 | **[事实]** [H01][H02] | 是理论窄精度稀疏 Tensor 峰值，不是通用 FLOPS |
| 系统内存 | 128GB LPDDR5x，一致性统一内存、动态共享 | **[事实]** [H01][H03] | 不存在固定“CPU 多少、GPU 多少”的静态切割，但系统仍占用容量 |
| 内存接口 | 256-bit，16 channels；4266MHz/8533MT/s | **[事实]** [H02] | 4266 与 8533 是基准时钟和等效传输率表达，不是两套配置 |
| 内存带宽 | 273GB/s | **[事实]** [H01][H02] | CPU、GPU 和其他引擎共享；不是每个单元各有 273GB/s |
| 显示保留 | 2GB 默认；2026-07 起 BIOS 可切到 4GB | **[事实]** [H09] | 头less/appliance 场景通常无需增加；会减少一般工作负载可用量 |
| 存储 | Founders 产品页 4TB NVMe M.2 SED；平台指南写 1TB 或 4TB | **[事实]** [H01][H02] | 不同渠道/合作伙伴可能不同；SSD 性能、TBW、SED 标准未公开 |
| 高速网络 | ConnectX-7，两个 QSFP 物理口，每口最高 200Gb/s，Ethernet 模式 | **[事实]** [H04] | 支持 RoCE 接口；双机受支持拓扑只用一根线，不能按 2×200G 聚合宣传 |
| 常规有线网 | 1×RJ-45，10GbE | **[事实]** [H01][H02] | 管理、数据集传输、互联网出口可与 CX-7 网络分离 |
| 无线 | Wi-Fi 7；Bluetooth 5.4 | **[事实]** [H01][H02] | 早期 Porting Guide 写 BT 5.3，属于文档版本差异；实际以出货固件核验 |
| USB | 4×USB-C；其中一个用于系统供电；USB-C 总输出 30W | **[事实]** [H02][H06] | 端口逐口数据速率/供电矩阵未完整公开，采购坞站前应实机验证 |
| 显示 | HDMI 2.1a；最多 3×USB-C DisplayPort Alt Mode；HDMI 多声道音频 | **[事实]** [H01][H17] | “最多三路”不等于任意分辨率/刷新率组合都可同时成立 |
| 视频引擎 | 1×NVENC、1×NVDEC | **[事实]** [H01][H02] | 编解码格式与并发能力须按驱动/API 查询，不能由“一个引擎”直接换算路数 |
| Copy engines | 2 | **[事实]** [H02] | 可支持传入/传出重叠，但实际重叠受依赖、内存与 runtime 约束 |
| 外置电源 | 240W；48V DC/5A | **[事实]** [H01][H06] | 只能用随附/批准适配器；同为 240W 的第三方 PD 适配器也未被官方认可 |
| GB10 TDP | 140W，含 CPU 与 GPU | **[事实]** [H01] | TDP 是散热设计指标，不等于插座固定功耗 |
| 监管功耗 | 233.2W 最大、38.0W idle、4.1W off（230V/50Hz 标准测试） | **[事实]** [H06] | 是标准方法申报值；具体负载与电价需本地实测 |
| 尺寸 | 150mm L × 150mm W × 50.5mm H | **[事实]** [H01][H02] | 机身小，但后方线缆和散热净空使实际占地显著增加 |
| 重量 | 1.2kg | **[事实]** [H01][H02] | 不含电源砖、线材、交换机或外置存储 |
| 工作环境 | 理想 5–30°C；10%–90% RH 非凝露 | **[事实]** [H02] | 高温密闭柜内不是官方“理想”部署条件 |
| 推荐净空 | 前 10cm、左右各 2cm、后 40cm | **[事实]** [H07] | 后方 40cm 同时服务散热、USB-C 电源、HDMI、网线与 QSFP 弯曲空间 |
| 噪声 | 25°C 最大 GPU stress：LWA,m 35dB；LpA,m 29dB；idle 分别 19/13dB | **[事实]** [H01] | 声功率与操作者位置声压不是同一个量；实际房间感受需复测 |
| 单机模型口径 | 最多 200B；微调宣传页写最多 70B | **[事实]** [H01][H02] | 强依赖精度、量化、上下文、优化器和并行策略；不是所有 200B 都能实用运行 |
| 双机模型口径 | 官方称最多 405B；合计 256GB | **[事实]** [H02][H11] | 是分布式系统容量，不是跨机单一硬件 UMA |

### 3.1 规格表之外最重要的“空白”

公开规格没有给出如下关键数据：GB10 的 SM/Tensor Core/RT Core 精确数量；FP32/TF32/FP16/BF16/FP8/INT8 完整峰值；NVLink-C2C 绝对带宽；SSD 固定料号、顺序/随机性能与 TBW；持续满载频率和温度曲线；USB-C 每口带宽矩阵；Wi-Fi 7 空间流/MLO 细节；多路显示组合表；NCCL 集合通信绝对基线。这些空白会直接影响工程判断，因此后文凡涉及它们都转化为验收测试，而不填入猜测值。

---

## 4. 系统架构：从“独显工作站”切换到 SoC 思维

### 4.1 逻辑方框图

下面是基于公开关系的逻辑图，不表示物理 die floorplan，也不暗示未公开带宽：

```text
                         ┌───────────────────────────────────────┐
                         │       GB10 Grace Blackwell SoC        │
                         │                                       │
                         │  ┌──────────────┐  ┌───────────────┐ │
                         │  │ 20-core Arm  │  │ Blackwell iGPU│ │
                         │  │ 10 X925      │  │ 6144 CUDA     │ │
                         │  │ 10 A725      │  │ Tensor / RT   │ │
                         │  └──────┬───────┘  └───────┬───────┘ │
                         │         │ coherent access   │         │
                         │         └────────┬──────────┘         │
                         │          NVLink-C2C / SoC fabric      │
                         └──────────────────┬────────────────────┘
                                            │
                              128GB LPDDR5x unified pool
                             256-bit, aggregate 273GB/s
                                            │
              ┌───────────────┬─────────────┼──────────────┬──────────────┐
              │               │             │              │              │
         NVMe M.2 SED     USB-C/Display  HDMI 2.1a      10GbE/Wi-Fi   ConnectX-7
                                                              │        dual QSFP
                                                              │     2× PCIe Gen5 x4
                                                              │     to SoC (public)
```

**[事实]** CPU 与 iGPU 共享 128GB 统一物理内存，且没有传统 iGPU 常见的固定 carve-out；分配可以动态变化。[H03]<br>
**[事实]** NVLink-C2C 的通用目标是为 CPU/加速器提供高带宽、cache-coherent 传输和原子操作支持；DGX Spark 被列为使用该技术的产品。[H20]<br>
**[未公开]** GB10 内部各客户端到 DRAM 的仲裁策略、C2C 绝对带宽、CPU/GPU coherence latency 和 QoS 优先级。因而，不能仅凭“一致性”断言 CPU 与 GPU 同时流式访问时各自都可维持 273GB/s。

### 4.2 为什么统一地址空间会改变编程与性能

传统 x86 工作站常有两套容量：CPU DDR 与独显 VRAM。把数据送到 GPU 往往需要 PCIe copy，VRAM 放不下便必须切片、offload 或换卡。DGX Spark 的 CPU 和 iGPU 共享物理 DRAM，理论上可减少重复副本与显式跨 PCIe 搬运。对频繁由 CPU 预处理、GPU 消费的张量，减少复制可以降低延迟、简化数据管线，并让 GPU 使用接近整机的内存池。[H03]

但“零拷贝”不是“零成本”。同一个 cache-coherent 地址并不保证：

- CPU 与 GPU 对该数据的访问时延相同；
- 所有页面在任何时刻都位于最优状态；
- cache maintenance、同步、缺页、首次触碰不花时间；
- CPU 与 GPU 并发读写不会争用 DRAM 与互连；
- 框架不会因自身策略再创建一份临时缓冲；
- Python/容器/第三方库会正确报告可用容量。

因此 UMA 的核心收益是“可访问性与容量池化”，性能收益则依赖访问模式。最理想的情况是减少一次原本不可避免的大副本；最差的情况是算法在同一有限带宽上制造更多随机访问与同步，反而无法发挥 Tensor Core。

### 4.3 NVLink-C2C 不是背板 NVLink，也不是双机连接

“NVLink”一词容易造成三种混淆：

- DGX Spark 内的 **NVLink-C2C** 是 SoC 内/封装级的 CPU—GPU 一致性互连概念；
- 数据中心多 GPU 系统的 **NVLink/NVSwitch** 用于 GPU scale-up，拓扑和带宽完全不同；
- 两台 DGX Spark 之间走的是 **ConnectX-7 QSFP Ethernet/RoCE**，不是一根外置 NVLink 桥。[H04][H20]

**[事实]** NVIDIA 新闻稿称 GB10 的 NVLink-C2C 可提供“第五代 PCIe 的五倍带宽”。[H10] 这是厂商的相对表述；公开 Spark 专属资料没有给出可审计的绝对单向/双向数字与测试方法。正确写法是保留相对主张并标明来源，而不是自己用 PCIe x16 峰值乘五，制造一个官方从未发布的 GB/s 数字。

---

## 5. CPU 子系统：20 核不等于 20 个同质服务器核

### 5.1 核心与缓存拓扑

GB10 的 CPU 是 Armv9.2-A 混合架构，共 20 核：10 个 Cortex-X925 高性能核、10 个 Cortex-A725 能效核。NVIDIA Porting Guide 进一步说明为两个簇，每簇 5 个 P 核和 5 个 E 核。每个 X925 有 2MB L2，每个 A725 有 512KB L2；P 核簇有 16MB L3，E 核簇有 8MB L3。[H03]

这套拓扑对 AI 工作负载有四个直接影响：

1. 数据加载、tokenization、网络服务、Python runtime 和 CUDA launch 线程可能落到不同类型核心；平均 CPU 利用率不能说明关键线程是否占到适合的核。
2. 20 线程并非必然比 10 线程快一倍。若工作集卡在共享内存带宽、锁或跨簇 cache line，继续加线程可能只是增加争用。
3. P/E 核 L2 容量相差四倍，单线程 tail latency 与 cache-sensitive 预处理会有明显调度敏感性。
4. 跨簇频繁写同一 cache line 容易产生一致性流量。官方优化指南明确提醒避免不同核、尤其不同簇并发写同一 cache line；cache line 为 64 字节。[H13]

### 5.2 Arm64 软件兼容边界

CPU ISA 为 AArch64，而非 x86_64。这对“纯 Python + 官方 Arm64 CUDA 容器”可能很透明，对以下依赖则需要逐项审计：

- 只发布 `manylinux_x86_64` wheel、没有 `aarch64` wheel 的 Python 包；
- 内含 AVX2/AVX-512 intrinsic 或 x86 汇编的 C/C++ 扩展；
- 只提供 x86 Linux 二进制的数据库、向量库、浏览器驱动、模型转换器或许可证守护程序；
- Docker manifest 只有 `linux/amd64` 的镜像；
- 构建脚本把 `uname -m` 之外的架构视为不支持；
- JIT 或 plugin 假定 x86 的 TSO（Total Store Order）；
- 依赖闭源算子但供应商没有 SBSA/Arm64 版本。

**[事实]** 正确编写的多线程程序在 Arm 与 x86 上应保持语义；然而 Arm 是弱内存序，隐藏的数据竞争和错误 barrier 更可能在移植时暴露。[H14] 把某个偶发崩溃简单归咎于“Arm 慢”没有诊断价值，应先用 ThreadSanitizer、原子语义审计、复现测试与 perf/Nsight 定位。

### 5.3 编译目标与 SIMD

DGX Spark 支持 NEON 与 SVE/SVE2。官方资料描述当前 CPU 的向量宽度为 128-bit：P 核每周期最多 retire 六个 128-bit NEON 或 SVE2 操作，E 核为两个；SVE 的优势主要是更丰富的 predication、gather/scatter 与复杂循环向量化能力，而不是在该实现上凭向量宽度无条件超过 NEON。[H15]

编译建议按兼容需求分三档：

- 在同一台 Spark 原生构建：优先 `-march=native`；
- 只面向 GB10 且工具链足够新：LLVM 21 或 GCC 15 起可用 `-mcpu=gb10`，让编译器同时针对 X925/A725 和可选 crypto 扩展优化；
- 需要跨较老 Arm64 系统：至少考虑 `-march=armv8.2-a+rcpc` 等兼容目标，并根据目标环境处理 outline atomics。[H13]

**[实测]** 对 CPU 预处理程序，至少比较四组：默认编译、`-march=native`、固定线程到 P 核、P+E 全核动态调度。记录吞吐、P50/P99、CPU package 功耗、DRAM 带宽和 GPU idle gap。不要只跑一个矩阵乘 microbenchmark，就推断端到端数据管道。

### 5.4 CPU 更适合做什么

GB10 CPU 的价值在于控制面和近数据处理，而不是代替 GPU 做所有数值工作。典型合适任务包括：

- 模型服务调度、HTTP/gRPC、请求合批；
- tokenization、轻量文本解析、RAG 编排；
- 数据解压、格式检查、metadata 管理；
- CUDA kernel launch 与 pipeline control；
- MPI/NCCL 进程协调；
- 低并发后台代理、向量库与缓存；
- 编译 Arm64 扩展和运行 notebook。

需谨慎的任务包括高度依赖 AVX-512 的传统 HPC 内核、庞大 JVM/数据库堆与 GPU 争用内存、全核持续压缩导致 DRAM 饱和、以及在本机同时完成大模型推理和繁重软件编译。统一内存让 CPU 与 GPU 更近，也让“后台任务吃掉前台推理的容量和带宽”更容易发生。

---

## 6. GPU 与 Blackwell：看懂 6144 CUDA Core 和 1 PFLOP

### 6.1 已知与未知

**公开已知：**

- 集成 Blackwell 架构 GPU；
- 6144 CUDA cores；
- 第五代 Tensor Cores、第四代 RT Cores；
- FP4 Tensor 支持；
- 1 个 NVENC、1 个 NVDEC；
- 2 个 copy engines；
- 最高 1000 TOPS/1 PFLOP 的 FP4 稀疏理论 AI 性能。[H01][H02]

**公开未知或不完整：**

- SM 数量及每 SM 配置；
- Tensor Core 与 RT Core 确切数量；
- GPU boost/base clock 和持续频率；
- FP32、TF32、FP16、BF16、FP8、INT8 的完整 dense/sparse 峰值；
- L2 cache 容量；
- ROP/TMU 等图形管线参数；
- MIG、ECC、RAS 功能在 GB10 上的具体暴露矩阵；
- NVENC/NVDEC 的格式、位深、分辨率和并发 session 验证表。

因此，不应从 6144 CUDA cores 乘一个网上流传频率来生成“FP32 xx TFLOPS”；也不应拿核心数直接与 RTX 5090、RTX PRO 6000、L40S 或 B200 做比例。跨架构的 core 定义、时钟、缓存、内存、功耗和 Tensor 数据路径不同。

### 6.2 FP4 与 NVFP4 的意义

四位格式把每个数的存储压得很小，但“FP4 模型”并不意味着所有张量、累加、比例因子、KV cache 和临时缓冲都只占 4 bit。NVFP4 使用 micro-block scaling：官方技术说明举例为每 16 个 4-bit 元素共享高精度 scale，并配合 E4M3 scale、随机舍入和其他量化技术保持精度。[H21] 因此模型文件大小通常大于简单的 `参数数 × 0.5 字节`，运行时占用还会包括：

- per-block scale 与元数据；
- 未量化或较高精度层；
- activation；
- KV cache；
- workspace、CUDA graph、通信 buffer；
- tokenizer、CPU side objects 与框架 cache；
- 训练时 gradient、optimizer state、master weight。

**[事实]** Blackwell 是 NVIDIA 首个原生支持 FP4 的架构家族。[H21]<br>
**[边界]** NVFP4 预训练仍被 NVIDIA 描述为持续研究领域；GB200/GB300 上的研究结果不能直接当成 GB10 训练性能。[H21]<br>
**[结论]** FP4 在 Spark 上最确定的价值，是减小权重与提高支持算子的 Tensor 吞吐潜力；端到端精度和加速幅度必须按模型、量化方案、runtime 与任务验证。

### 6.3 “稀疏性”为什么不能省略

规格脚注明确写明 1 PFLOP 是使用 sparsity feature 的 theoretical FP4 TOPS。[H01] 结构化稀疏通常要求权重满足硬件可加速的模式，并需要框架/内核真正走对应路径。任意模型中存在很多零值，不代表自动获得官方稀疏峰值。若模型是 dense、格式不匹配、算子不支持、shape 太小、batch 太低，Tensor Core 利用率会显著低于峰值。

采购比较时应把“1 PFLOP”拆为四个问题：

1. 是 dense 还是 sparse？——Spark 的 1 PFLOP 脚注为 sparse。
2. 是 FP4 还是常用的 BF16/FP16/FP8？——该数字是 FP4。
3. 是单算子理论峰值还是端到端应用？——理论峰值。
4. 模型/runtime 能否产生对应 kernel？——需软件支持和实测。

只要其中一个条件不成立，1 PFLOP 就不能作为预计吞吐的分子。

### 6.4 Copy engine、NVENC/NVDEC 与并发

两条 copy engines 理论上允许数据向 GPU 传入和传出与计算重叠。[H02] 在统一内存系统中，显式 Host↔Device copy 可能比独显少，但 copy engine 仍可服务 I/O、peer/network staging 和某些异步路径。要获得重叠，需要：

- 独立 CUDA streams；
- 没有错误的全局同步；
- buffer 生命周期与依赖正确；
- 源/目标内存类型适合异步访问；
- 工作量足够大以摊销 launch/scheduling；
- DRAM 与 I/O 没被其他任务耗尽。

单 NVENC/单 NVDEC 是“有硬件视频引擎”的证据，不是“只能一条视频流”或“任意数量流”的证据。实际并发取决于 codec、分辨率、帧率、驱动和 API 限制。摄像头 VLM、视频 RAG 或实时编码项目应先用目标格式做 30–60 分钟稳态压力测试，并同时看 GPU 推理抖动。

---

## 7. 128GB 统一内存：容量、带宽与可分配量

### 7.1 128GB 到底由谁使用

DGX Spark 的 128GB 是整机 coherent unified system memory，而不是“CPU 有 128GB，GPU 另有 128GB”，也不是“GPU 独占 128GB”。至少下列消费者共享它：

- Linux kernel、DGX OS 服务与桌面环境；
- 显示保留内存（2026-07 资料：默认 2GB，可在 BIOS 设 4GB）；
- CPU 应用 heap、page cache、tmpfs；
- GPU 权重、activation、KV cache 与 workspace；
- 容器 runtime、共享内存、JIT cache；
- ConnectX-7、socket、NCCL/MPI 的 buffer；
- 文件读取与模型加载时的临时副本；
- swap 管理和被回收页面的元数据。[H08][H09]

**[推断]** 工程上应把可用于模型的预算写成：

```text
M_model_budget = 128GB
               - M_display_reserved
               - M_OS_and_services
               - M_CPU_runtime
               - M_framework_workspace
               - M_network_and_IO
               - M_safety_margin
```

其中只有 `M_display_reserved` 有公开默认值；其余必须在目标镜像、目标负载上测。建议至少保留 10%–20% 动态余量作为初始验收策略，而不是让“能分配成功”成为生产阈值。这个百分比是运维建议，不是 NVIDIA 官方规格。

### 7.2 为什么 `nvidia-smi` 看起来“不像正常显卡”

官方已知问题指出，在 iGPU 平台上 `nvidia-smi` 可能显示 `Memory-Usage: Not Supported`，即使它还能列 per-process GPU memory。这是因为 iGPU 没有传统独显的 dedicated framebuffer。[H08] 这不表示 GPU 没内存，也不表示监控失效到完全不可用；它表示传统的“VRAM 已用/总量”字段不能原样表达 UMA。

同样，`cudaMemGetInfo` 可能低估最终可分配量：Linux 可回收 page cache，也可将 CPU 页面移入 swap，而 CUDA API 不会把所有潜在回收量算入当前 free。官方建议应用不要只依赖该 API 估计资源。[H08][H13][H22]

但反过来也不能把 `MemAvailable + SwapFree` 都当作高性能 GPU 内存。发生 swap 意味着页面进出 NVMe，延迟和带宽与 DRAM 不是同一数量级；一个“没有 OOM”的作业可能已经因抖动而完全失去交互价值。应同时监控：

- `/proc/meminfo` 的 `MemAvailable`、`Cached`、`SwapFree`；
- `vmstat` 的 `si/so`；
- PSI memory pressure；
- 应用 token latency / step time；
- SSD 读写与温度；
- OOM / driver 日志。

### 7.3 权重容量的一阶估算

对 `P` 个参数、每参数平均 `b` bit 的纯权重，一阶下界是：

```text
M_weights_min(bytes) = P × b / 8
```

由此可得仅用于量级判断的表：

| 参数规模 | 16-bit 纯权重下界 | 8-bit 纯权重下界 | 4-bit 纯权重下界 |
|---:|---:|---:|---:|
| 7B | 14GB | 7GB | 3.5GB |
| 13B | 26GB | 13GB | 6.5GB |
| 32B | 64GB | 32GB | 16GB |
| 70B | 140GB | 70GB | 35GB |
| 120B | 240GB | 120GB | 60GB |
| 200B | 400GB | 200GB | 100GB |
| 405B | 810GB | 405GB | 202.5GB |

全部数值均为 **[推断：数学下界]**，不是模型实际占用。它们尚未包含 scale、embedding 特例、KV cache、activation、workspace 和框架副本。表格说明了为什么：

- 70B 的 16-bit 权重单独就超过 128GB，必须量化/offload/多机；
- 200B 只有在接近 4-bit、低额外开销和严格容量管理下才可能接近单机宣传边界；
- 405B 的 4-bit 纯权重约 202.5GB，理论上落在双机 256GB 总量内，但剩余约 53.5GB 还要容纳两套 OS、runtime、通信、KV cache 与元数据，余量并不宽；
- “模型文件能加载”与“长上下文、高并发、低延迟”是三套不同门槛。

### 7.4 KV cache 为什么会吃掉剩余空间

对标准 decoder-only Transformer，KV cache 大小与层数、KV heads、head dimension、上下文长度、batch/并发和 cache 数据类型近似线性。一个通用表达是：

```text
M_KV ≈ 2 × L × N_kv_heads × D_head × T × B × bytes_per_element
```

其中 `2` 表示 key 与 value，`L` 为层数，`T` 为已缓存 token 数，`B` 为并发序列数。GQA/MQA 会降低 `N_kv_heads`，KV 量化会降低每元素字节；滑动窗口、分页 cache 和 prefix sharing 会改变实际峰值。

**[推断]** 当权重已接近 100GB 时，即使模型“200B 4-bit”理论可装入，长上下文和并发也会很快把余量吃完。采购不能只问“支持多少 B”，还要明确：模型架构、量化格式、最大上下文、并发、KV dtype、是否 speculative decoding、是否启用 CPU/swap offload。

### 7.5 训练与微调的容量不是权重乘一

全参数训练通常还需要 gradient、optimizer state、master weights、activation 和通信缓冲。以常见 Adam 类优化器为例，实际每参数内存可以远高于权重本身；具体取决于 dtype、混合精度、optimizer、ZeRO/FSDP 分片、activation checkpointing 和 offload。不能因为 70B 的 8-bit 权重约 70GB，就推断它可以在单机上全参数训练。

官方产品页将“fine-tune up to 70B”与“inference/model up to 200B”分开写，是重要边界。[H01] 70B 微调应理解为经 LoRA/PEFT、量化、checkpointing 或分布式等适配后的支持场景，而不是 70B 全参数高吞吐训练承诺。官方 2026 playbook 还列出双机 FSDP + LoRA 的 70B 路径，进一步说明并行策略是能力的一部分。[H11]

### 7.6 273GB/s 是全系统资源

273GB/s 是 LPDDR5x 的理论/规格带宽，不是某个应用必达，也不是 CPU 和 GPU 各 273GB/s。[H02][H03] 有效带宽受访问连续性、bank conflict、cache hit、读写比例、ECC/协议开销（具体未公开）、并发客户端、温度/功耗和 kernel 实现影响。

对大模型 decode，若每生成一个 token 都要近似流式读取大部分 dense 权重，最简单的“只看权重”上界是：

```text
tokens/s_upper ≈ 273 GB/s ÷ effective_weight_bytes_per_token
```

例如对 70B 纯 4-bit 权重下界 35GB，算术上界约 `273/35 = 7.8 token/s`；120B 为 `273/60 = 4.55 token/s`；200B 为 `273/100 = 2.73 token/s`。这些全是 **[推断：极简带宽屋顶]**，假定 dense 模型、batch=1、每 token 读取一次全部权重、完全达到 273GB/s、没有 KV/算子/量化开销。真实结果可以因 MoE 只激活部分参数、cache、batching 而方向不同，也会因框架开销和有效带宽不足更低。此表只能用来解释“容量足够不等于交互很快”，绝不能当 benchmark。

---

## 8. 存储子系统：容量明确，性能与维护信息仍不完整

### 8.1 公开规格怎样读

现行 Founders Edition 产品页列 4TB NVMe M.2 with self-encryption；硬件指南的广义组件表写 1TB 或 4TB NVMe M.2 with self-encryption。[H01][H02] 这意味着：

- 4TB 是当前 NVIDIA 自有商品页最明确的零售配置；
- 1TB 可能存在于其他平台、合作伙伴或历史/地区配置中；
- “M.2”说明形态，不自动说明 PCIe 代际、lane 数、2280/22110 长度或热插拔；
- “self-encryption”说明具备自加密属性，不自动证明具体 TCG Opal/Enterprise 版本、FIPS 认证、默认启用、密钥托管或远程擦除能力。

Porting Guide 进一步写“single internal NVMe SSD (M.2 form factor)”。[H17] 因而合理的默认是单内置盘，而不是 RAID、本地双盘或企业热插拔。若数据集、容器镜像、模型权重、build cache 和 swap 共用一盘，容量与写放大要纳入规划。

### 8.2 为什么 4TB 很快会不够

一个实际 AI 开发节点的 4TB 不是纯模型空间。典型占用包括：

- DGX OS、恢复镜像、APT 包和系统日志；
- NGC/Docker 镜像与 layer cache；
- 多种量化格式的同一模型；
- Hugging Face cache、编译 cache、TensorRT engine；
- 原始数据集、清洗中间件、embedding、索引；
- checkpoint、optimizer state、实验产物；
- swap；
- Nsight trace、core dump 与诊断包。

**[推断]** 以 200B 模型为例，FP16 原始权重数学下界 400GB，8-bit 约 200GB，4-bit 约 100GB；若同时保存原始、量化、转换临时文件和一个 checkpoint，单模型项目可能消耗数百 GB。容器层与数据集再叠加，4TB 并非“无限”。

建议实施配额：

- OS/恢复与日志预留独立预算；
- 模型 cache 设置清理策略并记录来源 hash；
- 数据集原始只读、派生数据可重建；
- checkpoint 设保留代数并复制到 NAS/对象存储；
- 不把唯一数据留在内置 SSD；
- swap 的大小与性能目标明确，不让自动扩张掩盖 OOM。

### 8.3 SSD 性能不能从“NVMe”三个字推出

官方没有在已查资料里承诺具体顺序读写、随机 IOPS、TBW、NAND 类型、DRAM cache、掉电保护、温度节流点或固定供应商。因此下列写法都不严谨：

- “一定是 PCIe 5.0 满速”；
- “一定可持续 10GB/s”；
- “SED 等于 FIPS 加密盘”；
- “可以自行更换且不影响保修”；
- “适合长期作为高写入量训练 scratch”。

**[实测]** 到货验收应记录 `lspci -nn`、`nvme list`、`nvme id-ctrl`、固件版本、namespace、温度传感器和健康信息。性能测试应分为空盘短测、80% 容量稳态、持续大文件、随机读、随机写与混合负载；写测试会磨损并破坏数据，必须在可丢弃测试盘/测试文件上进行。至少记录：

- `fio` 版本、iodepth、numjobs、block size、direct I/O、runtime；
- 文件系统与 mount option；
- 测试前占用率、SLC cache 是否已耗尽；
- 平均与 P99/P99.9 latency；
- SSD 温度、throttle、系统功耗；
- 同时运行模型推理时的 token latency 变化。

### 8.4 外置存储与网络存储

四个 USB-C 提供外置存储可能性，10GbE 和 200Gb/s ConnectX-7 提供 NAS/NVMe-oF/RoCE 方向；但 Spark 专属文档没有逐项承诺 USB 数据速率、外置盘启动、特定 Thunderbolt/USB4、ConnectX 存储卸载或 GPUDirect Storage 的完整验证矩阵。[H17][H19] ConnectX-7 家族数据表里的 GPUDirect Storage 与 NVMe-oF 是组件能力，只有在 Spark 的固件、驱动、拓扑、文件系统与存储端全部满足时才成立。

推荐按层验证：先普通 TCP/NFS/SMB；再 10GbE 多流吞吐；再 ConnectX-7 Ethernet；最后才是 RoCE/RDMA/GDS。每上升一层，都记录 IOMMU、OFED/DOCA、MTU、PFC/ECN（若使用）、交换机、文件系统和 GPU direct 路径，不能看到一个 `mlx5` 设备就宣布端到端零拷贝。

---

## 9. I/O 与显示：端口数量不是完整能力矩阵

### 9.1 后面板已确认布局

官方硬件页列出后面板：电源按钮、四个 USB Type-C（一个供电）、一个 HDMI 2.1a、一个 10GbE RJ-45、两个 ConnectX-7 QSFP 网络口。[H02] 产品页补充最多三个 DisplayPort over USB-C（DP Alt Mode）与 HDMI 多声道音频。[H01]

这套接口适合三种工作模式：

1. **本地桌面**：HDMI 或 USB-C DP 显示，键鼠接 USB；
2. **无头计算节点**：仅电源和网络，SSH/NVIDIA Sync 访问；
3. **混合**：本地显示用于调试，网络承载开发与数据。

官方系统概览把三种访问方式都列为支持路径。[H02] 但“都支持”不是“任何外设组合都验证”。扩展坞、KVM、USB 显卡、捕获卡、音频、不同显示器 EDID 的兼容仍需到货测试。

### 9.2 USB-C 供电与输出限制

**[事实]** 四个 USB-C 中有一个承担 240W 外置电源输入；监管页写设备额定 48V/5A，并写每个 USB-C 可负载 5V/3A、所有 USB-C 总输出最多 30W。[H02][H06]

这产生几个部署结论：

- 电源输入占用一个 USB-C，不能按“四个全用于外设”规划；
- 外置 SSD、显示器、采集卡和 bus-powered hub 的总供电需控制在 30W 输出预算内；
- 显示器通过 USB-C 向主机反向 PD 供电，不能替代 NVIDIA 随附电源；
- “另一个 240W USB-C PD 适配器”即使标称功率相同，也未被快速指南认可。指南甚至提示使用不同 240W 适配器可能造成技术问题并影响保修。[H07]

**[未公开]** 四口逐口的 USB 3.2 Gen 代际、lane、最大数据速率、DP lane 与 USB 数据共享规则、是否全部支持外接启动。故采购昂贵扩展坞前，应要求卖方或自行验证目标端口组合。

### 9.3 多显示与显示保留内存

官方列 HDMI 2.1a 和最多三路 DP Alt Mode，但没有在已查资料中列出“3×DP + HDMI”同时工作的最大分辨率/刷新率/色深矩阵。[H01] 2026-07 更新允许 BIOS 把 Display Reserved Memory 从默认 2GB 调到 4GB，说明多窗口、多应用显示可受保留容量影响；appliance mode 用户通常不需改变默认值。[H09]

对只做无头推理的节点，增大显示保留会无谓减少模型空间。对多屏可视化节点，可先保持 2GB，观察 compositor、显示稳定性与应用需求，再评估 4GB。任何改动都应在同一 BIOS/DGX OS 版本下重新跑模型容量验收。

已知问题页面历史上列过 HDMI 显示器深度睡眠后不唤醒，发行说明也记录过热插拔显示导致系统/显示不稳定并在 2026-07 修复。[H08][H09] 这说明显示链路行为受固件和 OS 版本影响；实验室 KVM/自动化屏幕唤醒场景应加入回归测试。

### 9.4 Wi-Fi 7 与 Bluetooth

产品页与当前硬件页写 Wi-Fi 7、Bluetooth 5.4；Porting Guide 概览曾写 Bluetooth 5.3 + LE。[H01][H02][H03] 鉴于前两者更专门且更新，本章主表采用 5.4，同时把差异视为需实机核对的文档版本问题。

无线适合首次配置、普通管理和移动环境，不应默认代替 10GbE/CX-7 承载可复现分布式训练。Wi-Fi 的有效吞吐和延迟受 AP、信道宽度、空间流、MLO、地区法规、干扰与距离影响；官方没有在产品规格中披露空间流数。欧盟/英国等合规页还限制部分 5GHz/6GHz LPI 频段仅室内使用，并要求射频设备与人体至少 20cm。[H06]

若部署在安全区，2026-01 更新允许在 UEFI 禁用 Wi-Fi 与 Bluetooth。[H09] 这是减少无线攻击面的重要能力，但不能替代网络服务、账号、补丁和物理访问控制。

---

## 10. ConnectX-7 深读：200Gb/s 后面还有拓扑与软件

### 10.1 物理口、网卡和 SoC 的关系

每台 DGX Spark 后面有两个 QSFP 口，每个口最高 200Gb/s。官方明确：

- 口只支持 Ethernet 配置；
- 线缆至少应能提供 200Gb/s；
- 使用更高速线缆不会让端口超过 200Gb/s；
- ConnectX-7 NIC 位于外部 QSFP 与 GB10 SoC 之间；
- NIC 到 SoC 使用两条独立 PCIe Gen5 x4 links。[H04]

“两条 Gen5 x4”这一表述描述 NIC—SoC 主机侧拓扑，不应被写成“每个口都有独占 x8”。用户指南进一步解释，每个物理 QSFP 口对应两个 PCIe address/function，并在 Linux 下生成两个 Ethernet 和两个 RoCE 名称；两根线插满时可见总计四个 Ethernet 加四个 RoCE 名称。[H04]

默认映射为：

| 后视方向 | Port # | PCIe 标识 | Ethernet | RoCE |
|---|---:|---|---|---|
| 左（靠近 RJ-45） | 0 | `p1s0f0` | `enp1s0f0np0` | `rocep1s0f0` |
| 左 | 0 | `P2p1s0f0` | `enP2p1s0f0np0` | `roceP2p1s0f0` |
| 右 | 1 | `p1s0f1` | `enp1s0f1np1` | `rocep1s0f1` |
| 右 | 1 | `P2p1s0f1` | `enP2p1s0f1np1` | `roceP2p1s0f1` |

这是官方文档给出的命名范例/对应关系。[H04] 自动化脚本仍应按 PCIe/MAC/设备关系探测，不要假定所有未来固件或 OEM 都永久复用字符串。

### 10.2 200Gb/s 换算与可达性

200Gb/s 是链路比特率量级。仅做单位换算：

```text
200 Gb/s ÷ 8 = 25 GB/s
```

这是 **[推断：线速字节上限]**，还未扣除编码、Ethernet frame、IP/RoCE、传输协议、消息大小、PCIe、内存 copy、NCCL algorithm 与同步开销。真实 application payload bandwidth 必然低于理想换算，且小消息主要受延迟而不是大包吞吐支配。

对比统一内存 273GB/s，单个 200Gb/s 链路理想 25GB/s 约为 DRAM 规格带宽的 9.2%。这解释了为什么跨节点切分必须减少通信量，不能期待远端张量像本地 DRAM 一样透明。即便链路协商到 200G，collective 仍可能受 PCIe x4、软件、拓扑和消息大小限制。

### 10.3 批准线缆与机械注意

用户指南列出的批准线缆包括：

- Amphenol `NJAAKK-N911`（QSFP 到 QSFP112、32AWG、400mm、LSZH），以及 0.5m 版本 `NJAAKK0006`；
- Luxshare `LMTQF022-SD-R`（QSFP112 400G DAC、400mm、30AWG）。[H04]

Sync 故障排查页要求 supported QSFP112 DAC、400GbE、Ethernet-mode-only cable，并以协商 200Gbit/s 为检查目标。[H05] “400G DAC”与“端口 200G”不矛盾：线缆能力高于端口协商速率，端口仍封顶 200G。

插线时 pull-tab 朝上，不可硬推；拔线拉 tab。机身后方建议净空 40cm，不只是散热，也是短而硬的高速 DAC 和电源/HDMI/RJ45 的弯曲半径空间。[H04][H07] 两台机器不要为了“看起来更可靠”随意交叉插两根线；受支持的两机拓扑明确只用一根。

### 10.4 ConnectX-7 家族能力不等于 Spark 全启用

ConnectX-7 Ethernet 家族数据表列 400GbE、RoCE、ASAP²、SR-IOV、TLS/IPsec/MACsec、NVMe-oF、GPUDirect Storage、PTP 等广泛能力。[H19] 但这张组件级数据表覆盖多个端口数、连接器和 PCIe 形态。Spark 的嵌入式实现受到：

- 每口 200Gb/s 上限；
- Ethernet-only 配置；
- 两条 PCIe Gen5 x4 到 SoC；
- 固件、驱动、DGX OS 与安全策略；
- 产品未暴露的 connector/sideband；
- NVIDIA 验证拓扑。

所以，最稳妥的能力分层是：

| 能力 | Spark 证据状态 |
|---|---|
| 200Gb/s Ethernet 链路 | **[事实]** 专属指南明确 |
| RoCE interface | **[事实]** 专属指南列 Linux RoCE 名称 |
| 两机/三机/交换机集群 | **[事实]** Sync 与用户指南明确 |
| GPUDirect / GPUDirect Storage | **[待验证]** 家族数据表支持，Spark 端到端配置未在核心硬件页逐项承诺 |
| SR-IOV / VirtIO | **[待验证]** 家族能力，不等于 Spark 产品策略开放 |
| TLS/IPsec/MACsec inline offload | **[待验证]** 家族能力，需固件/驱动/许可证/配置核对 |
| PTP 12ns family capability | **[不可直接套用]** 是数据表家族数字，不是 Spark 整机时钟精度认证 |
| 400GbE 单口 | **[不适用]** Spark 口官方封顶 200Gb/s |
| InfiniBand fabric mode | **[不支持于所述 QSFP 配置]** Spark 指南写 Ethernet configuration only |

### 10.5 网络、管理与安全分面

推荐把三个平面逻辑分开：

- **管理/互联网面**：10GbE 或 Wi-Fi，承载 SSH、更新、NVIDIA Sync、代码与普通数据；
- **分布式计算面**：ConnectX-7 专用 IP/RoCE，承载 NCCL/MPI；
- **存储面**：视 NAS/对象存储/NVMe-oF 能力选择，可与管理面共用但需 QoS 和容量验证。

监管资料列设备网络接口公开 22/tcp OpenSSH 和 80/tcp HTTP。[H06] 这不是一份永恒不变的端口扫描结果，也不意味着只有两个服务；它提醒部署者默认就存在远程管理面。应在首次启动后：更改初始凭据、更新、检查监听端口、限制管理 VLAN/防火墙、关闭不需要的无线、建立 SSH key 与日志策略。

---

## 11. 双机与多机：从“叠加容量”到真正的分布式系统

### 11.1 支持拓扑

截至 2026-08，NVIDIA Sync Cluster Assistant 支持：

| 节点数 | 无交换机直连 | 经 QSFP 交换机 | 线缆规则 |
|---:|---|---|---|
| 2 | 支持，一根线直连 | 支持，每节点一根到交换机 | 两机直连不要用两根线 |
| 3 | 支持，三根线构成每节点两邻居的闭环 | 支持，每节点一根到交换机 | 不混用直连与交换机 |
| 4 | 不支持直连 | 支持，四根线 | 需要具备足够 200G 级端口的受管交换机 |
| >4 | Assistant 不自动配置 | 可手工探索 | 必须自行设计、配置和验证 |

Cluster Assistant 只接受 DGX Spark/GB10 设备，要求当前软件，文档给出的最低基线为 2026-04 系统版本；它会检查 SSH、用户、线缆、接口、协商速率与性能。[H05] 它不会自动部署 Slurm 或 Kubernetes，只配置设备间 SSH 与 ConnectX-7 网络基础。[H05]

### 11.2 两根线为什么不更快

官方明确写：每条 link 只用一根 cable；两台设备之间接两根不会提升性能。[H05] 原因不应由用户擅自归结为“硬件不能聚合”或“NCCL bug”，因为具体实现细节未完全公开。工程上只需遵循受支持拓扑：一根线、相应端口、200G 协商，使用官方 playbook/Assistant。

第二个 QSFP 口的价值在三机环或其他经验证/手工网络中出现。不要把两个端口的物理存在直接乘成单个双机作业的 400Gb/s。

### 11.3 256GB 是分布式总量

两台各有 128GB，于是物理总容量 256GB。官方博客直接称“两台连接可提供 256GB combined memory”。[H11] 但每台仍有自己的 OS、CPU、GPU、DRAM 和地址空间；跨机边界经 ConnectX-7。典型运行方式包括：

- **Tensor parallel**：每层权重切到两机，频繁 collective；对低延迟网络敏感；
- **Pipeline parallel**：层分段，通信次数较少但存在 pipeline bubble；
- **FSDP/ZeRO**：参数、gradient、optimizer state 分片，训练时 all-gather/reduce-scatter；
- **Data parallel**：每机一份模型，扩吞吐但不扩大单模型容量；
- **Expert parallel**：MoE experts 分布，all-to-all 对网络模式敏感；
- **CPU/MPI control + NCCL GPU collective**：官方 stacking 指南所指基础组合。[H04]

选择错误会导致“256GB 看似够但仍 OOM”或“能跑但每 token 等网络”。例如 data parallel 复制两份模型，不能解决单机权重放不下；tensor parallel 能分权重，却可能在小 batch decode 中让网络延迟主导。

### 11.4 405B 能力应怎样解释

官方硬件页称单机支持最多 200B、双 Spark 配置最多 405B。[H02] 正确解读是“在特定量化、模型、软件与并行策略下的规模能力”；它不回答：

- 模型是 dense 还是 MoE、active 参数多少；
- 权重格式是 NVFP4、其他 4-bit、FP8 还是混合；
- context length 与并发；
- first-token latency 和 decode throughput；
- 是否使用 speculative decoding；
- 是否有 NVMe/swap offload；
- 实际空余内存与稳定性。

按纯 4-bit 权重下界，405B 约 202.5GB；两机总 256GB 剩 53.5GB 给 scale、KV、workspace、两套 OS 和通信。**[推断]** 这更像“精心配置的容量边界”，不是宽裕的通用服务配置。任何采购承诺都应要求用目标 405B checkpoint、目标上下文与明确 token/s/SLA 做 PoC。

### 11.5 官方相对性能数据怎么用

NVIDIA 2026 技术博客称，在同一双 Spark 配置运行 Qwen-235B 时，NVFP4 + speculative decoding 相对 FP8 可最高 2.6×，内存约降低 40%；llama.cpp 更新对 MoE 模型平均提升 35%。[H11] 这些信息证明软件栈与量化格式会显著改变同一硬件的表现，也证明“发布日评测”可能很快过时。

但该正文没有给齐绝对 tokens/s、prompt/decode 分离、batch、上下文、具体 commit、功耗和精度任务，因此本章只记录为 **[厂商相对测试]**，不把 2.6× 转成任何绝对速度。采购基线应固定完整版本并复测；更新后要做回归，而不是只看新博客的倍率。

### 11.6 多机验收建议

按以下顺序验收，避免把应用问题误诊为网络问题：

1. 记录两机 DGX OS、kernel、driver、CUDA、NCCL、UEFI、CX-7 firmware；
2. 确认用户名/UID/GID、时间同步、SSH；
3. 检查一根批准 DAC、端口、200G negotiated speed；
4. 用 `ibdev2netdev`/`ip -br link` 验证映射；
5. 测大包单向/双向带宽与小消息 latency；
6. 测 NCCL all-reduce、all-gather、reduce-scatter，覆盖多个 message size；
7. 运行一个可放入单机的小模型，比较单机与双机并行额外开销；
8. 再运行必须跨机的大模型；
9. 持续 2–8 小时，观察 link error、重传、温度、频率、OOM 与 tail latency；
10. 拔线/重启/升级后验证网络配置恢复与作业失败模式。

Sync 的“带宽/延迟警告”不一定表示集群完全不可用，官方建议重启、核对批准线缆和交换机配置。[H05] 对生产 SLA，警告仍应有工单与基线，不可长期忽略。

---

## 12. 机械、电源、散热与声学

### 12.1 小机身不等于小部署空间

机身仅 150×150×50.5mm、1.2kg。[H01][H02] 但快速指南要求：前方 10cm、侧面各 2cm、后方 40cm 净空。[H07] 若按单机最小包络粗略计算，桌面深度至少约：

```text
10 cm（前） + 15 cm（机身） + 40 cm（后） = 65 cm
```

这是 **[推断：部署包络]**，还没算电源砖摆放、插头、显示器底座和维护手伸入空间。机身能放进书架，不表示书架符合散热/线缆要求。尤其 QSFP DAC 较粗，强弯可能给端口施加机械力。

两台并排至少应保留各自侧面 2cm；不要紧贴叠放，除非官方附件/说明明确支持。产品俗称“Spark stacking”指网络集群，不自动等于可以物理堆叠堵住风道。

### 12.2 电源数字之间的关系

本机有三组容易混淆的数字：

- **240W 外置电源**：适配器额定输出/整机供电能力；监管页写 48V×5A = 240W。[H01][H06]
- **140W GB10 TDP**：CPU+GPU 所在 GB10 芯片的 thermal design power；不是全机插座功耗。[H01]
- **233.2W 最大功耗申报**：欧盟小型服务器测试，在 230V/50Hz、IEC/EN 方法下得到的整机输入口径；另有 38.0W idle、4.1W off。[H06]

硬件页把预算解释为 SoC 140W，约 100W 给 ConnectX-7、Wi-Fi、SSD、USB-C 等其他部件。[H02] 这接近 240W 适配器总额，但不表示各项永远同时满额，也不表示恰好没有转换损耗；它是功耗/热设计预算的说明。

**严禁误读：**

- TDP 140W ≠ 满载墙功耗 140W；
- 240W adapter ≠ 系统持续恒定消耗 240W；
- 233.2W regulatory max ≠ 所有 AI 作业都到 233.2W；
- 38W idle ≠ 更新后任何连接状态都固定 38W。

2026-01 发行说明称 ConnectX-7 热插拔省电支持可在网卡不用时最多节省 18W。[H09] 这表明网络连接状态与固件版本能明显改变 idle；做能耗比较时必须记录 CX-7 link 状态。

### 12.3 原装电源是性能与安全条件

硬件页和已知问题都写，使用不同或低额定电源可能降性能、无法启动或意外关机；快速指南更严格地写只使用随附 240W adapter，另一只 240W adapter 也可能引发技术问题/影响保修。[H02][H07][H08]

部署清单应把电源砖视为系统的一部分：

- 不用普通笔记本 PD 充电器替代；
- 标记电源与主机资产对应关系；
- 保持电源砖通风；
- 接地插座与合规电源线；
- UPS 需按整机、显示器、交换机和 NAS 合计负载选型；
- 测 UPS 切换、冷启动浪涌和断电恢复策略；
- 差旅时确认地区电源线而不是只带 USB-C 线。

监管资料要求使用提供的 AC adapter/电源线与接地端子，并提示适配器仅室内使用、需要通风。[H06]

### 12.4 能耗估算

若按监管申报最大 233.2W 连续运行，理论日耗电：

```text
0.2332 kW × 24 h = 5.5968 kWh/day
```

按 idle 38W：

```text
0.038 kW × 24 h = 0.912 kWh/day
```

以上是 **[推断：基于申报功率的简单乘法]**，不是实际年电费。年费用公式为：

```text
Cost = Σ(P_state × hours_state) × local_price_per_kWh
```

还要加交换机、NAS、显示器、空调/散热与 UPS 损耗。对桌面设备，空闲管理可能比峰值效率更影响年耗电。建议用校准插座功率计按一周真实 duty cycle 采样，分出 off/idle/model-loaded/prefill/decode/fine-tune/network-active。

### 12.5 温度、湿度与持续性能

官方写理想工作温度 5–30°C、湿度 10%–90% 非凝露。[H02] 合规安全页也要求操作和储存环境保持 5–30°C。[H06] 在 30°C 上限附近运行并不自动保证任意持续负载都能维持短时 boost；公开资料没有给出完整 frequency-vs-ambient 曲线。

**[实测]** 持续性能验收应至少 60 分钟，最好覆盖典型 8 小时作业。每分钟记录：环境温度、SoC/GPU/SSD 可见温度、风扇、时钟、功耗、tokens/s 或 step time、correctable errors、OOM/retry。先预热到稳态再取统计，报告前 5 分钟峰值和后 30 分钟稳定值的差异。

密闭桌下柜、软垫、地毯、暖气旁、阳光直射、与其他热设备后出风相冲都应避免。多台部署时，不能只按单台 240W 电路预算，还要看局部热密度与进风温度。

### 12.6 声学数字怎么读

产品页按 ECMA-74/109 申报：25°C、最大 GPU stress 下，平均 A 计权声功率 `LWA,m = 35dB`、操作者位置平均 A 计权声压 `LpA,m = 29dB`；idle 分别 19dB 与 13dB；统计验证加数 `Kv = 3dB`。[H01]

声功率是声源总辐射量，声压是某位置测得；二者不能直接互换。实际主观感受还受房间反射、桌面共振、距离、背景噪声、风扇音调和多台叠加影响。两个相同非相干声源在相同位置通常会提高约 3dB，这是声学通用的能量叠加推断，不是官方双机测量。安静录音棚或卧室部署应实地试听，而非只看 29dB。

---

## 13. 性能边界：用 Roofline 思维替代峰值崇拜

### 13.1 三个屋顶

DGX Spark 的应用性能至少受三个屋顶共同约束：

```text
Compute roof       = 对应精度、对应稀疏条件、对应算子的实际 Tensor/CUDA 吞吐
Memory roof        = 有效 DRAM 带宽 × 算术强度（operations per byte）
Communication roof = 有效网络 payload 带宽 / collective 算法与同步成本

Attainable performance ≤ min(Compute roof, Memory roof, Communication roof, software roof)
```

其中软件屋顶包含 kernel availability、shape、batch、调度、框架、编译、量化解码和 Python/CPU pipeline。宣传页的 1 PFLOP 只描述第一个屋顶的一角，而且是 FP4+sparsity 的理论角落。[H01]

### 13.2 由公开峰值推算转折算术强度

如果暂时把 1 PFLOP 和 273GB/s 直接放入简化 Roofline，计算/带宽转折点约为：

```text
1,000,000,000,000,000 ops/s ÷ 273,000,000,000 bytes/s
≈ 3663 ops/byte
```

这是 **[推断：有严格条件的理论比值]**。因为分子是 sparse FP4 peak、分母是系统 DRAM 规格带宽，二者不一定能被同一 kernel 同时达到。它仍有直觉价值：只有算术强度非常高、算子与 shape 充分利用 Tensor Core 时，应用才更可能接近计算屋顶；低 batch LLM decode 频繁流式读权重，通常更接近带宽屋顶。

与此相对，prefill 处理大量 prompt token，矩阵维度更大、权重可在一个批次内复用，算术强度通常高于逐 token decode。于是同一模型应分别报告：

- **TTFT（time to first token）**，受 prompt length、prefill 和队列影响；
- **ITL（inter-token latency）**，描述流式 token 间隔；
- **output tokens/s per request**；
- **aggregate tokens/s**，含并发/批处理；
- **requests/s**；
- **最大并发与 SLA 下并发**。

只报 aggregate tokens/s 容易用大 batch 掩盖单用户交互变慢；只报 batch=1 又低估服务吞吐。

### 13.3 不同阶段的典型瓶颈

| 阶段 | 常见主导资源 | Spark 特别需要观察的量 |
|---|---|---|
| 模型加载 | NVMe 顺序读、反序列化、量化转换、内存副本 | SSD sustained read、CPU 单核/多核、峰值 UMA、page cache |
| 冷启动/JIT | CPU 编译、CUDA JIT、kernel cache | Arm64 构建时间、cache 是否持久化、首次与第二次差异 |
| LLM prefill | Tensor compute、DRAM、KV 写入 | prompt 长度、Tensor Core dtype、GPU 利用率、TTFT |
| LLM decode batch=1 | 权重/KV 带宽、launch、CPU 调度 | 有效 273GB/s 利用、ITL、P/E 核放置、功耗 |
| 大批量 serving | Tensor compute、KV 容量、调度 | aggregate tokens/s、P99、公平性、OOM |
| LoRA/PEFT | activation、gradient、checkpoint、optimizer | 峰值 UMA、step time、数据 pipeline、swap |
| 双机 tensor/FSDP | CX-7、collective、同步 | message size、NCCL 算法、link 200G、straggler |
| RAG | CPU、SSD/网络、embedding、LLM | 检索 P99、内存争用、模型被挤压、端到端延迟 |
| 视频/VLM | NVDEC、图像预处理、GPU、内存 | decode engine、帧丢失、推理抖动、USB/capture 稳定性 |
| 数据科学 | CPU/GPU 混合、DRAM、NVMe | unified memory 复用、RAPIDS 支持、spill、IOPS |

表中是分析框架，不是对所有应用的硬编码结论。必须 profile 后才知道具体瓶颈；官方优化指南同样要求建立可复现 microbenchmark，而不是凭直觉优化。[H13]

### 13.4 低精度不是免费的

从 BF16/FP16 降到 FP8/FP4，可能同时带来：

- 更小权重，降低 DRAM 与网络流量；
- 更高 Tensor Core 理论峰值；
- 更大模型或更长上下文；
- 额外 quantize/dequantize、scale load 与格式转换；
- 某些层回退到高精度；
- 精度、稳定性或任务质量变化；
- kernel/shape 支持不完整；
- 模型准备时间与磁盘多版本成本。

因此量化评估至少是二维：性能和质量。质量不能只看困惑度；应跑真实任务集，包括长上下文、代码、数学、多语言、tool calling 和领域数据。性能应同时看显存/系统内存、TTFT、ITL、吞吐、功耗和加载时间。若 NVFP4 比某个通用 4-bit 格式快，但目标框架不支持关键算子，理论优势不会自动实现。

### 13.5 MoE 的“总参数”和“激活参数”

MoE 模型常用总参数规模做名称，但每个 token 只激活一部分 experts。容量受总权重影响，计算与权重读取更接近 active path；路由和 expert 分布则引入不规则访问与 all-to-all。于是 235B MoE 与 235B dense 不能按同一每 token 工作量比较。

单机时需记录：总参数、active 参数、experts 数、top-k、权重格式、expert cache。双机时还需记录 expert placement、跨节点 token 比例、load balance 和 all-to-all。官方 llama.cpp “MoE 平均 35% 提升”也只能对其测试集合与版本理解，不能推广为所有 dense/MoE 模型固定 35%。[H11]

### 13.6 延迟、吞吐和能效的权衡

较大 batch 往往提高 Tensor Core 利用和 aggregate throughput，却增加排队、KV 容量与单请求等待。提高功率/持续频率可能降低延迟，但提高热与噪声。用 speculative decoding 可减少目标模型 decode 步数，却增加 draft/verification compute，并依赖接受率。

一个完整服务目标应写成：

```text
在模型 M、量化 Q、上下文 Tin、输出 Tout、并发 C、质量门槛 A 下，
P95 TTFT ≤ X，P95 ITL ≤ Y，aggregate throughput ≥ Z，
墙功耗 ≤ W，连续 8h 无 OOM/降速超过 R%。
```

若没有这些变量，“要快”无法变成验收条件。

### 13.7 官方性能更新揭示的长期规律

2026 年博客披露同一硬件通过 NVFP4、speculative decoding、llama.cpp 优化获得显著相对提升。[H11] 这说明 Spark 的生命周期性能高度依赖：

- DGX OS/driver/CUDA/NCCL 更新；
- 框架对 GB10/Arm64 的原生优化；
- Blackwell kernel 与量化格式成熟；
- 模型发布方提供合适 checkpoint；
- playbook 和容器锁定可复现组合。

故采购时不能只测发布当天，也不能无回归地自动升级。推荐保留“稳定生产镜像”和“候选更新镜像”，对同一模型集跑容量、性能、质量、功耗和恢复测试。发行说明曾记录 DGX OS 7.4.0 更新后多 Spark 性能回归，后续又修复；这是版本门禁的直接证据。[H09]

---

## 14. 工作负载适配：哪些场景占优，哪些需要谨慎

### 14.1 单用户大模型研究与原型

这是 Spark 最自然的场景：开发者需要在本地加载大于普通消费 GPU VRAM 的模型，迭代提示、RAG、agent、量化或 fine-tuning，不要求数据中心级多租户 SLA。128GB 统一内存减少“模型根本放不下”的门槛，CUDA/NGC 路径便于向 NVIDIA 数据中心环境迁移。[H01][H03]

适配条件：

- 目标框架有 Arm64/GB10 支持；
- 模型量化后有 15% 左右运行余量；
- 对大 dense 模型接受个位数到较低双位数 token/s 的可能性，最终以 PoC 为准；
- 本地数据/隐私价值高于纯云弹性；
- 能管理镜像、模型 cache 与更新。

风险：把“200B 可运行”误解成“200B 可交互高速”；同时开 IDE、浏览器、数据库和模型导致 UMA 压力；x86-only 插件阻断工作流。

### 14.2 LoRA/QLoRA/PEFT 微调

官方写最多 70B 微调，并提供双机 FSDP+LoRA 方向。[H01][H11] PEFT 降低可训练参数与 optimizer state，但基座权重、activation、KV/sequence、gradient checkpointing 与数据 pipeline 仍耗资源。

采购 PoC 应用真实 sequence length 与 microbatch，不能用短序列示例证明长文训练。报告：samples/s、tokens/s、step time、峰值 DRAM、checkpoint 时间、验证质量、连续训练稳定性。若通过 NVMe offload 才不 OOM，要把 SSD 写入、温度、寿命与 step time 纳入总成本。

不适合的预期：在单台 240W 桌面机器上高吞吐全参数预训练 70B；用 1 PFLOP FP4 稀疏峰值估算 BF16 optimizer 训练；忽略 Arm64 数据依赖。

### 14.3 本地 agent 与长期在线服务

产品页到 2026 年已强调 always-on autonomous agents。[H01] Spark 的低体积、38W 监管 idle 口径、较大统一内存与本地数据性适合个人/团队 agent。但长期在线会把硬件问题转成服务问题：

- idle/loaded 能耗与夜间噪声；
- OpenSSH/HTTP 暴露面；
- 模型和工具权限；
- 浏览器/邮件/代码等敏感数据；
- agent 失控时 GPU/内存/磁盘限额；
- 更新重启与服务恢复；
- 无 ECC/RAS 公开细节时的检测与备份；
- 单点故障。

应采用 systemd/container restart policy、资源限制、只读挂载、secret manager、网络隔离、审计、健康检查和离机备份。硬件能 24×7 通电不等于应用自动满足生产可用性。

### 14.4 RAG 与知识库

RAG 能在一台机器整合 embedding、向量检索、reranker 和 generator，减少云传输。优势是 CPU/GPU 共享数据和本地 SSD；风险是所有组件争同一 128GB 和存储。

设计时应先预算：

```text
M_total = M_LLM + M_embedding + M_reranker + M_vector_index
        + M_document_cache + M_OS + M_workspace + margin
```

向量索引可能比预期大，尤其保存 metadata、多个向量、HNSW 图或高精度 embedding。若检索服务发生 page-cache 抖动，会同时拖慢 LLM。可把数据层放 NAS/独立服务器、让 Spark 专注 GPU 推理；也可在本机小规模一体化，前提是有真实语料压测。

### 14.5 视觉、视频与机器人开发

单 NVENC/NVDEC、HDMI、USB-C、Wi-Fi 7、10GbE 与 CUDA 适合视觉语言模型、视频分析和机器人原型。[H01][H02] 但 Porting Guide 支持矩阵写 ISP=No、DLA=No、CSI=No、dGPU attach=No。[H17] 这意味着它不是 Jetson 开发板式的原生 CSI/ISP/DLA 平台，也不能靠外接独立 GPU 扩容。

摄像头通常走 USB 或网络；格式转换、解码和预处理可能成为 CPU/内存瓶颈。现场项目应验证：目标相机 UVC/SDK 的 Arm64 支持、帧时间戳、USB bandwidth、NVDEC codec、零拷贝路径、帧丢失、网络 jitter 与 inference P99。机器人 safety/control loop 不应因生成式 AI 卡顿而失去确定性；实时控制宜放专用控制器，Spark 做高层感知/规划。

### 14.6 数据科学与 RAPIDS

统一内存使大于普通显存的数据集有机会进入 GPU 工作流，RAPIDS/cuDF/cuML 可利用 CUDA。[H17] 但 dataframe/joins/sorts 经常产生多份临时列、shuffle 和 spill；128GB 不是数据集尺寸上限的简单等号。273GB/s 共享带宽与单 NVMe 决定 spill 后性能。

PoC 应用真实列数、dtype、null/cardinality、join skew，而不是只看 CSV 文件大小。记录 peak memory、spill bytes、SSD I/O、CPU preprocess 与 GPU utilization。若工作集远大于 128GB 且持续 spill，外部高带宽存储或更大内存服务器可能更合适。

### 14.7 传统 HPC 与科学计算

CUDA、Arm SVE/NEON 和较大内存让 Spark 可做开发、porting 与小规模仿真，但官方只公布 FP4 AI 峰值，没有 FP64 峰值表。对依赖高 FP64、ECC、MPI fabric、InfiniBand、认证编译器或大容量并行文件系统的 HPC，不能凭“supercomputer”营销名购买。

先查目标库的 Arm64/CUDA support、所需精度、MPI、Fortran、commercial license 与数值重现。若核心是双精度 dense linear algebra，要求供应商提供 GB10 实测；若目标是开发可迁移 CUDA 代码，Spark 的本地 CUDA 环境反而更有价值。

### 14.8 多租户企业推理

单机可承载内部服务，但企业多租户需要隔离、QoS、审计、HA、备件与支持。公开资料没有给出 MIG 支持矩阵，也不能从 Blackwell 家族自动继承。ConnectX-7 的 SR-IOV 家族能力也未必在 Spark 产品中完整开放。[H19]

因此，多租户部署应把进程/容器级隔离视为起点，而非硬件分区承诺。测 noisy neighbor：一个租户高并发时另一租户 P99、内存、网络与 SSD 的退化。若必须提供强硬件隔离与高可用，数据中心 GPU/服务器通常更合适。

### 14.9 边缘与现场部署

1.2kg、240W 外置电源和 Wi-Fi 让它容易搬运，但官方环境是室内、5–30°C，射频频段也有地区限制。[H06] 它不是防尘、防水、宽温、抗震、车规或工业无风扇设备。现场部署需要外部机箱/过滤/UPS 时，不能阻塞官方净空与散热。

在车辆、户外箱体、工厂粉尘或高海拔场景，应要求对应认证和热设计；找不到就标“不适合/待工程验证”，不能因为“edge application”营销段落就默认工业环境资格。

---

## 15. 一套可复现的性能验收方案

### 15.1 测试前冻结环境

每次报告首页必须包含：

| 类别 | 必填字段 |
|---|---|
| 硬件 | SKU/part number、序列号脱敏、SSD 型号/固件、内存、CX-7 固件、电源 |
| 固件 | UEFI、EC、USB PD、TPM、SoC firmware、Secure Boot 状态 |
| OS | DGX OS、kernel、桌面/无头、display reserved memory、governor |
| GPU | driver、CUDA、NCCL、功率/时钟可见设置 |
| 框架 | 容器 digest、PyTorch/vLLM/TRT-LLM/llama.cpp commit、编译 flags |
| 模型 | exact repo/revision、量化格式、文件 hash、chat template |
| 输入 | prompt dataset hash、input/output length 分布、batch/concurrency |
| 环境 | 室温、湿度、摆放净空、网络拓扑、线缆、交换机、功率计 |

发行说明的“当前版本”会变化；截至本章访问日官方列 DGX OS 7.5.0、driver 580.159.03、CUDA 13.0.2、kernel 6.17 等 Founders Edition 版本。[H09] 这些数字只用于复现本章时间点，不能永久当推荐最新版本。

### 15.2 基线健康检查

建议按只读到有压力的顺序：

1. 查看 `dmesg`/journal 的硬件、IOMMU、NVMe、mlx5、thermal 错误；
2. 记录 `lscpu`、`lspci -nn`, `lsblk`, `nvme list`, `ip -br link`；
3. 核对系统/固件版本与更新状态；
4. 检查 `nvidia-smi` 可见性；接受 UMA 下 memory usage 字段特殊，不把它误报故障；
5. 运行短 CPU、内存、SSD 读测试；
6. 运行短 GPU kernel/模型 smoke test；
7. 有 CX-7 时检查 link 与 error counter；
8. 再进入 30–60 分钟组合压力。

官方 field diagnostics 可用于健康检查与 RMA 预检，核心依赖包括 stress-ng、fio、memtester；CX7Stress 需额外 DOCA OFED 与 MFT。官方流程约 30 分钟，并要求运行前关闭 Secure Boot、结束后恢复。[H16] 这项操作改变安全状态且进入低级诊断环境，应在维护窗口做，不能作为每次普通 benchmark 的前置条件。

### 15.3 内存测试

分三层：

- **容量可见性**：`/proc/meminfo`、display reservation、启动服务占用；
- **带宽/延迟**：CPU STREAM 类、GPU memory bandwidth kernel、CPU+GPU 并发；
- **应用压力**：逐步增加模型/上下文/并发直到性能阈值，而不是直到 OOM。

报告时不要用单一“free memory”。至少同时给 MemTotal、MemAvailable、Cached、SwapFree、进程 RSS/PSS、框架分配量和峰值。若发生 swap，标出开始时间与 step/token latency 变化。

CPU/GPU 并发带宽测试尤其重要：分别单跑 CPU、单跑 GPU，再并发跑。**[推断]** 若两者共享 273GB/s，组合吞吐不会等于两个单跑结果简单相加；实际下降幅度可量化工作负载的争用风险。

### 15.4 GPU 算子测试

至少分：GEMM、attention、normalization、embedding、MoE、quant/dequant、KV copy。对每类覆盖目标 dtype、shape、batch 和 sequence。报告：

- kernel 名与实现来源；
- warmup 次数、测量次数、同步方法；
- median/P95，不只最快一次；
- achieved throughput 与规格峰值的比例；
- DRAM throughput；
- 功耗/温度/时钟；
- correctness tolerance。

不要用一个极大方阵 GEMM 的峰值代表 LLM decode；也不要用 batch=1 decode 代表训练。微基准的价值是隔离瓶颈，端到端 benchmark 才回答业务问题。

### 15.5 LLM 推理矩阵

建议最少覆盖三档模型和三档上下文：

| 维度 | 示例设计（按目标替换） |
|---|---|
| 模型规模 | 小型 7–13B、中型 30–70B、容量边缘 100B+ |
| 架构 | dense 与 MoE 各至少一个 |
| 精度 | BF16/FP16（可行时）、FP8、NVFP4/目标 4-bit |
| 输入长度 | 128、4K、32K 或业务分位 |
| 输出长度 | 128、512、业务分位 |
| 并发 | 1、2、4、8…直到 SLA 失守 |
| 状态 | 冷启动、热 cache、加载后稳态 |

指标包括 model load time、TTFT、ITL、prompt tokens/s、output tokens/s、aggregate throughput、P50/P95/P99、峰值内存、swap、墙功耗、能耗/千 token、OOM/错误率。对 speculative decoding 同时报告接受率、draft 模型成本和质量一致性。

### 15.6 双机网络与集合通信

网络测试从物理到应用分层：

1. link negotiated speed 是否 200G；
2. Ethernet payload 单流/多流吞吐；
3. latency 与 jitter，小包/大包；
4. RoCE/RDMA（如启用）基本读写；
5. NCCL tests：all-reduce/all-gather/reduce-scatter/all-to-all；
6. 目标框架双机推理/微调。

每一层记录 message size。大消息线速好不代表小 token synchronization 低延迟；小消息快也不代表 checkpoint/shard 能跑满带宽。交换机拓扑还要记录端口配置、MTU、buffer、PFC/ECN（若使用 RoCE）、拥塞流与固件。

### 15.7 稳态与故障测试

短 benchmark 后至少增加：

- 8 小时目标负载；
- 24 小时 agent/serving soak；
- 磁盘接近 80% 占用；
- 环境温度在预期高点；
- 同时 10GbE/ConnectX 数据传输；
- 更新前后回归；
- 进程 crash/restart；
- 节点重启与服务自恢复；
- 双机一根线断开；
- 交换机重启（若在维护环境允许）；
- UPS 切换与安全关机。

故障测试必须在隔离环境且有数据备份。它的目标不是证明“永不失败”，而是观察失败是否可检测、是否损坏数据、恢复需要多久、是否留下错误状态。

---

## 16. 可靠性、维护与安全边界

### 16.1 桌面形态与服务器运维需求的错位

欧盟材料把 P4242 分类为 small-scale server，[H06] 但物理形态仍是紧凑桌面设备：外置电源、消费级桌面 I/O、没有公开的热插拔盘/冗余电源/BMC 规格。若把它放到远端办公室、教学实验室或边缘站点，应补齐服务器常见但本机未明确提供的能力：

- 带外电源控制；
- UPS 与自动安全关机；
- 环境温度/烟雾/漏水监控；
- 远程 console 或可管理 KVM；
- 配置管理、镜像恢复、资产清单；
- 备用原装电源与批准线缆；
- 本地人员换机/RMA 流程；
- 服务级健康探针，而非只 ping 主机。

“能 SSH”不是带外管理：OS、内核、网卡或文件系统挂死时 SSH 也会消失。公开资料没有列 BMC/IPMI/Redfish，因此需要远程无人值守的团队应在采购前验证替代方案，不能假定 DGX 品牌必然带数据中心 DGX 的所有管理功能。

### 16.2 诊断与 RMA

NVIDIA 提供 DGX Spark field diagnostic，用于健康检查和 RMA qualification pre-check。[H16] 核心测试覆盖 CPU、SSD、内存；ConnectX-7 stress 需要额外安装 DOCA OFED 与 MFT。运行流程会切换到 TTY、使用 root、约 30 分钟，并要求暂时关闭 Secure Boot。[H16]

维护 SOP 应写：

1. 保存应用日志、系统日志、版本与故障时间；
2. 在不改变证据前先做只读收集；
3. 备份数据；
4. 安排维护窗口；
5. 记录 Secure Boot 原状态；
6. 安装匹配版本的 field diagnostic/CX7 prerequisites；
7. 运行并保留 spec JSON、PASS/FAIL 与日志；
8. 若中断，按官方说明 power cycle 后再跑；
9. 恢复 Secure Boot；
10. 清理临时诊断包/权限，提交支持工单。

不要在有业务数据、无人监督且没有远程恢复能力时第一次尝试低级诊断。

### 16.3 更新与版本漂移

DGX Spark 的硬件表现会随 driver、CUDA、kernel、NCCL、firmware、UEFI 与 EC 变化。发行说明已显示：

- 多机性能曾在更新后出现 regression，后续修复；
- OOM 处理与 unified memory reporting 持续改进；
- display reserved memory 可配置性后来加入；
- ConnectX-7 省电、显示热插拔、外设兼容也依赖版本；
- Founders 与 OEM 的更新不同步。[H09]

建立三个环：

- **生产环**：固定已验证组合，只接受安全/关键修复；
- **预生产环**：跑完整硬件、性能、模型质量与恢复回归；
- **探索环**：试最新容器、框架、量化和 firmware。

每个结果绑定 image digest 与 model revision。若只记“CUDA 13”，数月后无法复现。更新门禁至少包含：启动、显示/无头、SSD、10GbE、CX-7、单机 LLM、双机 NCCL、OOM、温度、功耗、服务重启和恢复镜像。

### 16.4 Secure Boot、TPM 与加密的正确预期

Porting Guide 列 UEFI、Secure Boot、外部 TPM 支持，软件栈可通过签名固件/胶囊更新。[H17] SSD 被描述为 self-encrypting。[H01][H02] 这些是安全构件，不是自动完成的安全架构。

需要确认：

- Secure Boot 出厂/当前是否开启；
- 自定义 kernel/module 是否有签名；
- TPM 是否初始化、PCR/密钥策略；
- SSD SED 是否真正启用锁定与认证；
- recovery 流程能否绕过数据保护；
- 密钥备份与人员离职流程；
- 模型权重与数据是否另有文件级/应用级加密；
- RMA 前可否可信擦除与出具证明。

“SED”若没有密钥管理，可能只是在控制器内部透明加密、设备上电自动解锁；它不能替代访问控制。ConnectX-7 家族的 inline crypto 也不能自动替代 TLS/SSH 或证明本机已启用。[H19]

### 16.5 默认网络面

合规页列 22/tcp OpenSSH、80/tcp HTTP 为 exposed services。[H06] 快速启动还使用私有热点与本地设置网页。[H07] 首次部署后应：

- 更新到组织批准版本；
- 更换/撤销初始热点凭据；
- 禁用不需要的热点、Wi-Fi、Bluetooth；
- `ss -lntup` 审计监听；
- host firewall 限制管理网段；
- SSH 禁密码或至少强认证，限制 root；
- TLS/反向代理保护 Web 管理；
- 分离 CX-7 计算网与办公网；
- 对容器端口做显式发布，避免 `0.0.0.0` 意外暴露；
- 记录 SBOM、镜像签名和漏洞修补。

200Gb/s 计算网很快，并不天然安全。RoCE/无损网络常信任边界更强，应放专用 VLAN/物理域，不把实验端口直接接开放校园网。

### 16.6 数据完整性和备份

公开专属规格没有给出 ECC、端到端数据保护、SSD PLP、RAID 或冗余电源完整说明。缺少公开证据不能推出“没有”，也不能在关键数据方案里当“有”。

最低策略：

- 代码进 Git；
- 模型与数据有来源 hash/manifest；
- 实验 metadata 与 checkpoint 异机复制；
- 定期 restore test；
- SSD SMART/NVMe health 告警；
- 日志远程汇聚；
- 关键输出做 checksum；
- 长训练定期 checkpoint，避免只在结束保存；
- 双机并行失败时 checkpoint 原子性验证。

单台 Spark 的大内存不会降低数据丢失风险；把更多状态集中到一台，反而提高了单点影响。

---

## 17. 选购决策框架

### 17.1 先问工作负载，不先问 PFLOP

采购访谈至少收集：

1. 模型准确名称、revision、dense/MoE、总/active 参数；
2. 权重/activation/KV dtype 与可接受量化；
3. input/output length 分布；
4. 单用户还是服务，并发与延迟 SLA；
5. inference、LoRA、全参数训练或仅开发；
6. 框架与精确版本，有无 Arm64 镜像；
7. 数据集、索引、checkpoint 与每日写入量；
8. 单机或双/多机；
9. 现有 200G 交换机、线缆、10GbE/NAS；
10. 安全、离线、合规、支持与 RMA；
11. 室温、噪声、电路、UPS、净空；
12. 三年内模型/并发增长。

答案不完整时，最合理的下一步是短期 PoC/借测，而不是用厂商最大参数代替需求。

### 17.2 容量决策

可以按以下门槛初筛：

```text
单机可行：目标峰值 UMA + 安全余量 < 实机可用 UMA
双机可行：每个 shard 峰值 + 单节点余量 < 单节点可用 UMA
           且跨节点通信满足延迟/吞吐
```

不能写成 `模型文件 < 128GB => 可行`。模型加载期间可能同时存在 mmap/page cache、原格式和转换 buffer；服务时又有 KV 与并发。建议 PoC 让峰值 `MemAvailable` 保持正余量、swap-in/out 近零，并在最长上下文和目标并发下持续运行。

### 17.3 单机还是双机

优先单机的条件：模型和 SLA 在一台内完成；交互延迟重要；不想维护网络/NCCL；预算包含不了第二套电源/盘/支持。双机适合：模型确实超过单机容量；有已验证分布式 runtime；目标吞吐/微调能从并行受益；团队能运维两节点。

双机成本不只是两倍主机：

- 批准 QSFP DAC；
- 两套 240W 适配器与 UPS；
- 额外 38W 级 idle 与热；
- 两份 OS/容器/日志；
- 节点一致性管理；
- 更高故障概率；
- 分布式调试时间。

若未来到 3–4 台，还可能需要 200G 级交换机、更多线缆与网络技能。四台不能由 Assistant 直连，必须经交换机。[H05]

### 17.4 Spark 还是大显存独显工作站

Spark 的典型优势：128GB 统一容量、低体积/功耗、CPU-GPU coherent memory、原生 ConnectX-7、DGX 软件/支持路径。大显存独显工作站的典型优势可能是更高 HBM/GDDR 带宽、更成熟 x86 软件、可换 GPU/扩展卡、更强桌面图形或更灵活存储。具体产品会变，必须按当前规格实测，不在本章给静态胜负。

核心判断：若你的主要问题是“模型放不下”，Spark 价值高；若模型已放入现有 GPU，而问题是 tokens/s、FP64、渲染或 x86-only，Spark 未必是升级。

### 17.5 Spark 还是云 GPU

本地优势：数据不出场、固定成本、随时可用、无 token/实例排队、硬件级调试。云优势：弹性、可选更强 GPU、短期项目、托管网络/存储、无需硬件维护。

总拥有成本应包括：

- 主机、税、保修、备件；
- 电力、冷却、UPS、网络、NAS；
- 运维工时和停机；
- 软件/企业支持；
- 设备折旧与利用率；
- 云出口、存储、闲置实例与工程迁移。

访问日美国 Marketplace 价格是易变信息，[H23] 不应硬编码进长期 ROI。用当地含税报价和真实 duty cycle 计算。

### 17.6 Founders 还是 OEM GB10

比较表至少包含：

| 项目 | 必须逐厂商核验 |
|---|---|
| 核心 | 是否同 GB10/128GB、内存带宽是否一致 |
| 存储 | 1TB/4TB、SSD 型号、可更换性、第二槽位 |
| 网络 | ConnectX-7 端口数/速率、10GbE、无线版本 |
| I/O | USB 代际、HDMI/DP、供电方式 |
| 机械 | 尺寸、重量、风道、净空、噪声 |
| 电源 | 额定、插头、原装政策、峰值功耗 |
| 固件 | BIOS/EC/PD/TPM、Secure Boot、恢复镜像 |
| 软件 | DGX OS 兼容、驱动更新节奏、NVIDIA Sync |
| 支持 | 质保、上门/RMA、地区备件、AI Enterprise entitlement |

不能用 Founders 的 P4242 合规/噪声/功耗为 OEM 背书，也不能假定 OEM 会在同一天收到 DGX OS 更新。[H09]

### 17.7 采购否决条件

出现以下任一情况，宜暂停采购直到 PoC 或书面澄清：

- 核心依赖仅 x86_64 且无源码/Arm 版本；
- 必须 FP64，但没有 GB10 可接受性能证据；
- 模型峰值内存接近 128GB 且不允许量化/分片；
- 需要跨机透明单一显存；
- 需要 InfiniBand mode，而专属 QSFP 文档限定 Ethernet；
- 需要外接 dGPU；平台支持矩阵写 dGPU attach=No；
- 环境超过 5–30°C 或要求工业防护；
- 需要冗余 PSU/热插拔盘/BMC，但无公开证据；
- 要求 USB/显示组合，供应商无法验证；
- 200G 线缆/交换机/网络技能没有预算；
- 绝对 SLA 只由“1 PFLOP”证明，未做目标模型测试。

---

## 18. 高频误读与逐条澄清

### 误读 1：“1 PFLOP，所以比所有几十 TFLOPS 显卡快几十倍”

**澄清：** 1 PFLOP 是理论 FP4、启用稀疏性 Tensor 性能。[H01] 对方的“几十 TFLOPS”常是 FP32 dense，单位虽同为 operations/s，精度、稀疏、单元和工作负载不同，不能直接相除。

### 误读 2：“128GB unified memory 就是 128GB 显存”

**澄清：** 它是 CPU/GPU/OS/显示/其他引擎共享的系统 DRAM。优点是 GPU 可动态使用大池，缺点是没有 128GB 独占 guarantee。[H03][H08]

### 误读 3：“双机就是一张 256GB 显卡”

**澄清：** 两个 128GB 节点经 200G Ethernet/RoCE 分布式通信；需要 NCCL/MPI 和模型切分。[H04][H11] 单个进程不能无条件把远端内存当本地 `cudaMalloc`。

### 误读 4：“两个 QSFP，所以两机直连 400Gb/s”

**澄清：** 每口最高 200G，但受支持双机拓扑只用一根 cable；官方明确两根不会提高性能。[H05]

### 误读 5：“QSFP112 400G DAC，所以端口 400G”

**澄清：** 批准线缆可标 400G 能力，Spark 端口仍封顶 200G；更快 cable 没收益。[H04]

### 误读 6：“RoCE interface 等于 InfiniBand”

**澄清：** RoCE 是在 Ethernet 上承载 RDMA；Spark 指南明确 QSFP 只支持 Ethernet configuration。[H04] Linux 工具可能显示 `ibdev` 命名，并不把物理网络变成原生 InfiniBand fabric。

### 误读 7：“ConnectX-7 数据表有 400G/加密/GDS，所以 Spark 全部支持”

**澄清：** 家族数据表覆盖多 SKU。Spark 专属文档确认的才可作为整机能力；其余需固件、驱动和端到端验证。[H04][H19]

### 误读 8：“TDP 140W，所以插座只要 140W”

**澄清：** 140W 是 GB10 CPU+GPU 的 TDP；整机有 240W 电源，监管最大输入 233.2W。[H01][H06]

### 误读 9：“任意 240W USB-C 电源都能用”

**澄清：** 官方要求随附/批准电源；不同 240W adapter 也可能出问题并影响保修。[H07][H08]

### 误读 10：“机身 15cm，书架里随便塞”

**澄清：** 官方净空是前 10cm、侧 2cm、后 40cm。[H07] 真实部署深度约至少 65cm 的量级。

### 误读 11：“nvidia-smi 不显示 Memory-Usage，GPU 坏了”

**澄清：** iGPU UMA 下这是官方列出的预期行为；没有独立 framebuffer。[H08]

### 误读 12：“cudaMemGetInfo 小于预期，少装了内存”

**澄清：** API 不含所有可回收 page cache/swap，可能低估最终可分配量。[H08][H13] 但可回收/可 swap 也不等于同等性能内存。

### 误读 13：“200B 支持等于 200B 任意精度都能跑”

**澄清：** 200B FP16 权重下界 400GB；只有低比特、特定模型与严格开销管理才接近单机 128GB。官方规模是场景口径，不是任意格式 guarantee。[H01][H02]

### 误读 14：“70B 可微调等于 70B 全参数训练”

**澄清：** 微调通常依赖 LoRA/PEFT、低精度、checkpointing 或分片；全参数 Adam 状态远大于权重。官方双机 playbook 本身就采用 FSDP+LoRA。[H11]

### 误读 15：“统一内存一定比独显更快”

**澄清：** UMA 可减少 copy、扩大容量，但 273GB/s 被全系统共享；HBM/GDDR 独显可能有更高局部带宽。谁快取决于复制比例、工作集和 kernel。

### 误读 16：“Arm64 只影响 CPU，CUDA 容器不受影响”

**澄清：** GPU kernel 是 CUDA，但容器内用户空间、Python wheel、宿主工具、JIT 和 C++ extension 仍需 Arm64 支持。[H14][H18]

### 误读 17：“20 核都是一样的”

**澄清：** 10 X925 + 10 A725，缓存与每周期 SIMD retire 能力不同。[H03][H15] 调度和 affinity 会影响 tail latency。

### 误读 18：“NVLink-C2C 是两台 Spark 的连接线”

**澄清：** C2C 用于芯片级 CPU/GPU coherent integration；两台之间用 ConnectX-7 Ethernet/RoCE。[H04][H20]

### 误读 19：“4TB self-encrypting 意味着数据默认合规加密”

**澄清：** 还需查 SED 标准、是否启用、密钥和 recovery/RMA 流程；官方未公开完整合规链。

### 误读 20：“DGX 名称表示它有机架 DGX 的所有 RAS/管理能力”

**澄清：** Spark 是不同形态。公开资料没有证明冗余 PSU、热插拔、BMC、MIG 等全部存在。按 Spark 专属指南采购。

### 误读 21：“官方博客 2.6× 就是更新后所有模型 2.6×”

**澄清：** 该数针对双 Spark、Qwen-235B、NVFP4+speculative decoding 相对 FP8 的特定对比；不是通用提升。[H11]

### 误读 22：“Wi-Fi 7 适合代替 200G 做多机训练”

**澄清：** Wi-Fi 7 是接入类别，未公开本机空间流/有效吞吐；多机官方路径是 ConnectX-7。

### 误读 23：“显示可四路就一定全是 4K/8K 最高刷新率”

**澄清：** 官方只写 HDMI 2.1a 和最多三路 DP Alt Mode，未给同时组合表。[H01] 分辨率/刷新率/色深需实测。

### 误读 24：“38W idle 是永远固定”

**澄清：** 它是监管条件的申报值。显示、CX-7 link、后台服务和版本都会改变；2026 更新称网卡不用时最多可省 18W。[H09]

---

## 19. 到货、部署与验收检查表

### 19.1 下单前

- [ ] 确认 Founders Edition 或具体 OEM/SKU，不只写“GB10”。
- [ ] 取得当地正式报价、税、交期、退货、质保与 RMA SLA。
- [ ] 确认 SSD 容量，不能因硬件指南写 1/4TB 就默认渠道可选。
- [ ] 列出全部框架/容器/闭源依赖的 `linux/arm64` 支持。
- [ ] 用目标模型估算权重、KV、workspace、OS 与安全余量。
- [ ] 若双机，预算批准 QSFP DAC；若 3–4 台，预算合适交换机。
- [ ] 确认 10GbE/NAS/互联网下载模型的实际路径。
- [ ] 确认桌面前 10cm、侧 2cm、后 40cm 净空。
- [ ] 确认 240W 原装电源、接地、UPS 与地区线缆。
- [ ] 评估噪声与 5–30°C 环境。
- [ ] 定义 PoC 的模型、版本、SLA、质量和持续时间。
- [ ] 对未公开项取得书面答复或接受“待验证”风险。

### 19.2 收货开箱

- [ ] 记录箱体、封条、机身、端口和电源外观；有损伤先留证。
- [ ] 核对主机、快速卡、240W 电源和当地电源线。[H07]
- [ ] 核对 part number/SKU/序列号并入资产系统。
- [ ] 确认机身 150×150×50.5mm、无明显变形；重量仅作粗核。
- [ ] 不强插 QSFP；pull-tab 朝上、线缆型号匹配。[H04]
- [ ] 使用原装电源，首次上电不接不必要外设。

### 19.3 首次启动

- [ ] 选择本地键鼠显示或私有热点方式完成 setup。[H07]
- [ ] 立即设置强账号、SSH key、时区与主机名。
- [ ] 记录出厂 DGX OS/driver/kernel/UEFI/EC/PD/TPM/SoC 版本。
- [ ] 核对 128GB 与显示保留设置。
- [ ] 记录 SSD 型号、容量、固件、健康。
- [ ] 记录 10GbE、Wi-Fi、Bluetooth、CX-7 PCIe/MAC。
- [ ] 更新前做一份基线；更新后重复。
- [ ] 审计 22/80 及其他监听端口。
- [ ] 按政策决定 Wi-Fi/Bluetooth/Secure Boot。
- [ ] 配置时间同步、日志、备份与恢复介质。

### 19.4 单机硬件验收

- [ ] CPU 20 核与 P/E 拓扑可见。
- [ ] GPU 与 6144 CUDA cores 的工具可见性（工具报告方式可能不同）。
- [ ] CUDA smoke test 正确。
- [ ] `nvidia-smi` UMA 特殊字段按官方说明解释。
- [ ] 内存短测与压力无错误。
- [ ] SSD 读/写在可丢弃文件上达到组织门槛，无异常温升。
- [ ] 10GbE 连接、吞吐、长传输稳定。
- [ ] HDMI/目标 USB-C 显示、睡眠/唤醒/热插拔回归。
- [ ] 目标 USB hub、SSD、键鼠、采集卡兼容。
- [ ] Wi-Fi/BT（若使用）在地区合法频段稳定。
- [ ] 60 分钟组合压力无关机/明显异常降速。
- [ ] 墙功耗、噪声、机身/电源温度符合场地要求。

### 19.5 模型验收

- [ ] 模型 revision、quantization 与 hash 固定。
- [ ] 冷/热加载时间记录。
- [ ] 最长 prompt、最长 output、目标并发全覆盖。
- [ ] TTFT、ITL、P50/P95/P99、aggregate throughput 记录。
- [ ] 峰值内存、MemAvailable、swap-in/out 记录。
- [ ] 输出质量与参考实现比较。
- [ ] 连续 8–24 小时无 OOM/错误累积。
- [ ] 同时运行开发工具/RAG/数据库时测试 noisy neighbor。
- [ ] 每千 token 能耗或每作业能耗记录。
- [ ] 更新后同一套用例自动回归。

### 19.6 双机/多机验收

- [ ] 两机直连只用一根批准线缆。[H05]
- [ ] 端口协商 200Gbit/s；不因线缆标 400G 期待 400G。
- [ ] PCIe/Ethernet/RoCE 映射与计划一致。
- [ ] 用户名/UID/GID、SSH、时间、软件版本一致。
- [ ] Ethernet/RDMA/NCCL 分层测试并保存结果。
- [ ] 单机可运行模型做双机 overhead 对照。
- [ ] 必须跨机模型做容量与 SLA 验收。
- [ ] 断线、重启、作业失败与 checkpoint 恢复测试。
- [ ] 不混用直连与交换机拓扑；四台使用交换机。[H05]
- [ ] 明确 Scheduler/Kubernetes 不由 Cluster Assistant 自动提供。

### 19.7 进入生产前

- [ ] 生产镜像、容器 digest、模型 hash 锁定。
- [ ] 资源 limit、服务 restart、health probe 配置。
- [ ] 管理/计算/存储网络分区与 firewall 完成。
- [ ] secret 不存在镜像、脚本或明文日志。
- [ ] 备份成功且做过恢复演练。
- [ ] UPS/断电/自动开机策略验证。
- [ ] 告警包含温度、磁盘、内存压力、swap、link、服务 SLA。
- [ ] 变更窗口、回滚镜像、RMA 与备用机方案明确。
- [ ] 现场净空没有被新设备、文件或墙面堵塞。
- [ ] 操作手册记录原装电源和 QSFP 禁止强插。

---

## 20. 事实、推断、厂商测试与待测项总索引

### 20.1 可直接作为规格的事实

- **[事实]** 20 核 Armv9.2，10 X925 + 10 A725；两个混合簇及公开缓存配置。[H03]
- **[事实]** Blackwell iGPU、6144 CUDA cores、第五代 Tensor、第四代 RT、1 NVENC/1 NVDEC、2 copy engines。[H02]
- **[事实]** 128GB coherent unified LPDDR5x、256-bit、273GB/s。[H01][H02]
- **[事实]** 1 PFLOP/1000TOPS 的条件为 theoretical FP4 with sparsity。[H01][H02]
- **[事实]** Founders 4TB NVMe M.2 SED；平台资料同时提 1TB/4TB。[H01][H02]
- **[事实]** 10GbE、Wi-Fi 7、BT 5.4、四 USB-C、HDMI 2.1a、最多三 DP Alt Mode。[H01]
- **[事实]** 双 QSFP、每口最高 200G、Ethernet-only、NIC→SoC 两条 PCIe Gen5 x4。[H04]
- **[事实]** 受支持两机一线、三机环、2–4 机交换机；两机两线不提速。[H05]
- **[事实]** 240W/48V 5A、GB10 TDP 140W、监管最大 233.2W、idle 38W、off 4.1W。[H01][H06]
- **[事实]** 150×150×50.5mm、1.2kg、5–30°C、10–90% RH、净空要求。[H02][H07]

### 20.2 本章的工程推断

- **[推断]** 单机真实模型预算低于 128GB，需扣 display、OS、cache、workspace、网络和 margin。
- **[推断]** 纯 4-bit 权重下界为 0.5 byte/parameter，但运行时一定还有额外开销。
- **[推断]** 200Gbit/s 理想换算 25GB/s，实际 payload 更低。
- **[推断]** 单链路理想字节率约为 273GB/s DRAM 规格的 9.2%，远端不能当本地内存。
- **[推断]** sparse FP4 peak/DRAM 的简化转折约 3663 ops/byte，但不代表可同时达到两峰值。
- **[推断]** 机身加官方前后净空的部署深度至少约 65cm 量级。
- **[推断]** 按监管最大功率连续 24h 为 5.5968kWh，真实 duty cycle 另测。
- **[推断]** 容量边缘 200B/405B 配置难有大量 KV/并发余量，必须目标模型 PoC。

### 20.3 厂商测试/宣传，不冒充独立实测

- **[厂商测试]** 双 Spark Qwen-235B，NVFP4+speculative decoding 相对 FP8 最高 2.6×；内存约少 40%。[H11]
- **[厂商测试]** llama.cpp 更新在官方所述 MoE 集合平均提升 35%。[H11]
- **[厂商声明]** 单机最多 200B、双机最多 405B、微调最多 70B。[H01][H02]
- **[厂商声明]** NVLink-C2C 相对 PCIe Gen5 的五倍带宽宣传口径。[H10]

这些都需要补完整环境才能成为采购基准。

### 20.4 必须由用户/实验室实测

- **[实测]** 各 dtype GEMM/attention 与端到端 LLM 性能；
- **[实测]** 稳态有效内存带宽、CPU/GPU 并发争用；
- **[实测]** 目标模型真实峰值 UMA、KV 与 swap 行为；
- **[实测]** NVMe 型号、性能、温度、持续写与 TBW 风险；
- **[实测]** USB-C 逐口速率、扩展坞、外置盘与显示组合；
- **[实测]** Wi-Fi 7 空间流/吞吐/延迟与地区频段；
- **[实测]** 10GbE/CX-7 payload、latency、NCCL collectives；
- **[实测]** 满载时钟、温度、降频、功耗、噪声；
- **[实测]** 8–24h 稳定性、更新回归、断电/断线恢复；
- **[实测]** Arm64 全依赖构建与业务正确性。

---

## 21. 最终部署建议

### 21.1 面向个人开发者

如果你的主要痛点是 24GB/48GB 显存装不下大模型，并且软件栈可在 Arm64 运行，单台 Spark 值得优先试。把它当无头节点通常最简单：原装电源、10GbE 管理、充足净空、SSH/容器开发；显示保留维持默认，4TB 盘做 cache，重要数据同步到其他位置。先用 30–70B 模型建立性能直觉，再冲击 100–200B，避免第一天就把容量顶满。

### 21.2 面向小团队

建立共享调度、用户隔离、模型 cache 管理与版本锁定。单台先验证利用率；只有明确因容量/吞吐受限且 runtime 支持时再加第二台。两机用批准一根 DAC，管理流量走 10GbE，计算走 CX-7。不要在没有回归与运维人的情况下把实验双机当生产 HA——两台做一个分布式作业时，任一节点失败都可能使作业失败。

### 21.3 面向企业/高校实验室

把 Spark 纳入资产、补丁、日志、备份、漏洞与 RMA 流程；为 Arm64 建内部镜像；用预生产环验证 DGX OS/firmware 更新。多台集群使用 Sync 简化基础网络，但另行部署 scheduler/orchestrator、共享存储、身份与监控。采购合同要区分 Founders 与 OEM 支持 entitlement，NVIDIA AI Enterprise—DGX Spark entitlement 也应与其他 AI Enterprise 许可分开核对。[H16]

### 21.4 面向边缘/现场

只有在室内、5–30°C、可保持净空与稳定电源时按原形态部署。否则需工程外壳、环境与电源设计，并重新做温升/无线/震动/尘埃验证。将确定性控制与安全回路留给专用控制器，Spark 负责高层 AI。准备远程电源、离线恢复、备机与数据同步。

### 21.5 一条底线

**买 DGX Spark 的理由应是它的系统组合：128GB coherent UMA + Blackwell CUDA + 200G ConnectX-7 + 240W 桌面形态。不要只因“1 PFLOP”购买，也不要只因“128GB”就假定目标模型实用。** 一份通过目标模型、目标精度、目标上下文、目标并发、目标软件版本和目标环境验证的 PoC，价值高于几十张没有共同口径的峰值表。

---

## 22. 官方尚未公开的信息与持续复核项

本章已经覆盖截至 2026-08-04 可核对的官方硬件规格、架构、网络、功耗、机械、性能口径和部署方法。若要继续提高证据强度，优先补充：

1. NVIDIA 若发布 GB10 专属 architecture/technical brief：补 SM/Tensor/RT 数量、cache、各精度 dense/sparse 峰值与 C2C 绝对带宽。
2. NVIDIA 若发布 service manual：补拆机、SSD/风扇/电池可维护性、FRU、保修与扭矩/ESD 程序。
3. 官方 USB/display validation matrix：补逐口 USB 速率、DP lane、并发显示模式与分辨率。
4. 官方 thermal/acoustic lab data：补风扇曲线、各 ambient 的持续频率、表面温度与多台声学。
5. 官方 NCCL baseline：补 2/3/4 节点各 collective、message size、拓扑与交换机结果。
6. 独立实验室用公开脚本复测：补 tokens/s、TTFT/ITL、能耗/token、SSD、10/200GbE、长期稳定性。
7. OEM GB10 横向表：所有机械、供电、SSD、支持与固件需逐厂商一手数据，不能继承 Founders 数字。
8. 中国市场资料：补 CCC 标签、当地 SKU、电源线、保修主体、价格与可采购的批准线缆。

在上述资料公开前，对应项目应保持“未公开/待验证”，不以社区猜测填空。

---

## 23. 章节小结

DGX Spark 的硬件设计围绕一个清晰取舍：用 GB10 把 Arm CPU、Blackwell iGPU 和 coherent unified memory 结合，在 240W、1.2kg 的桌面包络内提供 128GB 容量，再用 ConnectX-7 将容量扩展到软件定义的多节点系统。它牺牲了传统独显的模块化升级、HBM 级带宽和 x86 无障碍兼容，也没有公开证明数据中心服务器的全部冗余与管理功能。

其最可靠的能力判断来自以下顺序：先看 128GB 是否让目标模型“可进入”；再看 273GB/s、量化和 kernel 是否让它“够快”；再看 Arm64、SSD、I/O、温度和电源是否让工作流“可持续”；需要双机时，最后看 200G Ethernet/RoCE 与并行策略是否让扩展“有效”。任何跳过中间步骤、直接从 1 PFLOP 或 405B 得出结论的评估，都把容量、计算、通信和软件混成了一个数字。

本章的所有换算均保留假设，所有未知都保留为空白，所有厂商性能都明确标注厂商口径。这正是评估新型一体化 AI 系统所需的基本纪律：**规格决定可能性，架构决定瓶颈，软件决定兑现程度，实测决定是否适合你的工作。**

---

## 附录 A：模型容量预算工作表

这一附录不是模型兼容名单，而是一套在拿到任意新模型时都能重复使用的估算方法。所有结果均为 **[推断]**，最终必须以目标 runtime 的峰值内存实测替换。

### A.1 输入字段

先收集以下字段，缺少任何一项就在表里写“未知”，不要偷偷用默认值：

| 字段 | 说明 |
|---|---|
| `P_total` | 总参数数；MoE 容量按总参数，不按 active 参数 |
| `P_active` | 每 token 激活参数；用于粗估计算/带宽，不替代总容量 |
| `bits_weight` | 权重平均有效 bit；混合精度需按层加权 |
| `scale_overhead` | quant scale、zero point、group metadata、padding |
| `L` | Transformer 层数 |
| `N_kv_heads` | KV heads；不要误用 query heads |
| `D_head` | 每 head dimension |
| `T_input` | 最大输入 token |
| `T_output` | 最大输出 token |
| `B` | 同时驻留的序列/并发 |
| `bytes_kv` | KV cache 每元素字节 |
| `workspace` | runtime/TensorRT/attention/graph workspace |
| `OS_base` | 启动后 OS、桌面、服务、page cache 的稳态占用 |
| `other_models` | embedding/reranker/draft model/vision encoder |
| `margin` | 为瞬时峰值、碎片、更新保留的余量 |

### A.2 估算公式

```text
M_weight_raw = P_total × bits_weight / 8

M_weight_runtime = M_weight_raw
                 + M_scale_metadata
                 + M_padding_alignment
                 + M_unquantized_layers
                 + M_duplicate_during_load

M_KV = 2 × L × N_kv_heads × D_head
     × (T_input + T_output) × B × bytes_kv

M_inference_peak = M_weight_runtime + M_KV + M_workspace
                 + M_other_models + M_OS_base + M_display
                 + M_network + M_margin
```

`M_duplicate_during_load` 可能只在冷启动/格式转换时出现，却仍决定模型能否启动。若框架用 mmap，文件 page cache 与 RSS 的关系也可能使“把各进程 RSS 相加”产生 double counting。应同时看 PSS、cgroup memory、`/proc/meminfo` 和框架日志。

训练/微调扩展式：

```text
M_train_peak = M_weight_runtime
             + M_gradient
             + M_optimizer
             + M_master_weight
             + M_activation
             + M_collective_buffer
             + M_framework + M_OS + M_margin
```

LoRA 只显著减少可训练权重及相应 optimizer/gradient，不消除基座权重和 activation。Activation checkpointing 以额外重算换容量；FSDP/ZeRO 以通信换分片；offload 以 PCIe/内存/SSD I/O 换容量。每一种“省内存”都可能把瓶颈移到别处。

### A.3 四个容量情景

#### 情景一：32B dense、4-bit、单用户

纯权重下界 `32B × 0.5B = 16GB`。即使量化元数据、workspace、长上下文和 OS 使实际占用翻倍，也远低于 128GB，通常有充足空间做开发工具、RAG 或更长 context。性能更可能由 kernel、bandwidth 和 batch 决定，而非总容量。

这只是方向判断。若模型包含巨大 vision encoder、多个 adapters 或 100 万 token KV，仍可能消耗大量内存。

#### 情景二：70B、8-bit 与 4-bit 比较

8-bit 纯权重约 70GB，4-bit 约 35GB。8-bit 仍可能装入，但给 KV、并发和其他服务的空间显著较少；4-bit 容量宽裕，却需验证任务质量与 kernel 性能。选择不能只问“哪个更小”：

- 8-bit 若质量更稳、吞吐满足 SLA，可优先；
- 4-bit 若允许更长 context/更高并发且质量合格，可能更有价值；
- 若 4-bit kernel 回退/转换开销大，实际未必更快。

#### 情景三：120B、4-bit

纯权重下界 60GB。表面上只占一半，但大模型层数与 KV、workspace 也更大；冷加载可能出现原始/转换双份。仍属于单机可重点 PoC 的规模，但必须跑最长输入和业务并发，而非只成功生成一个 token。

#### 情景四：200B、4-bit

纯权重下界 100GB，距物理 128GB 只剩 28GB；显示默认 2GB、OS、runtime、scale、KV、网络和余量全部从中扣。若实际格式平均高于 4-bit或有未量化层，单机余量会迅速消失。这正是官方“up to 200B”必须与具体 playbook/量化绑定理解的原因。[H01][H02]

### A.4 决策颜色

可用一个非官方、保守的初筛灯号，随后必须 PoC：

- **绿：** 目标稳态峰值低于实机可用内存 70%，最长场景无 swap；
- **黄：** 70%–85%，需要完整冷启动、长上下文、并发和 8h soak；
- **橙：** 85%–95%，容易受版本、display、page cache、碎片影响；应量化/分片/降并发；
- **红：** 超过 95% 或依赖持续 swap 才完成；不作为生产可行证明。

这些百分比是工程门槛示例，不是 NVIDIA 保证。团队可依据可用性和重启代价调整，但必须在文档中固定。

---

## 附录 B：只读盘点命令与证据保存

下面命令用于盘点，具体输出随版本变化。执行前仍应理解本地安全政策；不要把包含序列号、MAC、用户名或内部 IP 的原始输出直接公开。

### B.1 系统与 CPU

```bash
uname -a
cat /etc/os-release
lscpu
getconf LEVEL1_DCACHE_LINESIZE
```

验证目标：`aarch64`/Arm64、20 CPU、内核/DGX OS 与报告一致。`lscpu` 的 cache 汇总方式可能不同于架构资料，不应因单位/聚合展示差异直接判故障。

### B.2 GPU 与 CUDA

```bash
nvidia-smi
nvcc --version
python3 - <<'PY'
import torch
print(torch.__version__)
print(torch.cuda.is_available())
print(torch.cuda.get_device_name(0) if torch.cuda.is_available() else "no CUDA")
print(torch.cuda.get_device_properties(0) if torch.cuda.is_available() else "")
PY
```

在 UMA iGPU 上，`nvidia-smi` 的 `Memory-Usage: Not Supported` 可为预期。[H08] 应用可分配量不要只看单个 GPU 字段。

### B.3 内存

```bash
cat /proc/meminfo
free -h
vmstat 1 10
cat /proc/pressure/memory
```

保存 idle、模型加载后、最大 context、最大并发四个时间点。`vmstat` 的 `si/so` 持续非零是 swap 活动线索；PSI 能显示等待压力。不要为了得到更漂亮的结果，在生产机随意 drop cache；官方优化页给出的 drop cache workaround 仅适合受控调试，并会改变系统状态。[H13]

### B.4 PCIe、USB 与显示

```bash
lspci -nn
lspci -tv
lsusb -t
```

若工具可用，再用 `udevadm info` 绑定物理端口、设备和驱动。USB-C Alt Mode 与显示组合常需要实际插接验证，命令输出不能替代画面稳定性。

### B.5 NVMe

```bash
lsblk -o NAME,MODEL,SERIAL,SIZE,ROTA,TYPE,FSTYPE,MOUNTPOINTS
sudo nvme list
sudo nvme smart-log /dev/nvme0
sudo nvme id-ctrl /dev/nvme0
```

公开报告应脱敏 serial。SMART/health 字段保存 power cycles、power-on hours、data units written、temperature、media errors 与 percentage used。若设备名不同，先用 `nvme list` 确认，不能盲目套 `/dev/nvme0`。

### B.6 常规网络与 ConnectX-7

```bash
ip -br link
ip -br address
ethtool <interface>
ibdev2netdev
rdma link
lspci -nn | grep -i -E 'ethernet|network|mellanox|nvidia'
```

`ethtool` 应在确认接口名后运行。保存 link mode、speed、driver、firmware 与 error counters。物理 QSFP 到 Linux 名称按官方对应表核对，[H04] 但自动化最好用 MAC/PCIe relation，不只匹配字符串。

### B.7 监听面与启动服务

```bash
ss -lntup
systemctl --failed
systemctl list-units --type=service --state=running
```

输出可能含内部服务信息，应作为安全材料处理。重点是建立“批准监听基线”，升级后比较新增/消失端口，而不是一次性截图。

### B.8 日志

```bash
journalctl -b -p warning
dmesg --level=err,warn
```

某些命令需权限。记录时间同步状态，使模型错误、OOM、网卡 reset 和温度事件可关联。日志收集不能包含 secret、prompt 敏感数据或模型授权凭据。

---

## 附录 C：Benchmark 报告空白模板

```markdown
# DGX Spark Benchmark Record

## 1. Objective
- Business question:
- Pass/fail threshold:
- Date/time/timezone:
- Operator:

## 2. Hardware
- Vendor/SKU/part number:
- GB10 / memory:
- SSD model + firmware:
- Power adapter:
- Display configuration / reserved memory:
- ConnectX-7 firmware / cable / switch:
- Placement clearance / ambient temperature:

## 3. Software
- DGX OS / kernel:
- UEFI / EC / SoC firmware:
- Driver / CUDA / NCCL:
- Container image digest:
- Framework version or git commit:
- Compiler flags:

## 4. Model
- Repository + exact revision:
- Architecture: dense/MoE; total/active parameters:
- Quantization / KV dtype:
- File hashes:
- Runtime options:

## 5. Workload
- Prompt dataset + hash:
- Input length distribution:
- Output length distribution:
- Batch / concurrency:
- Warmup / duration / repetitions:

## 6. Results
- Load time:
- TTFT P50/P95/P99:
- ITL P50/P95/P99:
- Prompt/output/aggregate tokens/s:
- Peak UMA / MemAvailable / swap:
- Wall power avg/peak; energy per 1K tokens:
- Temperature / clock / fan:
- Error count / OOM / retry:
- Quality benchmark:

## 7. Dual-node (if applicable)
- Topology / interfaces / negotiated speed:
- Ethernet/RDMA bandwidth + latency:
- NCCL collective by message size:
- Single-node baseline:
- Scaling efficiency:

## 8. Conclusion
- Passed requirements:
- Failed requirements:
- Uncertainties:
- Reproduction commands:
- Raw artifacts location:
```

模板要求写失败项和不确定性。只保留最佳结果、删掉失败 run 会制造幸存者偏差。原始日志、配置、容器 digest 与模型 hash 应存到不可随意覆盖的位置。

---

## 附录 D：术语速查

| 术语 | 本章中的准确含义 |
|---|---|
| GB10 | DGX Spark 使用的 Grace Blackwell Superchip；不是 GB200/GB300 的同义词 |
| SoC | CPU、GPU 和多个 I/O/加速单元高度集成的系统级芯片 |
| UMA | CPU/GPU 共享物理 DRAM 的统一内存架构；不等于无限带宽或 GPU 独占 |
| Coherent | 处理器之间有一致性机制；不表示访问延迟完全相同 |
| NVLink-C2C | chip-to-chip coherent interconnect；不是两台 Spark 之间的外部线缆 |
| CUDA core | 通用 GPU 运算核心计数；跨架构不能仅按数量比性能 |
| Tensor Core | 面向矩阵/AI 低精度运算的专用路径；性能依 dtype、shape、sparsity |
| TOPS/PFLOP | 每秒操作数量单位；必须连同精度、dense/sparse 和理论/实测 |
| NVFP4 | NVIDIA 4-bit 浮点量化/计算格式与 scaling 方案；运行时并非所有数据都 4 bit |
| LPDDR5x 8533 | 等效数据率表示；与约 4266MHz 基准时钟相对应 |
| TDP | 热设计功率，不是插座实际功耗的固定值 |
| QSFP/QSFP112 | 高速可插拔连接器/模块家族；线缆标称能力不改变 Spark 200G 端口上限 |
| RoCE | RDMA over Converged Ethernet；仍基于 Ethernet，不等于原生 InfiniBand |
| NCCL | NVIDIA 集合通信库；负责 all-reduce 等，不是完整集群调度器 |
| FSDP | Fully Sharded Data Parallel；以分片和通信降低单节点训练状态容量 |
| Tensor parallel | 将张量/层内运算跨设备切分；常有频繁 collective |
| Pipeline parallel | 将层段分配给不同阶段；需管理 bubble 和 microbatch |
| TTFT | 从请求到第一个输出 token 的时间 |
| ITL | 连续输出 token 之间的延迟 |
| SED | Self-Encrypting Drive；是否满足安全要求取决于启用、标准与密钥管理 |
| P4242 | Founders Edition 合规材料中的 DGX Spark 型号 |
| OEM GB10 system | 第三方厂商基于 GB10 的系统；机械/固件/支持不自动等同 Founders |

---

## 附录 E：给评审委员会的十问

1. 我们要解决的是“装不下”还是“跑不快”？若是后者，现有模型的带宽/计算/软件瓶颈证据是什么？
2. “1 PFLOP”比较表是否把 FP4+sparsity 与同口径数据比较，还是拿 FP32/BF16 混比？
3. 目标模型在最长上下文和目标并发时，真实峰值 UMA 多少？是否发生 swap？
4. 每个关键二进制和容器都有 Arm64 版本吗？闭源供应商是否书面支持？
5. 单机 128GB 不够时，runtime 是否真正支持 Spark 双机分片？双机对延迟的代价是多少？
6. 200G 网络的批准线缆、交换机、运维和安全域是否已计入预算？
7. 设备能否在 5–30°C、官方净空、原装电源和 UPS 条件下持续运行？
8. 未公开的 SSD 耐久、ECC/RAS、USB/display、BMC/冗余需求是否会成为否决项？
9. 更新回归、备份恢复、RMA 和备用容量由谁负责？OEM 与 Founders 的 entitlement 是否清楚？
10. PoC 是否用真实模型、真实数据、真实质量门槛和 8–24h 稳态，而不是只跑一次 demo？

如果十问中有三项以上只能回答“应该没问题”，项目仍处于探索阶段；最有效的下一步是补证据，不是继续扩张峰值表。
