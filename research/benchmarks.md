# 第三方基准、性能争议与实测方法审计

> 资料截止：2026-08-04。本章讨论 NVIDIA DGX Spark 及同一 GB10 平台的第三方性能证据。它不是把若干媒体柱状图重新排版，而是回答四个问题：数字究竟测了什么；条件是否足以复现；哪些差异来自硬件、软件或测试口径；读者据此还能、以及不能做出什么判断。来源的 URL、访问日期、环境完整度和复现评级见 [sources-benchmarks.md](./sources-benchmarks.md)。

## 0. 先给结论：Spark 的真实性能不是一个数字

DGX Spark 同时具有一个很大的容量优势、一个很醒目的理论算力数字，以及一个远低于数据中心 Blackwell HBM 的内存带宽。三件事都是真的，但分别描述不同约束。128 GB 统一内存让单机能够装入普通 24 GB 或 48 GB 显卡放不下的模型；“最高 1 PFLOP”描述带结构化稀疏性的理论 FP4 峰值；273 GB/s 是 CPU、GPU 和系统共同使用的 LPDDR5x 标称带宽。把其中任意一项当成全部应用性能，都会得出错误结论。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

本章把陈述分成四类，正文不省略标签：

- **[官方事实]**：产品规格、格式定义、驱动限制、官方命令或厂商在明确配方下的数字。它可以回答“厂商承诺什么”，不能自动回答独立用户必然得到什么。
- **[第三方实测]**：媒体或独立测试者实际跑出的读数。样机由厂商提供、命令不完整或仅有一次运行时，仍然是实测，但证据强度会降低。
- **[社区观察]**：论坛、个人仓库和调试帖里的结果。它很擅长暴露 `--mmap 0`、CUDA Graph、kernel dispatch、固件和 NIC 等隐藏变量，但不能用一个帖子建立普遍排名。
- **[可复现推导]**：由公开规格与测量通过明确公式得到的估算。推导必须同时写出假设；假设不成立，结论也随之失效。

### 0.1 面向采购与部署的摘要表

| 问题 | 当前证据允许的结论 | 不能据此推断 |
|---|---|---|
| “1 PFLOP”真实吗 | **[官方事实]** 它是带稀疏性的理论 FP4 峰值；并非伪造，但不是 dense BF16、FP8 或 token/s。第三方 MAMF 在未完整公开命令的条件下测到约 207 TF FP8、101 TF BF16，与从官方稀疏 FP4 逐级折算出的 dense 250/125 TF 同量级。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S23](./sources-benchmarks.md#s23--the-registerstrix-halo-vs-dgx-spark-深度测试) | 不能说“实际只有广告的十分之一”，也不能由 1 PFLOP 推出任一模型的 token/s；未知 kernel 形状、稀疏率、利用率和内存瓶颈时，百分比没有统一分母。 |
| 128 GB 等于多少模型空间 | **[官方事实]** 128 GB 是 CPU、GPU、固件、显示、OS、page cache、模型、KV cache 和工作区共享的 UMA；`nvidia-smi` 的 iGPU 显存统计不受支持。新版本显示预留常为 2 GB、可设 4 GB。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues) [S04](./sources-benchmarks.md#s04--dgx-spark-release-notes) | 不能承诺 128 GB 权重一定装得下，也不能把 `free -h` 的一个瞬时值当成稳定可分配上限；“200B 可运行”不等于任意 200B BF16 或任意上下文可运行。 |
| 273 GB/s 意味着什么 | **[可复现推导]** 对 batch 1、内存受限的 dense decode，可用 `有效带宽/每 token 必须读取的字节` 做一阶上限；社区 Qwen3-32B Q4_K_M 约 18 GB、10.7 tok/s 对应约 193 GB/s 隐含流量，即标称带宽约 71%。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench) | 不能把 273 GB/s 全给 GPU、不能把标称带宽当持续有效带宽；MoE 只激活部分专家，不能用整个模型文件做同一除法。 |
| 开箱 Ollama 数字能否排名 | **[第三方实测]** STH 的早期样机记录能证明“该版本能运行、体验在某个量级”，也能发现初版功耗/NIC 行为。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) | 模型 artifact、prompt、context、Ollama version 和重复均不全，不能加入正式排行榜，更不能与新版本 llama.cpp 或 vLLM 表格混排。 |
| OEM 会不会更快 | **[第三方实测]** StorageReview 的同类 GB10 OEM 在 AI throughput 上集中在较窄范围，但风道、CPU/GPU/NVMe/NIC 温度和适配器有差异；Acer、Gigabyte、Dell、FE、ASUS 的热行为并非完全相同。[S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review) | 不可凭风道照片或一次样机给 OEM 永久排序；稳态模型吞吐相近不代表加载、噪声、SSD 或寿命相同。 |
| 哪个 runtime 最快 | 公开证据显示 vLLM、SGLang、TRT-LLM、llama.cpp 各自会因模型格式、CUDA Graph、attention backend、kernel 覆盖、调度模式和版本改变。一次 SGLang 配置修正就把 aggregate output 从约 243 提到 293，再调到 323 tok/s。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果) | 没有同一模型字节、同一 tokenizer、同一请求集、同质量、同版本锁定的矩阵，不能给 runtime 总榜。 |
| 双机是否接近两倍 | **[第三方实测]** 取决于 TP/PP、batch、模型和通信。GPT-OSS-120B 在 StorageReview 的 BS128 Equal 中 PP 比 TP 高约 2.20 倍，但 BS1 是 TP 更快；官方 1/2/4 机 Llama 70B 的 TPOT 改善接近节点数增长，TTFT 则不线性。[S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review) [S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark) | 原始 RDMA 189.85 Gb/s 不能直接等同 NCCL 或应用加速比；节点翻倍也不保证成本、能耗或单请求速度翻倍。 |
| Spark 是否“240 W” | **[官方事实]** 240 W 是随附 PSU；GB10 TDP 为 140 W。**[第三方实测]** STH 初版样机 LLM 常约 60–90 W wall、CPU+GPU stress 略低于 200 W；StorageReview 的约 70 W 是 GPU telemetry；三者不是同一量。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review) | 不能把 PSU、SoC TDP、GPU telemetry 与 AC wall power 互换；也不能用瞬时 W 代替完成任务的 Wh。 |
| Mac/Strix 横向能说明什么 | 同一 llama.cpp、同一 GGUF 和同一 harness 可以比较完整平台路径；结果往往是 Apple 某些 decode 领先、Spark 某些 prefill/长上下文领先，且具体模型改变结论。[S17](./sources-benchmarks.md#s17--framework-社区同一-gpt-oss-120b-gguf-比较-spark-与-strix-halo) [S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai) | 用 Mac+MLX 对 Spark+CUDA 测的是两个“最佳软件栈”，不是纯 silicon；MLX 不是 llama.cpp 的 Metal backend，也不能在 Spark 上作对照。[S30](./sources-benchmarks.md#s30--apple-mlx-与-mlx-lm-官方仓库) |

## 1. “1 PFLOP”争议：单位、稀疏与工作负载必须对齐

### 1.1 官方数字究竟说了什么

**[官方事实]** NVIDIA 产品页给出“最高 1 PFLOP FP4”，脚注限定为带稀疏性的理论 FP4 运算。这里至少有四层限定：`最高` 表示峰值而不是持续值；`FP4` 表示特定低精度路径；`稀疏` 表示满足硬件规定结构时可跳过部分乘加；`FLOP/s` 是算术吞吐，不是模型输出 token/s。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页)

常见但错误的读法，是把 1 PFLOP 与 BF16 GEMM、任意量化模型、甚至 llama.cpp decode 直接比较。理论峰值可按精度和稀疏定义做数量级换算：如果同一硬件路径中移除 2:4 之类结构化稀疏收益，dense FP4 可先近似为 500 TFLOP/s；数据宽度翻倍至 FP8，再近似为 250 TFLOP/s；再到 BF16，约 125 TFLOP/s。这只是架构级折算，不保证所有指令形状、累加类型、时钟或 kernel 都正好保持二倍关系。

**[第三方实测]** The Register 用 MAMF 报告约 207 TFLOP/s FP8、101 TFLOP/s BF16，并据前述推导分别计算为约 83% 和 81% 的 dense 理论值。[S23](./sources-benchmarks.md#s23--the-registerstrix-halo-vs-dgx-spark-深度测试) 这个结果对澄清“只有广告一半”很有价值：如果有人拿 101 TF BF16 去除 1,000 TF sparse FP4，得到 10.1%，分母就错了；拿 101 去除约 125 TF dense BF16，才是同精度同稀疏口径的比较。

但是本章不给该 MAMF 结果 A 级复现评价。报道没有在正文固定 MAMF commit、完整构建参数、矩阵尺寸集合、预热、时钟和每次原始输出。101/207 只能说明第三方在某条矩阵路径上得到接近折算峰值的量级，不能证明所有 BF16/FP8 kernel 都能达到这个比例，更不能证明 LLM 端到端可维持该利用率。

### 1.2 低精度格式并不等于“每个参数恰好半字节”

**[官方事实]** NVFP4 不是只把每个数塞进 4 bit。NVIDIA 的格式说明包含 4-bit value、每 16 个值一个 E4M3 scale，以及 tensor 级 FP32 scale；MXFP4 的分组粒度又不同。[S09](./sources-benchmarks.md#s09--nvidianvfp4-格式说明) 因此，参数字节数包括数值、scale、可能的 zero point、alignment 和封装 metadata。模型部署还要考虑未量化层、embedding、lm_head、KV cache、workspace 与 runtime buffers。

同样写作“FP4”的两条记录也可能不公平：一条是经过校准的 NVFP4 safetensors，使用 TRT-LLM fused kernel；另一条是 MXFP4 GGUF，使用 llama.cpp；第三条是运行时动态量化。三者的权重字节、scale 粒度、accumulator、算子覆盖与质量都可能不同。速度更快但准确率明显下降，不能自动称为“性能更好”；至少要补充 perplexity 或与任务相符的 eval，才可做等质量比较。

### 1.3 为什么 token/s 很难接近算力峰值

LLM 的 prefill 和 decode 是两类不同算术强度：

- prefill 一次处理许多 prompt token，矩阵乘法能复用权重，batch/sequence 维度较大，较容易提高 Tensor Core 利用率；所以 Spark 常在长 prompt 的 pp tok/s 上显示强项。
- batch 1 decode 每步只产生一个 token，通常要重新访问大量权重，算术强度低，更容易由内存带宽、kernel launch、KV 访问和同步限制；这时再高的 FP4 乘加峰值也可能闲置。
- MoE 每个 token 只激活部分专家，active parameters 使 decode 流量低于 total parameters，但 routing、专家不均衡和小 GEMM 也可能降低算力利用率。
- 长上下文增加 KV 读取、attention 计算与 cache 管理；因此同一模型在 2K 与 32K context 的 decode 不是同一个问题。

这解释了 llama.cpp 表中一个常见组合：GPT-OSS-120B MXFP4 的 pp2048 能达到约 2444 tok/s，tg32 约 58.72 tok/s；到了 32K depth，pp 约 1567、tg 约 42.76。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表) 二者不能相加，也不能说前者是“生成速度”。pp 是处理已有输入，tg 才是该 harness 下的增量生成；深上下文下降说明 KV/attention/工作集发生变化。

### 1.4 对“广告缩水”的严格裁决

合理批评应当写成：“官方把最有利的 sparse FP4 theoretical peak 放在标题位置，普通用户若不知道 precision/sparsity，很容易误解为应用可持续性能；产品页没有在同一视觉层级给出 BF16/FP8 dense、内存 roofline 和代表性 token/s。”这是一项传播透明度批评。

不合理批评则是：“我在一个未说明模型的 BF16 或 LLM workload 中看到约 100 TF/某个 token/s，所以产品只有 1 PFLOP 的十分之一。”它混合了精度、稀疏、算术与端到端单位。John Carmack 相关二手报道记录了约 100 W、性能不及预期、热与重启等质疑，但没有公开 workload、计量位置、软件版本和日志，只能作为需要复核的问题清单，不能用来宣布普遍故障。[S26](./sources-benchmarks.md#s26--toms-hardware用户质疑-dgx-spark-性能)

更可靠的提问方式是：在固定模型制品、runtime commit、输入输出长度和并发下，报告 pp、tg、TTFT、TPOT、E2E、功耗与质量；另用固定版本的 GEMM microbenchmark 报告各精度与矩阵形状的利用率。两个实验互相解释，但不互相冒充。

## 2. 128 GB 与 273 GB/s：容量大，不等于显存独占或 HBM 速度

### 2.1 “统一”意味着共享责任，不是 128 GB GPU 专属显存

**[官方事实]** GB10 的 128 GB LPDDR5x 是 coherent unified system memory，CPU、GPU 与系统其他组件共享。[S02](./sources-benchmarks.md#s02--dgx-spark-hardware-overview) NVIDIA 已知问题明确指出，iGPU 上 `nvidia-smi` 的显存使用量不受支持；`cudaMemGetInfo` 也可能因 swap/reclaim 报出少于最终可分配的容量。官方建议结合 `/proc/meminfo` 的 `MemAvailable` 和 `SwapFree` 理解系统，但同时承认没有一个指标可独立代表安全余量。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

因此“模型文件 117 GB，小于 128 GB，所以一定能跑”不是有效容量证明。至少要建立以下预算：

```text
总占用 ≈ 权重常驻
       + KV cache
       + runtime / CUDA context / graph / allocator
       + 临时 workspace 与量化 scales
       + tokenizer / server / Python / page cache
       + OS、桌面与显示预留
       + 避免 reclaim、swap、OOM 和尾延迟恶化的安全余量
```

其中显示预留在较新 release notes 中默认为 2 GB、可配置为 4 GB；这不意味着其余 126 GB 都能无风险交给模型。[S04](./sources-benchmarks.md#s04--dgx-spark-release-notes) 不同固件、是否接显示器、桌面服务、容器和并发都会改变可用量。十进制 128 GB 与 `free -h` 常见 GiB 表示也会产生表面差异。

KV cache 不能只用“上下文长度 × 某常数”估计。对标准 attention 的粗略式为：

```text
KV bytes ≈ 2 × layers × kv_heads × head_dim × bytes_per_element
           × cached_tokens × concurrent_sequences
```

前面的 2 表示 key 与 value。GQA/MQA 降低 kv_heads；滑动窗口限制实际 cache；MLA 采用另一结构；KV FP8/FP4 改变 bytes；prefix cache 可在请求间共享部分页面；paged KV 的 block、碎片和 allocator 会带来额外开销。没有架构配置和 server 参数，不能从“128K context”反推精确容量。

官方“单机可运行至 200B、双机至 405B”应被解释为存在某些量化、框架与上下文配方能够装载和推理，不是所有同参数规模模型的无条件承诺。[S02](./sources-benchmarks.md#s02--dgx-spark-hardware-overview) 200B dense BF16 权重本身约 400 GB；若要进入 128 GB，必然涉及低比特、MoE active subset、分片或其他压缩。营销中的参数数只说明模型规模标签，没有说明每 token 活跃参数、权重存储和剩余 KV 空间。

### 2.2 273 GB/s 是标称共享带宽，不是应用保证

**[官方事实]** 内存接口 256-bit、带宽 273 GB/s。[S05](./sources-benchmarks.md#s05--dgx-spark-porting-guide-overview) 这个数可作为物理 roofline 的一项输入，但应用有效带宽会受到 CPU/其他设备争用、读写比例、访问合并、量化 unpack、cache、NUMA/一致性、kernel 间隙、时钟和温度影响。

对 batch 1 dense decode，可以做有用但保守的一阶推导：假设每生成一个 token 必须把所有 active weights 从内存流过一次，其他流量暂时忽略，则：

```text
理想 decode 上限 tok/s ≤ 273 GB/s ÷ active_weight_bytes_per_token
```

社区公开的 Qwen3-32B Q4_K_M 文件约 18 GB，测得约 10.7 decode tok/s。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench) 若粗略假设每 token 读 18 GB，则隐含权重流量为：

```text
18 GB/token × 10.7 token/s ≈ 193 GB/s
193 ÷ 273 ≈ 70.7%
理想 roofline 273 ÷ 18 ≈ 15.2 token/s
```

**[可复现推导]** 这表明测量并非只利用了极小一部分标称带宽，同时也说明约三成差距足以由 scales、KV、激活、内存效率与 kernel 间隙解释。它不是精确 profiler 结论：文件大小不等于每步实际 DRAM bytes，压缩块可能缓存，embedding/lm_head 可能有不同精度，GB/GiB 也需统一。要把推导升级为实测，必须配合 Nsight/CUPTI 或硬件 counter 的 DRAM read/write bytes。

对 GPT-OSS-120B MXFP4 约 59.02 GiB 文件，不能做 `273/59≈4.6 tok/s` 后再宣布 58.72 tok/s“不可能”。它是 MoE，单 token 只调用部分专家；全文件容量决定能否装下，active expert bytes 更接近每步带宽需求。反过来，也不能只拿 active parameter 名称估算，因为路由不均、共享层、KV、expert batching 和小矩阵效率仍然存在。

### 2.3 公开深上下文表展示了真实退化，而不是一个常数

llama.cpp 上游当前 Spark 表固定较多条件：Ubuntu kernel 6.11.0-1016、driver 580.95.05、CUDA 13.0、commit `11fb327bf`/build 7941、flash attention、`--mmap 0`、ubatch 2048。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表) 选取单 batch 数据：

| 模型与制品 | 体积/结构 | 浅层 pp2048 | 浅层 tg32 | 4K pp/tg | 8K pp/tg | 16K pp/tg | 32K pp/tg |
|---|---:|---:|---:|---:|---:|---:|---:|
| GPT-OSS-20B MXFP4 | 11.27 GiB，MoE | 4505.82 | 83.43 | 4158 / 79.22 | 3994 / 75.22 | 3450 / 70.36 | 2689 / 61.65 |
| GPT-OSS-120B MXFP4 | 59.02 GiB，MoE | 2443.91 | 58.72 | 2309.84 / 55.67 | 2216.68 / 52.87 | 1956.31 / 49.45 | 1567.08 / 42.76 |
| Qwen3-Coder-30B-A3B Q8_0 | 30.25 GiB，MoE | 2986.97 | 61.06 | 2633 / 54.77 | 2354 / 48.02 | 1908.86 / 40.23 | 1348.17 / 30.21 |
| Qwen2.5-Coder-7B Q8_0 | 7.54 GiB，dense | 2250.28 | 29.43 | — | — | — | 1471.23 / 22.51 |
| Gemma 3 4B Q4 | 2.35 GiB，dense | 5948.74 | 81.05 | — | — | — | 5023.30 / 62.28 |
| GLM-4.7 Flash Q8 | 29.65 GiB，MoE | 2364.18 | 48.68 | — | — | — | 567.20 / 32.65 |

这些数的价值不是给模型质量排名，而是显示 context sensitivity。GPT-OSS-120B 从浅层到 32K，decode 约下降 27%；Qwen3-Coder-30B-A3B 约下降一半；GLM-4.7 Flash 的 pp 下降尤其显著。模型 attention 结构、KV 实现和 kernel 覆盖不同，不能用一个“Spark 固定是 50 tok/s”概括。

表中 tg32 的输出很短，适合快速 microbenchmark，但会放大固定启动、boost clock 与统计噪声的影响。生产审计还应至少测 OSL 256/1024，热浸泡后重复，并报告 EOS 是否提前终止。短输出表适合回归 kernel，不足以证明长会话体验。

### 2.4 内存容量与速度的采购含义

如果任务是“单机装下一个约 60–100 GB 的低比特模型并以交互速度探索”，128 GB UMA 是核心价值；普通消费显卡即使计算或带宽更高，也可能根本无法无卸载地容纳。如果任务是“小模型最大 batch 的极致吞吐”，273 GB/s LPDDR 与数据中心 HBM 的差距会更明显，容量优势未必转化为价格/吞吐优势。如果任务是微调，还要为 optimizer、gradients、activations 与 checkpoint 留空间，不能沿用纯推理预算。

因此应把采购问题从“它有多少 TFLOPS”改写为四项：精确模型制品能否在目标上下文和并发下稳定驻留；pp/tg/TTFT/TPOT 是否满足服务目标；完成任务的 Wh 与总成本；软件版本是否有成熟 kernel。容量决定可行性，带宽与计算决定速度，runtime 决定二者能否兑现。

## 3. 测量语言：先拆指标，再谈快慢

### 3.1 最少必须分开的指标

一个可审计的 LLM benchmark 不应只输出“tokens/sec”。至少分开：

- **Prompt throughput（pp tok/s）**：处理输入 token 的速率。应注明是单请求还是 aggregate、是否复用 prefix cache。
- **Generation/output throughput（tg tok/s）**：生成 accepted output token 的速率。并发测试必须同时给 aggregate 与 per-request 分布。
- **TTFT**：请求到首个输出 token 的时间，包含或不包含排队必须说明。
- **TPOT**：首 token 后相邻输出 token 的平均或分位时间；`1/TPOT` 近似单流 decode 速率，但 scheduler 和 speculative decoding 下需谨慎。
- **ITL**：inter-token latency 分布，比平均 TPOT 更能发现卡顿。
- **E2E latency**：从请求提交到完成，包含 queue、prefill、decode 和网络客户端开销。
- **Goodput**：在 TTFT/TPOT SLO 内成功完成的 token 或请求，不是所有吞吐。
- **失败率与实际 token**：OOM、timeout、早停和被截断请求必须进分母；不能只统计成功最快的部分。
- **任务能耗**：总 Wh/J、J/successful output token，注明是否扣除 idle；不能只报瞬时 W。

NVIDIA 官方性能表在 ISL 2048、OSL 128、BS1 下分别列 prompt 与 generation，这是正确方向。[S06](./sources-benchmarks.md#s06--nvidiadgx-spark-上的生成式-ai-性能) 但同表用不同模型、精度和框架，仍不能把行间差异归因于 runtime。测量语言正确，只是实验问题不同。

### 3.2 为什么 aggregate throughput 最容易制造假象

StorageReview 的 vLLM online 表明确把高并发值称为 across requests 的 output throughput。[S20](./sources-benchmarks.md#s20--storagereview-nvidia-dgx-spark-review) 例如 Llama 3.1 8B FP4 从 concurrency 1 的 34.1 tok/s 到 concurrency 128 的 aggregate 924.1 tok/s。后者不是每个用户每秒 924 token；粗略平均为 7.22 tok/s/请求，真实分布还会不均。总吞吐提高的同时，排队、TTFT、TPOT 或 E2E 可能恶化。

GPT-OSS-120B NVFP4 的 c1 31.4 与 c64 aggregate 162.7 也一样：并发使硬件更饱和，但每请求平均只约 2.54 tok/s，且这个除法仍不能替代分位延迟。服务运营者可能关心 aggregate 和 goodput，本地单用户则更关心 c1/c2 的 TTFT、TPOT。把两个购买场景放在一张“token/s”榜里会误导双方。

官方 agent scaling 博客提供更完整例子：Qwen3 Coder Next FP8/vLLM、32K/1K 从并发 1 到 4，E2E 约 35→91 s，TTFT 9→15 s，aggregate prompt throughput 3261→9616，generation throughput 38→53。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark) 系统在 2.6 倍时间内完成四项任务，所以总工作量效率提高；但单个请求并没有四倍快。这两种陈述可以同时成立。

### 3.3 token 计数也可能不一致

客户端必须使用 server 实际 tokenizer 或读取 API usage 中的 exact prompt/completion tokens。以下做法都会造成假速度：

- 用 SSE chunk 数当 token 数；一个 chunk 可含多个 token，也可能只有控制信息。
- 客户端用另一 tokenizer 重新编码输出；不同 revision、BOS/EOS、chat template 会改变计数。
- 按字符数或单词数估 token，尤其在中英文混合时误差很大。
- 把 reasoning token 隐藏、tool call JSON、image token 或 speculative draft token 的口径混在一起。
- 让 EOS 提前结束，却仍用请求的 `max_tokens` 当实际输出分母。
- 将 rejected speculative tokens 计入“生成”，却不报告 acceptance rate 和 draft 开销。

vLLM 的 Spark 博客特意说明其 token 数来自 usage，而不是流式 chunk，并做一次 warm-up 后三次中位数。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方) 这是值得复制的最小规范；若 server usage 本身经过 chat template，应同时保存原始 prompt、模板和 tokenizer revision。

### 3.4 offline 与 online 是两个不同实验

官方双机测试指南明确分开离线 harness 与在线 HTTP 服务。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook) 离线 `llama-bench`、`vllm bench throughput` 或框架内部 runner 可以减少客户端网络和排队噪声，适合 kernel 回归、roofline 与版本比较；在线测试包含 serialization、HTTP、tokenization、scheduler、continuous batching、KV allocator 和请求到达过程，适合服务体验。

离线结果高于在线不代表服务实现“浪费”，两者计算边界不同。公平报告应并排给出：

1. offline deterministic synthetic，固定 ISL/OSL、batch、seed，回答硬件+runtime 内核能力；
2. online closed-loop concurrency，回答固定同时在线人数下的吞吐和延迟；
3. online open-loop arrival，使用 Poisson 或实际 trace，回答在指定到达率下的队列、尾延迟与 goodput。

只跑一个 `curl` 并用墙钟除输出字符，既不是可靠 offline，也不是可靠 online benchmark。官方 playbook 的 llama.cpp online 部分更接近连通性示例，若没有多请求 runner、精确 token 与分位统计，不应与 vLLM online 表比较。

### 3.5 一张表必须带着 workload 语法

本章建议每个结果标题至少编码为：

```text
{model artifact}@{hash/revision}
{weight quant}/{KV dtype}/{runtime@commit-or-digest}/{attention backend}
ISL={processed new input tokens}, context={total cached depth}, OSL={accepted tokens}
mode={offline|closed-loop|open-loop}, concurrency={n}, batch policy={...}
prefix-cache={on/off + hit rate}, speculative={off|draft + acceptance}
warmup={n}, repetitions={n}, statistic={median/mean/p95}
system={OEM, OS, driver, CUDA, firmware}, thermal={ambient, soak}
```

这个标题很长，但它阻止最常见的偷换：相同“Qwen 30B”可能是 dense 或 MoE、BF16 或 Q4/NVFP4、2K 或 32K、c1 或 c128、冷启动或 warm、单机或双机。真正可比的行很少，这正是审计结论，而不是数据不足时应当隐藏的事实。

## 4. 逐项审阅已有 benchmark：哪些数字可以进入证据表

### 4.1 NVIDIA 官方模型表：可作配方基线，不作框架榜单

官方性能博客选择 ISL 2048、OSL 128、batch 1，并把 prompt 与 generation 分列，口径比大量只写一个 token/s 的评测清楚。[S06](./sources-benchmarks.md#s06--nvidiadgx-spark-上的生成式-ai-性能) 其可引用结果包括：Qwen3 14B NVFP4/TRT-LLM 为 5928.95 pp、22.71 tg；GPT-OSS-20B MXFP4/llama.cpp 为 3670.42、82.74；GPT-OSS-120B MXFP4/llama.cpp 为 1725.47、55.37；Llama 3.1 8B NVFP4/TRT-LLM 为 10256.9、38.65；双机 Qwen3 235B NVFP4/TRT-LLM 为 23477.03、11.73。

这些数字能回答三个有限问题。第一，厂商已经让若干 8B 至 235B 标签的制品在 Spark 配方上完成测试；第二，在同一行内，prefill 与 generation 相差可达两个数量级，证明二者不可合并；第三，双机能装并运行较大模型，但 11.73 generation tok/s 也表明“装得下”与“小模型般流畅”不同。

它不能回答“TRT-LLM 是否比 llama.cpp 快”。Qwen3 14B、Llama 8B 与 GPT-OSS MoE 的层数、active weights、词表、attention、量化格式均不同。即使两行都标 FP4，NVFP4 与 MXFP4、GGUF 与 engine、模型质量也不同。它也不能回答“Qwen2.5-VL 为什么有 65831.77 pp tok/s”：多模态预处理和视觉 token 的计数可能不等同纯文本，缺少完整命令时应保留其官方配方属性，不与文本表横排。

可复核者应要求厂商补四项：模型仓库 revision 和 artifact checksum；容器 digest、engine build 命令；原始 prompt/图像与 tokenizer usage；至少三次原始输出、温度和功耗。没有这些字段，保留两位小数并不等于两位小数的可重复精度。

### 4.2 vLLM 官方博客：复现意识较强，但 nightly 仍会漂移

vLLM 项目的 Spark 博客使用 Nemotron 3 Super 120B-A12B NVFP4，强调 `sm_121` 构建、UMA 余量、较小 `max-num-seqs`，并给出精确输入/输出 token 数与三次中位数。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方) 例如 1834/32 token 请求的 TTFT 1.12 秒、prefill 1636 tok/s、decode 23.7 tok/s；7234/124 时 TTFT 3.84 秒、prefill 1884、decode 22.9。decode 在这两个输入深度附近较稳定，说明该模型/路径中 7K context 尚未像 32K/128K 那样主导退化。

博客最重要的不是某个 23 tok/s，而是其边界说明：数字是 recipe-specific，不是 universal ceiling；统一内存要给操作系统、KV 与 workspace 留 headroom；nightly 是适配新架构的现实路径，却不是长期可追溯版本。复做时如果只写 `vllm/vllm-openai:cu130-nightly`，数周后拉到的 bytes 可能已经改变。严谨记录应在运行后保存：

```bash
docker image inspect "$IMAGE" --format '{{index .RepoDigests 0}}'
python - <<'PY'
import torch, vllm
print(torch.__version__, torch.version.cuda, vllm.__version__)
print(torch.cuda.get_device_name(0))
PY
```

上面只是模板，不代表可盲目复制环境变量。artifact 也要保存 Hugging Face resolved commit 与每个大文件 hash。若加载 safetensors 用时十至十五分钟，该时间是特定制品、SSD、cache 和版本的观察，不应写成 Spark 固定启动时间。冷加载需先明确是否允许清 page cache；在生产评估中，清系统 cache 可能改变整个机器状态，必须安排可恢复、独立的测试轮次。

### 4.3 llama.cpp 上游表：最适合做版本回归与上下文曲线

llama.cpp 的优势在于命令和表格公开，而且同一仓库保存了 build 演进。[S12](./sources-benchmarks.md#s12--llamacpp-官方-dgx-spark-benchmark-discussion) 早期 2025 年 10 月 build 与 2026 年 2 月 build 的 GPT-OSS 结果不同，说明任何写着“DGX Spark = 某数”的旧评测都必须绑定 commit。`--mmap 0`、flash attention、ubatch、direct I/O 等也会改变加载和稳态。

对上游表的正确使用方法是同列比较：同一 artifact 在不同 context 的衰减；同一 commit 下单 batch 与 batched aggregate 的关系；改一个 build flag 后的回归。错误用法是把 GPT-OSS-20B 的 83.43 tg 与 Qwen2.5-Coder-7B 的 29.43 tg 解释为“大模型反而快三倍，所以参数无关”。GPT-OSS 是 MoE 且使用 MXFP4，Qwen 是 dense Q8；每 token active weights、量化路径和架构不同，参数标签不是工作量。

batched 表尤其需要二次解读。以 GPT-OSS-120B 为例，在某个固定 prompt 配置中 B1 generation 约 55.21，而 B32 aggregate 约 262.20。系统总输出上升约 4.75 倍，不是每条流上升；若均匀分配，平均每流约 8.19 tok/s。真实服务还会有长度差、连续 batching 与排队，不能仅用 aggregate/32 替代每请求 p50/p99。该表适合说明 batch 提高硬件利用率，却没有在线 SLO 信息。

llama-bench 的 `pp2048` 与 depth test 也要区分：某些 `-d` 测试表示在已有 cache 深度附近再处理/生成，不等于从空 cache 完整处理同样长 prompt。报告必须写“新增输入 token 数”和“总 cached context”两个字段。否则 32K depth 的 pp 数容易被误读为一次性处理完整 32K 的速率。

### 4.4 DandinPower 脚本：可验证 dense roofline，也暴露模型结构误区

社区仓库明确给出 Q4_K_M 文件、脚本、重复次数、线程、GPU offload、flash attention、`--mmap 0`、batch/ubatch，以及 depth 512/2048。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench) 其一组结果为：Qwen3-1.7B 约 11947 pp512、161.4 decode；8B 约 3167、43.7；30B-A3B MoE 约 2541、89.3；dense 32B 约 762、10.7；Ministral 3B/8B/14B 约 6961/3020/1853 pp 与 91.9/41.7/26.4 decode。

这组表不能用于质量排名，但能展示 active parameters 的决定性。Qwen3-30B-A3B 总参数标签接近 32B，decode 却远高于 dense 32B，因为每 token 只激活约 3B 级专家工作量；与此同时 MoE routing 与小矩阵可能让 prefill 不按 active parameter 简单缩放。模型购买者若只看总参数，会同时误判速度与容量：总权重仍须常驻，所以占用接近 30B；每步访问主要是 active subset，所以 decode 接近小模型但不等同小模型。

该仓库的 roofline 推导透明，可供复算，但应把单位写清。若 18 GB 是十进制而测量文件实际是 GiB，约有 7% 差异；若 OS cache 或 GPU cache 留住一部分数据，隐含 DRAM 流量低于简单乘积；若 quant block 解包产生额外读取，实际总流量又更高。193 GB/s 是“按权重文件一遍/每 token”假设的等效值，不是硬件 counter。严谨复测可同时抓取 CUPTI dram bytes、内存控制器利用率、CPU 流量和 GPU clocks，再判断剩余差距在哪里。

### 4.5 结构化社区数据集：第一次能看到长上下文与尾延迟

Djangodevreng 数据集公开配置、stdout 和结构化行，固定 seed 42、三次运行，报告 run-to-run 约 2%。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集) 以 Gemma 4 26B-A4B NVFP4、vLLM `v0.23.0-aarch64-cu129-ubuntu2404`、KV FP8、prefix cache off、async on、GPU memory utilization 0.85 为例，固定并发实验给出：

| 总体条件 | c1 prefill | c1 generation | c10 aggregate generation | 观察 |
|---|---:|---:|---:|---|
| 4K 输入附近 | 6396 | 30.79 | 约 146 | 短上下文下可形成有效 batching |
| 8K 输入附近 | 5477 | 30.03 | — | pp 开始下降，单流 tg 稳定 |
| 16K 输入附近 | 4234 | 29.53 | — | cache/attention 成本上升 |
| 25K 输入附近 | 3295.55 | 28.75 | 约 33.54 | c10 aggregate 接近单流，长上下文挤压并发收益 |

数据集还报告 per-request 速率随 context/concurrency 从约 17.4 降至 7.4 tok/s、TTFT 约从 3.8 秒升到 38.6 秒。这里最值得采购者注意：模型依旧“能跑”，aggregate 某些时候仍不低，但首 token 等待已经改变交互体验。只测 2K prompt 会漏掉这一容量压力。

open-loop Office workload 更接近服务。固定约 4000 input、500 output，200 prompts，Poisson 0.3 request/s、burstiness 0.7、seed 42；一次公开结果持续 698.24 秒，aggregate output 139.05 tok/s、零失败、peak concurrency 16，median TTFT 1051 ms、p99 3016 ms，median TPOT 61.54 ms、p99 85.59 ms，median E2E 29.29 s、p99 62.77 s。平均吞吐看起来健康，p99 完成时间却超过一分钟；两者是同一系统事实。

这个数据集仍不是最终权威。容器 tag 不是 digest，`bench-spark` runner 当时未完全公开，缺能耗、环境温度和独立重复。它应评为 A- 而非 A+。但与只展示一张柱状图的评测相比，它让读者能检查 exact command、配置和原始 stdout，已经显著提高证据质量。

### 4.6 ServeTheHome：开箱体验有价值，不能承担精密排名

STH 评测的是 NVIDIA 提供的 preproduction sample，发布时间为 2025-10-14，处在软件快速变化的早期。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) Ollama 开箱观察包括 GPT-OSS-20B 常超过 49 tok/s、GPT-OSS-120B 约 14.48、Qwen3-32B 约 9–10。它说明普通用户用图形化/常见工具确实能在桌面运行这些模型，并能感知不同规模差距。

但精密表需要 exact artifact、量化、Ollama build、prompt、context、output length、warm-up 与重复，页面没有完整提供。GPT-OSS-120B 的约 14.48 与新 llama.cpp 上游 MXFP4 的约 58.72 差距很大，不能简单解释为“STH 测错”或“后来四倍升级”。可能变量包括不同模型包/量化、Ollama runtime、上下文、sampling、前端统计、初版驱动与测量范围。没有原始日志就无法分解，因此旧数保留为开箱体验，不进入当前 runtime 性能线。

同一评测的功耗与网络反而很有诊断价值：idle wall 约 40–45 W、CPU-only 约 120–130 W、combined stress 略低于 200 W、LLM 常见 60–90 W；早期 `iperf3` 两口 aggregate 约 96 Gb/s。后续官方 RDMA playbook 双链路约 189.85 Gb/s，2026 更新后媒体又看到更低 idle。旧样机结果帮助识别“版本和协议”是变量，但不能代表新机固定值。

### 4.7 StorageReview：并发和 OEM 维度丰富，复现字段仍不足

StorageReview 单机页覆盖多模型、多精度和 concurrency，优点是明确 high-concurrency 数字为 aggregate output。[S20](./sources-benchmarks.md#s20--storagereview-nvidia-dgx-spark-review) 比如 Qwen3-Coder-30B-A3B stock BF16 c1/c64 为 27.8/166.2，FP8 为 46.5/482.6；Mistral Small 3.1 24B BF16 c1/c128 5.3/158.9，FP8 dynamic 8.8/319.7；Llama 3.1 8B BF16、FP8、FP4 c1 分别 13.6、23.2、34.1。

同一模型内的精度变化具有方向性意义：在其 vLLM 配方中，低精度提高吞吐。但不能仅凭速度说 FP4 更优，因为页面未并排给出质量、artifact bytes 和所有 kernel 设置。动态 FP8 与预量化 FP8 也不等价。高并发下的比例更会受到 KV cache、continuous batching 与 scheduler 影响，不能说硬件理论低精度算力按同倍数兑现。

页面正文未充分固定 vLLM image/commit、模型 revision/hash、ISL/OSL、arrival model、warm-up、尾延迟和功耗，读者无法精确重建。因此数字适合作为媒体测试条件下的量级与 scaling curve，不适合小数点级别比较另一来源。理想做法是 StorageReview 公开生成表格的 JSON、server command 和 raw request trace。

## 5. 框架公平性审计：同名 runtime 也可能不是同一条执行路径

### 5.1 公平比较的“冻结层”

若目标是比较 vLLM、TensorRT-LLM、SGLang、llama.cpp，至少要冻结以下层级；任何未冻结项都应进入“不能推断”列：

1. **模型语义**：同一 architecture、revision、tokenizer、chat template、generation config、BOS/EOS 与 rope scaling。只写仓库名不够，revision 必须解析为 commit。
2. **权重制品**：最好同源校准、相同 effective bits 和质量门槛。实际中 TRT engine、safetensors NVFP4 与 GGUF MXFP4 很难字节相同，此时只能比较“最佳可用配方”，不能称纯 runtime 对照。
3. **KV 与 attention**：KV dtype、block size、flash attention backend、sliding window、prefix cache、chunked prefill、quantized KV 必须相同或显式记录。
4. **调度**：max sequences、max batched tokens、continuous batching、request arrival、queue policy、priority、preemption、CPU offload、swap 必须固定。
5. **解码**：greedy/temperature、top-p/top-k、sampling kernel、speculative draft、acceptance、stop sequences、输出长度必须一致。
6. **软件**：runtime commit、容器 digest、PyTorch/CUDA、driver、kernel、NCCL、编译 flags 和目标架构 `sm_121`。
7. **硬件状态**：OEM、固件、功率模式、显示/NIC、环境温度、风扇、后台任务、内存余量和热浸泡。
8. **客户端与统计**：同一 harness、精确 token、warm-up、重复、随机 seed、失败处理、p50/p90/p95/p99。

如果模型格式无法统一，可以设计两条赛道。**可移植控制赛道**使用同一个 GGUF 与 llama.cpp，在 Spark CUDA、Mac Metal、Strix ROCm/Vulkan 上跑相同命令，回答完整后端实现的相对表现。**平台最佳赛道**允许每个平台用 vLLM/TRT-LLM/MLX/llama.cpp 最佳量化与 kernel，回答用户能买到的最佳体验，但必须同时报质量、权重 bytes、配置和工程成本。两个赛道不可合并排名。

### 5.2 TensorRT-LLM：engine 化不应与“默认命令”混为一谈

TensorRT-LLM 通常依赖模型转换、engine 构建、kernel fusion、量化 calibration 与严格 shape/profile。它的优势可能需要较长 build 时间和针对性调优；直接拿一个未优化或不支持某 kernel 的 engine 对 vLLM tuned server，测到的是配方成熟度。官方 playbook 用 `release:1.2.0rc6`、GPT-OSS-20B、ISL/OSL 128，至少提供一条可执行路径。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

公平记录应把 engine build 时间与 serve 稳态分开。若目标是一次性桌面探索，十几分钟至更久的 engine 构建会影响用户成本；若目标是持续服务，构建成本可摊薄。benchmark 不应把 build 纳入每请求延迟，也不应完全隐藏它。需报告 engine size、可接受 shape 范围、重新构建条件、校准集和质量。

论坛双机比较中 TRT-LLM aggregate output 约 62.13，明显低于 vLLM/SGLang 的数百；但缺少严格同调优证明，不能判 TRT-LLM 固有较慢。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果) 可能是 engine/profile、通信、batch、kernel 或脚本路径。审计规则不是替低数字找借口，而是拒绝在关键自变量未控制时把相关性归因于框架设计。

### 5.3 vLLM：吞吐强项依赖 scheduler 与 kernel 覆盖

vLLM 的 paged KV、continuous batching 和 OpenAI-compatible server 适合在线服务；Spark 官方/项目配方也反复强调 `sm_121` 构建、内存余量和小 `max-num-seqs`。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方) 但同一个 vLLM 名称可以包含 stable release、NGC 镜像、nightly、源码 build，attention backend 可能是 FlashInfer、Triton、Torch 或定制 kernel。

在 GB10 这种 UMA 系统上，`gpu-memory-utilization` 不是传统独显显存百分比的简单对应。设太高可能把 CPU/OS 挤入 reclaim 或 swap，表面 aggregate 高、p99 突然恶化；设太低则 KV 容量不足。参数比较必须同时记录 `MemAvailable`、swap、server 启动后稳态占用和 OOM/retry，而不能只写 0.9。

vLLM 的 `bench throughput`、`bench latency`、`bench serve` 各自边界不同。前者可在离线路径以无限供给饱和 GPU，后者经 HTTP 和 scheduler。若把 offline vLLM 与 online SGLang 比，差值混入 transport；反过来也一样。OpenAI-compatible API 只是接口相同，不保证 tokenization、usage、stream flush 与 scheduler 相同。

### 5.4 SGLang：CUDA Graph 一项即可改写表格

论坛案例在 GPT-OSS-120B、100 ShareGPT prompts、concurrency 32 的上下文中，SGLang 初期 aggregate output 约 242.76、mean TTFT 123 ms；启用 CUDA Graph 后约 292.70、TTFT 101.79 ms；进一步调 batch 256、memory 0.85 后约 323.21、TTFT 92.44 ms。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果)

这不是用来宣称 SGLang 第一，而是一个出色的敏感性实验。未启用 graph 的原因可能是镜像 bug、shape 限制或配置，后续修正改变约三成吞吐。若两篇评测分别出现在修正前后却不写 digest，会被误读为硬件差异。`lmsysorg/sglang:latest-cu130` 更不适合作为论文式版本；运行当日应记录 digest、git SHA 与启动日志中的 attention backend。

Spark 的 `sm_121` 与数据中心 Blackwell kernel 兼容性也不能想当然。社区 Marlin 帖报告某些自动 FlashInfer/CUTLASS 路径慢或失败，强制 Marlin 后观察约 16% 提升和约 7 GB 内存减少。[S28](./sources-benchmarks.md#s28--nvidia-forumsm121-上-nvfp4marlin-路径) 由于精确模型/命令和独立重复不足，这个百分比不应外推；但它足以要求基准保存实际 dispatch，而非只记“NVFP4”。

### 5.5 llama.cpp：透明、可移植，但服务语义不同

llama.cpp 很适合同 GGUF、跨 CUDA/Metal/ROCm/Vulkan 的平台控制，也容易固定 commit 和 build flags。[S31](./sources-benchmarks.md#s31--llamacpp-upstream-repository) `llama-bench` 能快速把 pp/tg、context 与 batch 拆开；上游 Spark 表提供了少见的深上下文数据。

它与 vLLM/SGLang 在线服务并非天然等价。`llama-bench` 多数是内部离线 microbenchmark，不包含 HTTP、tokenization、continuous batching 和多租户 queue；`llama-server` 的 scheduler 与 KV 管理也不同。若要比在线服务，应让所有后端通过同一个 llama-benchy 或请求发生器，固定 OpenAI API、prompt token、arrival 和输出，再另附 offline kernel 表。仅用 `curl` 目测流式输出不能进入定量表。

GGUF 量化名称也不能与 safetensors 量化一一映射。Q4_K_M、IQ、MXFP4、Q8_0 各有 block 和算子；同一个“4-bit”标签没有相同质量或存储。跨 runtime 最公正的做法可能不是强迫相同位宽，而是先设质量门槛，再寻找各 runtime 满足门槛的最快制品；同时保留相同 GGUF 的平台控制。

### 5.6 MLX 与 Metal：不要把两个名词写成同一 backend

MLX 是 Apple Silicon 的独立 array framework，MLX-LM 是其模型工具；llama.cpp 在 Apple 上主要使用 Metal backend。二者不是同一实现。[S30](./sources-benchmarks.md#s30--apple-mlx-与-mlx-lm-官方仓库) 某些媒体把“native Metal/MLX”连写，容易造成 llama.cpp 内含 MLX 的错觉。审计表应明确 `runtime=mlx-lm` 或 `runtime=llama.cpp, backend=Metal`。

Spark 无法运行 MLX，因此 MLX 与 vLLM/TRT-LLM 的比较只能是平台栈比较。若 Mac 用 MLX 专门量化、Spark 用通用 llama.cpp GGUF，差异包含 artifact 与 runtime；若双方统一 llama.cpp/GGUF，则更接近可移植控制，但可能没有发挥各自最佳 kernel。报告应把“公平控制”和“最佳体验”分栏，避免争论一个不存在的唯一公平定义。

### 5.7 其他路径：Ollama、Transformers 与桌面前端

Ollama、LM Studio 类前端的价值是安装和模型管理，不代表独立计算 kernel。它们可能打包不同 llama.cpp build、设置默认 context、启用/禁用 flash attention、调整 sampling，并用自己的 UI 统计 token。前端版本与实际 backend commit 都要记录。STH 早期 Ollama 数字之所以只作体验证据，正是因为这些层没有完全展开。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页)

Transformers eager、`torch.compile`、Accelerate/DeepSpeed 路径适合验证兼容性和训练，但若与专门 inference engine 比吞吐，应说明目的。一个通用 eager baseline 慢，不能证明硬件坏；专用 engine 快，也不能证明训练或动态模型同样快。若模型含自定义 remote code，commit、安全审计和 graph break 也会改变结果。

## 6. OEM 热、噪、功耗与“可用内存”实测审计

### 6.1 同一个 GB10 不等于同一台机器

Founders Edition、ASUS Ascent GX10、Dell Pro Max GB10、Acer 与 Gigabyte 方案共享 GB10 和 128 GB UMA，但机壳、风扇曲线、散热器、开孔、SSD、NIC 布局、适配器、BIOS/EC 与出厂软件不同。ASUS 评测展示的额外通风设计只能说明工程取舍，不足以单凭照片推断更高持续频率。[S19](./sources-benchmarks.md#s19--servethehome-asus-ascent-gx10-review)

OEM 公平测试必须同日或交叉顺序，安装相同 OS/driver/runtime/model，固定 ambient，先 idle 稳定，再运行足够长的 Equal/Prefill-heavy/Decode-heavy heat soak。若五台依次测试而室温上升，排序会受顺序影响；若每台 SSD 不同，冷加载与 page cache 会混入；若 firmware 版本不同，结果是可购买整机栈差异，而非机壳散热的纯因果。

### 6.2 StorageReview 热数据的正确读法

StorageReview Dell 页采用约一小时多个 workload phase，并监控 CPU、GPU、NVMe、NIC 与功率，是现有公开 OEM 证据中结构较完整的一组。[S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review) Dell CPU 在 prefill 峰值约 87.7°C，持续 decode 约 80–83°C；GPU 峰值约 80°C，decode 约 68–71°C；NVMe 峰值约 63–64°C、decode 约 59–61°C；NIC 可在低 70°C 后回落至高 60°C。页面报告性能稳定、无明显 throttling。

这些温度不能脱离 phase。Prefill 更偏计算，CPU/tokenization 与 GPU matrix 活跃；decode 更偏内存流与持续时间；NIC 在分布式/后台状态下另有热源。一个 GPU 峰值高于另一机不自动等于慢，需同时画 clocks、throttle reason 与吞吐时序。峰值只出现一秒和持续二十分钟也不同。

文中 Dell GPU power 峰值约 70 W、FE ceiling 约 74 W，decode 常约 40–45 W。它是 telemetry 标作 GPU 的读数，不是 AC wall，也不是整颗 GB10 的 140 W TDP。CPU、内存、NIC、SSD、VRM 损耗和适配器效率不在同一个数中。把 70 W 与 STH 的 60–90 W wall 并排，会出现墙功耗似乎小于等于 GPU 的悖论，原因是测试、时段、传感器和软件都不同；不是选择一个数字“纠正”另一个。

OEM 吞吐集中在窄范围，支持“相同 GB10 在未 throttling 的稳态 AI workload 下性能接近”；Acer 较凉、Gigabyte/Dell 某些部件较凉等观察只适用于其样机与曲线。若差距接近桌面系统 1–3% run variation，不应给冠军。对采购更实用的是记录最热部件、噪声、保修、SSD 持续温度与是否降频，而不是把 1% token/s 作决定性差距。

### 6.3 官方声学声明与媒体读数不能互相替代

**[官方事实]** NVIDIA 产品页列有 Founders Edition 的声明声学值：运行声功率约 35 dB、操作员位置声压约 29 dB；idle 约 19/13 dB，并给 verification adder 3 dB。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) 这些是规定方法下的产品声明，必须保留声功率与声压的区别。

**[第三方实测]** STH 描述在约 1–1.5 m 处不到 40 dBA、主观安静，但页面没有足够完整的声级计型号、noise floor、房间反射和 workload。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) Tom's 跨平台测试至少写明 noise floor 32.6 dBA、18 inch 测距，但正文图表原数与完整风扇状态不足。[S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai)

29 dB 官方声压、STH 的 `<40 dBA` 与 18 inch 媒体表不能排序，因为距离、房间、背景、A-weighting、workload、机器版本不同。声压随距离和反射改变；接近 noise floor 时简单相减也不正确。严谨 OEM 噪声测试应在同一房间、同一 0.5 m 或 1 m 几何位置，记录 LAeq、LAFmax、频谱或至少高频 tonal 特征，覆盖 idle、短 prefill、三十分钟 decode 与 CPU+GPU stress。用户对尖锐音调的感受可能比总 dBA 更差，单一平均值会漏掉。

### 6.4 空闲功耗会随软件升级改变

STH 早期 preproduction/初版软件 idle wall 为约 40–45 W。Tom's 后续版本前后测量在 Founders Edition 上从带显示约 37 W 降至 25 W，headless 约 22 W，并把变化与 ConnectX hot-plug detection 等更新联系；Dell 样机仍约 35–37 W。[S25](./sources-benchmarks.md#s25--toms-hardware更新后空闲功耗) 这组时间序列说明：长期运行成本不能用发布日数值固定估计；NIC link、显示、firmware、OEM 与测量时点都必须列出。

更新后的低数也不能外推。媒体没有完整列出 before/after BIOS、EC、driver、OS package 与仪表校准；因果可能包含多项更新。复测应关掉与保留显示各一轮，分别记录 NIC link up/down、10GbE/ConnectX 状态、桌面登录与 headless、等待到温度/后台任务稳定至少十至十五分钟。网络唤醒或管理功能的设置也要保存，不能为降低数值而关闭生产必需功能后不说明。

### 6.5 “可用 RAM”要以失败边界和尾延迟定义

机器启动后看到约 120 GB 可用或某个 dashboard 数字，只是瞬时状态。真正的可用模型预算应通过逐步增加 context/concurrency，观察：server 是否启动；首次请求是否触发 reclaim；`MemAvailable`、SwapFree、major faults、OOM log；TTFT/TPOT p99 是否出现阶跃；持续一小时是否稳定。若 122 GB 配置能启动但频繁 swap、p99 从秒变分钟，它不应称为“可用”。

建议报告三个容量：**静态可见容量**，即 OS 启动后统计；**稳定服务容量**，即目标 SLO 下完成固定压测的最大权重+KV；**绝对加载边界**，即勉强成功、可能不适合生产的最大配置。官方的 200B 是可行性定位，更接近后两者之间某个配方，读者不应默认是稳定服务容量。

RAPIDS 文档在另一类 Spark 应用中建议较低 GPU allocation fraction 以免 CPU 饿死，虽然 0.4 不能套到 LLM，但它证明 UMA 上 CPU 余量是系统问题，而非浪费。[S11](./sources-benchmarks.md#s11--rapids-on-dgx-spark-faq) LLM server 应通过自己的 SLO 和失败边界寻找余量，不照搬独显时代的 0.95，也不照搬 RAPIDS 的 0.4。

## 7. 多机扩展审计：链路带宽、并行策略与应用加速比是三层指标

### 7.1 200 Gb/s 先换算单位，再讨论拓扑

**[官方事实]** 每台 Spark 的 ConnectX-7 标称为 200 Gb/s。网络常用 bit/s，内存常用 byte/s；忽略协议前，200 Gb/s 只相当于 25 GB/s。与本地 273 GB/s 相比约为十分之一，和高端 HBM 的差距更大。模型并行如果每层频繁跨机交换大量 tensor，通信很容易成为瓶颈。

**[官方配方实测]** 官方 playbook 用两条 RDMA link、`ib_write_bw`、64 KiB message、MTU 1024、单 QP，分别得到约 92.57 与 97.28 Gb/s，合计 189.85 Gb/s，即约 23.73 GB/s，接近 200 Gb/s gross 的量级。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook) 这能证明指定固件、线缆、端口和 verbs 路径下双链路可同时工作；不能证明模型能获得 23.73 GB/s 有效 collective 带宽。

RDMA microbenchmark 与模型之间至少隔着这些层：PCIe Gen5 x4 拓扑与 DMA；NCCL 协议、ring/tree 和 channel；all-reduce 的算法带宽与 bus bandwidth 定义；tensor 大小分布；同步与计算重叠；runtime 的 PP/TP/EP 调度；序列长度与 batch；Python/HTTP。网络测试应分层报告：

```text
链路层：每口 link speed、error counter、FEC、MTU
verbs 层：ib_write_bw / ib_read_bw / latency，不同 message size 和 QP
collective 层：NCCL all-reduce/all-gather/send-recv，algbw 与 busbw
runtime 层：每种并行策略的通信时间、计算重叠、stall
应用层：TTFT、TPOT、aggregate、per-request、E2E、goodput
```

STH 早期 `iperf3` 看到双口 aggregate 约 96 Gb/s，与后来的 189.85 Gb/s 表面矛盾。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) 但一个是早期 preproduction 软件、TCP/IP 用户态工具与其线程/拓扑，另一个是 RDMA verbs 双 link。它们能共同说明协议与版本重要，不能互相否定，也不能凭后者声称 TCP/NCCL 都翻倍。复测要同时保存 `ibstat`、`ethtool -S`、路由、NUMA/PCIe 拓扑、NCCL debug log 与端口映射。

### 7.2 TP、PP、EP 解决不同问题

Tensor Parallelism 把每层 tensor 切到多个设备，通常每层发生 all-reduce/all-gather。它能并行单个 token 的层计算，但通信频率高，尤其 batch 小、tensor 小时 latency 难以隐藏。Pipeline Parallelism 把层分段，token/微批在 stage 间传 activation，通信次数少，但单请求会有 pipeline bubble；batch 或多个请求可填满流水。Expert Parallelism 把 MoE experts 分散，容量和 active compute 可分布，但 token routing、all-to-all 和负载不均会成为新瓶颈。

不能只写“2-way”。同样两台机器，TP=2 与 PP=2 对内存布局、每 token 通信和可用 batch 的影响不同。还要写模型各层是否均匀、embedding/lm_head 放置、KV 是否复制、pipeline microbatch、sequence parallel、expert placement、NCCL 算法。若一台 stage 层更慢，整个 PP 被最慢 stage 限制。

### 7.3 StorageReview 双机 crossover：不存在永远更好的策略

StorageReview 在 Dell、Gigabyte、HP 两台一组、直连 200 Gb fabric 上比较 TP=2 与 PP=2。[S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review) GPT-OSS-120B 的 Equal workload：BS1 时 TP 39.55、PP 28.79，TP 领先；BS128 时 TP 252.01、PP 554.69，PP 约为 TP 的 2.20 倍。Prefill-heavy 的 BS128 是 TP 164.99、PP 310.63；BS1 仍是 TP 37.97、PP 29.60。Decode-heavy BS1 为 TP 39.42、PP 30.28。

这个 crossover 与机制一致：单请求不能填 pipeline，PP bubble 使 TP 的层内并行更有利；高 batch 能填满 stage，PP 用较少的 activation handoff 避免 TP 每层 collective，aggregate 上升。它不证明 PP 在所有高并发都两倍，也不证明 TP 单请求总是领先；模型层数、activation bytes、网络和 runtime 会改变 crossover。

Llama 3.1 8B BF16 的曲线又不同：TP 在多个低至中 batch 领先，Equal 到 BS64/128 才可能让 PP 反超；Decode-heavy 中 TP 甚至到 BS128 仍领先，约 366.7 对 330.5。小 dense 模型的计算/通信比例、stage bubble 与 active batch 和大 MoE 不同。用 GPT-OSS 结果替 Llama 选策略会误判。

OEM pair 的峰值处于窄范围，页面认为并行策略差异大于 OEM。严谨表达应加“在该测试版本与样机中”；未公开完整 image、model revision、ISL/OSL 和原始请求集，所以小数点后两位不代表跨实验精度。媒体表适合建立 crossover 假说，再由采购者用自己的模型/并发重测。

### 7.4 官方 1/2/4 机数据：TPOT 近线性，不等于所有指标线性

NVIDIA agent scaling 博客用 Llama 3.3 70B NVFP4/TRT-LLM、32K input/1K output、BS1 比较 1/2/4 台：TTFT 约 33415/21384/15552 ms，TPOT 269/133/72 ms。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark) 把 TPOT 取倒数，单流 decode 约为 3.72、7.52、13.89 tok/s；2 机约 2.02 倍，4 机约 3.73 倍。就这项 decode 指标，扩展相当好。

TTFT 从 33.4 秒到 21.4/15.6 秒，只是约 1.56/2.15 倍，明显不按节点数；端到端还包含 32K prefill、调度和通信。硬件数量从 1 到 4，购置、idle、电源、线缆和故障域也接近相应增长。若业务只需 7 tok/s，2 机可能够；为追求 13.9 tok/s 上 4 机，应计算增量成本与任务 Wh，而非称“接近四倍”就结束。

博客也说明独立 agent/job 更容易近线性扩展。这是另一种 scaling：把四个互不依赖任务各放一台，几乎无需同步，系统 throughput 可接近四倍；单个超大模型跨四台需要通信。采购报告应分开 **scale-out independent throughput** 与 **scale-up one model latency**，否则会把容易的扩展用于承诺困难的扩展。

### 7.5 四台社区集群：更多节点可能更慢或根本失败

社区公开的 4× ASUS GX10 环境使用 100 GbE mesh、MTU 9000、SGLang 0.5.9dev2/0.5.10rc0、vLLM 0.17、NCCL socket，并附 Ansible/日志。[S29](./sources-benchmarks.md#s29--nvidia-forum--dgxarley4-台-asus-gx10-集群矩阵) MiniMax-M2.5-NVFP4 的 3-node PP3 约 c1 16.0、c8 77.4 aggregate；4-node TP4/EP4 约 c1 15.6、c8 70.7。四台并未超过三台，还出现 illegal instruction、expert parallel crash 等错误。

这里不能说“四机 Spark 不扩展”，因为社区走 100 GbE/socket，而非官方双机 200 Gb RDMA；模型、框架开发版和并行实现也不同。它能支持更谨慎的结论：节点数不是性能自变量的充分描述，网络路径、kernel 覆盖、EP routing 和版本稳定性可能使额外节点收益为负。部署前必须把失败组合纳入矩阵，而不是只保存成功最快一格。

多机可复现表至少应包含：每节点 OEM/serial/固件；NIC firmware、link、MTU、IP/RDMA mode；线缆/交换机；PCIe topology；NCCL version 与 `NCCL_DEBUG=INFO` 日志；runtime digest；并行维度；每 rank 内存；model shard hash；启动/健康检查；collective microbench；请求集；失败/重试；节点/墙总功耗。某 rank OOM 后请求被重启，也要计入失败率和端到端时间。

### 7.6 多机的容量收益与性能收益要分开

双机最大的确定性收益有时是容量：模型或 KV 无法单机放下，通过 PP/TP 分片后可以运行。即使 generation 只有 11.73 tok/s，能完成单机不可能的 Qwen3 235B 配方仍有价值。[S06](./sources-benchmarks.md#s06--nvidiadgx-spark-上的生成式-ai-性能) 但“从不能运行到能运行”的无限相对提升不能和“可运行模型速度翻倍”放同一百分比表。

建议多机报告三条基线：最大小模型单机与同模型双机，量化/上下文相同，用来算 speedup；目标大模型若单机 OOM，标作 capacity unlock，不计算 speedup；多台各跑独立副本，测 scale-out aggregate。这样可以同时回答单请求、容量与多租户，而不制造虚假的统一扩展率。

## 8. 能效审计：用完成工作量的焦耳，而不是挑一个好看的瓦数

### 8.1 四种常被混用的功率

DGX Spark 相关报道至少出现四种量：240 W 电源额定值；140 W GB10 TDP；驱动/传感器的 GPU 或 SoC telemetry；插座侧 AC wall power。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) PSU 表示可供能力和设计余量，不表示机器固定消耗；TDP 是热/设计口径，不是插座仪表；telemetry 可能只覆盖 GPU domain；wall 包含整机与适配器损耗。

因此表中“性能/瓦”必须写分母来源：`tok/s per GPU-telemetry-W` 与 `tok/s per wall-W` 不可混排。若一个来源用 74 W GPU ceiling，另一个用 90 W wall，前者看起来能效更高只是计量边界更窄。跨设备比较最好统一插座侧高采样率仪表，同时保留 telemetry 便于解释；校准、采样周期、功率因数也要记录。

### 8.2 瞬时 tok/s/W 不等于完成任务更省电

正确任务能耗为功率对时间积分：

```text
Energy_task[J] = ∫ P_wall(t) dt
Wh = Energy_task / 3600
J/output_token = Energy_task / successful_accepted_output_tokens
J/total_token = Energy_task / (new_prompt_tokens + accepted_output_tokens)
```

只报平均 W 会漏掉完成时间。设备 A 100 W、100 秒完成是 10 kJ；设备 B 60 W、250 秒完成是 15 kJ，B 功率低却耗能多。Tom's 跨平台文章在 GPT-OSS-120B、约 context 32768 处新增 pp2048、output 1024 的固定任务中记录 Wh，并观察 Spark 虽部分 decode 较慢，凭更快 prefill/总时间可能用更少总能量。[S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai) 正文图表未逐项给原 Wh，因此本章只引用方法和方向，不虚构数值。

选择 J/output-token 还是 J/total-token 取决于业务。聊天系统通常把输入和输出分开，因为 prompt 可能由用户提供且 prefill 工作巨大；文档批处理可用完成整个 fixed trace 的 Wh；agent workload 还应按成功任务计能耗，因为更快但错误/失败的输出没有价值。所有指标都要固定模型质量和实际 token。

### 8.3 idle 是否扣除必须给两种答案

实验室常计算 dynamic energy：`∫(P(t)-P_idle)dt`，用于隔离 workload 增量；运营者支付的是 total energy，包含 idle。Spark 更新后 FE headless 一次测量约 22 W，而早期/其他 OEM 可在 35–45 W 区间。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S25](./sources-benchmarks.md#s25--toms-hardware更新后空闲功耗) 对低利用率桌面，idle 占日耗电很大；对满载服务，dynamic 更关键。

报告应同时给 total 与 idle-subtracted，说明 idle 取测试前还是测试后、是否同 NIC/显示状态。热机后的风扇 idle 可能高于冷机；只用开机十分钟最低值扣除，会夸大 dynamic energy。可以在 workload 前后各稳定十分钟，取相邻基线并画完整时间序列。

### 8.4 多机能效不能只看每节点

单机到双机即使 TPOT 接近二倍，如果两台各有 idle、CPU、NIC 与适配器，任务总功率也近倍增。若完成时间恰好减半，任务 Wh 才近似不变；若加速只有 1.5 倍，Wh 通常上升。四台独立处理四项任务可提高吞吐且能效接近单机，但一个任务跨四台的通信会新增能量。

多机记录应在每台插座或带计量 PDU 同步采样，求和后积分；网络交换机若为部署专用，也应按分摊方法纳入。只读 rank 0 telemetry 会漏掉其他节点。失败重试、model load 与 warm-up 是否算入，要按使用场景给 steady-state 与 cold-job 两套能耗。

### 8.5 量化能效必须附质量

FP4 可能因减少权重流量和提高计算吞吐而降低 J/token，但量化转换、精度损失、某层回退和不成熟 kernel 会改变收益。若 FP4 需要多次重试或生成更长答案才能达到同任务成功率，纯 token 能效并不代表任务能效。

建议对每个制品同时跑一个固定质量集：语言模型 perplexity、代码 pass@k、目标领域准确率、长上下文 retrieval 或业务人工盲评。定义质量门槛后，再比较达到门槛的最小 J/successful task。对于 speculative decoding，记录 draft model 的内存/功率、acceptance rate、rejected tokens；只计算最终 accepted token 会正确体现用户结果，但必须把 draft 的能耗包含在积分中。

## 9. 跨平台比较：同模型控制与最佳平台体验必须并列

### 9.1 Spark、Strix Halo 与 Apple 的约束不同

Spark 有 128 GB UMA、273 GB/s 和 NVIDIA CUDA/推理生态；某些 Strix Halo 配置有类似大容量 UMA、约 256 GB/s 级别并使用 ROCm/Vulkan；M4 Max 高配有 128 GB unified memory、媒体引用约 546 GB/s，并使用 Metal/MLX。带宽只是上限，计算、cache、kernel、量化、CPU tokenization、OS 与功率策略共同决定 pp/tg。

Apple 更高标称带宽有利于 batch 1 dense decode，但 Spark Tensor Core/低精度与 CUDA kernel 可在 prefill 领先。MoE active bytes、长上下文 attention 和模型格式会改变优势方向。任何“内存带宽高一倍，所以 token/s 必然高一倍”的结论都需要拒绝；有效带宽和每 token 流量才进入 roofline。

### 9.2 同一 GPT-OSS-120B GGUF 的社区控制实验

Framework 社区用同一 59.02 GiB GPT-OSS-120B MXFP4 GGUF、公开 llama.cpp 命令比较 Strix 与 Spark。[S17](./sources-benchmarks.md#s17--framework-社区同一-gpt-oss-120b-gguf-比较-spark-与-strix-halo) Strix ROCm build `03792ad9`/6816 约 pp 999.59、tg 47.49，32K depth 约 348.59/35.39；Spark 初始 CUDA 约 pp 1816、tg 44.74，加入 `--mmap 0` 后约 1939.32/56.33，32K 约 1242.35/39.10。后续 Spark 上游 build 又到约 2444/58.72。

这个序列比单张排名更有价值：相同 artifact 减少模型差异，但一个 mmap 参数和后续 build 就改变 decode 胜负及 prefill 幅度。它测的是 Spark+CUDA build 与 Strix+ROCm build 的整个平台，不是把 GB10 和 AMD silicon 从软件中剥离。Strix 的 Vulkan 某些配置 tg 可更高而 pp 更低，也证明后端选择会改变结论。

冷加载从 Spark 初期约 100 秒，经 `--mmap 0` 到约 56 秒 cold/23 秒 cached；Strix 一次约 22 秒。SSD、direct I/O、page cache 与统一内存映射共同作用。生产中频繁换模型要测 cold/cached load；常驻服务则不应让一次加载主导稳态 token/s。报告二者即可，不能挑对某平台有利的一项。

### 9.3 The Register 的跨平台方向性证据

The Register 使用 llama.cpp 单 batch 时观察 Strix 的某些 Vulkan decode 略领先，而 Spark 在 256-token prompt 的 TTFT/prefill 可有约 2–3 倍方向性优势；换到 vLLM native BF16 Qwen3-30B-A3B、输入输出 1024、batch 1–64，Spark 又占优。[S23](./sources-benchmarks.md#s23--the-registerstrix-halo-vs-dgx-spark-深度测试)

文章图表原数和全部命令未在文本完整公开，所以本章不抄排名。它支持的结论是：选择 llama.cpp/Vulkan 或 vLLM/BF16 会让测试问题改变；Spark 的 CUDA inference stack 是产品价值的一部分。它不能支持“Spark 芯片在所有场景 2–3 倍快”，也不能由一个 Vulkan decode 宣布 Strix 更适合所有 LLM。

### 9.4 Apple 媒体测试为何会出现 decode 与 prefill 分裂

Tom's 用 llama.cpp/llama-benchy 跑 Qwen3.6-35B-A3B、Gemma 4 12B、GPT-OSS-120B 的“4-bit”制品，方向上 M4 Max 在一些 decode 领先 GB10：Qwen MoE 约 25%、dense Gemma 可到约 1.8 倍、GPT-OSS 平均约 1.5 倍；Spark 在 prefill、尤其较长 context 领先。[S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai) 由于精确文件、build、命令和 chart CSV 不全，本章不将百分比升级为普遍事实。

机制上不矛盾。dense batch-1 decode 接近 streaming weights，M4 Max 更高内存带宽有机会领先；prefill 复用权重、提高矩阵算术强度，Spark 低精度 Tensor Core/后端可能占优；MoE 只读 active experts，kernel 和 routing 比总带宽更重要。长 context 的 attention/KV 又改变流量。因此同一平台在 pp 与 tg 分居不同方向是预期，不是测量失败。

### 9.5 怎样写一份不误导的跨平台报告

建议结果分四面板，而非一张总分：

1. **同制品、同 llama.cpp commit 尽可能控制**：记录各 backend build flags，比较 pp/tg/context decay；回答可移植路径。
2. **各平台最佳 runtime**：Spark 可用 TRT-LLM/vLLM/SGLang，Mac 可用 MLX-LM，Strix 用成熟 ROCm/Vulkan；固定质量、输入集与 SLO，回答用户最佳体验。
3. **容量边界**：同一目标模型、上下文与并发能否稳定完成，不把 OOM 记为 0 tok/s 后求平均，而单列不可行。
4. **任务级成本**：整机采购、wall Wh、完成时间、部署复杂度与稳定性；速度和能耗不能只取一个。

每个面板设置“不能推断”列。例如同 llama.cpp 结果不能推 MLX；最佳 runtime 不能推 silicon；容量成功不能推速度；媒体一次能耗不能推全年电费。跨平台结论应写成条件句：“在 artifact X、commit Y、context Z 下，平台 A 的 decode 中位数高于 B”，而不是“平台 A 做 AI 更快”。

## 10. 可复现实验模板：从机器清单到原始事件流

这一节给出可直接转成仓库目录的审计模板。命令是采集思路，不保证每个发行版路径相同；执行前应检查工具是否安装、输出是否含敏感信息。原则是先保存环境、再测微基准、再测应用，任何汇总表都能追溯到不可变原始文件。

### 10.1 目录与不可变清单

每个实验生成唯一 `run_id`，建议包含 UTC 时间、机器别名、模型短名、runtime 和 git commit。不要覆盖旧结果；纠正分析时新增派生文件并记录脚本版本。示例结构：

```text
runs/<run_id>/
  README.md                 # 目的、假说、操作者、偏差声明
  manifest.yaml             # 全量环境与实验自变量
  system/
    os.txt driver.txt firmware.txt cpu.txt memory.txt topology.txt
    containers.txt packages.txt clocks-before.csv clocks-after.csv
  model/
    resolved-revision.txt files.sha256 tokenizer/ generation-config.json
  server/
    command.txt env-redacted.txt startup.log health.json metrics.prom
  client/
    workload.jsonl command.txt raw-events.jsonl stdout.log
  power/
    wall.csv telemetry.csv ambient.csv meter-calibration.md
  network/
    links.txt counters-before.txt counters-after.txt nccl.log microbench.csv
  analysis/
    summary.json curves.csv failures.json figures/
```

`manifest.yaml` 最少字段如下。不能获得的字段写 `unknown` 加原因，不要删除键；删除会让后人误以为不相关。

```yaml
schema_version: 1
run_id: 20260804T080000Z-fe-gptoss120-llamacpp-11fb327bf
question: "单请求在 4K/16K/32K context 的 pp、tg、功耗与退化"
evidence_class: reproducible_measurement
system:
  vendor_model: NVIDIA_DGX_Spark_Founders_Edition
  serial_hash: "sha256:..."       # 对序列号哈希，避免暴露资产信息
  gb10_tdp_mode: unknown
  psu_rating_w: 240
  os_release: "..."
  kernel: "..."
  driver: "..."
  cuda: "..."
  bios_uefi: "..."
  ec: "..."
  display_reserve_gb: 2
  display_connected: false
  nics: [{name: "...", firmware: "...", link: "..."}]
  storage: {model: "...", firmware: "...", filesystem: "...", free_gb: 500}
model:
  repository: "..."
  resolved_commit: "40-hex"
  files_sha256: "model/files.sha256"
  architecture: moe
  total_parameters: 120000000000
  active_parameters_per_token: unknown
  weight_format: MXFP4_GGUF
  weight_bytes: 6337...
  tokenizer_commit: "..."
runtime:
  name: llama.cpp
  git_commit: 11fb327bf
  build_flags: [GGML_CUDA=ON, GGML_CUDA_CUB_3DOT2=ON]
  container_digest: null
  attention_backend: cuda_flash_attention
  mmap: false
  kv_dtype: fp16
workload:
  mode: offline
  input_source_sha256: "..."
  new_input_tokens: [2048]
  cached_context_tokens: [0, 4096, 16384, 32768]
  requested_output_tokens: 256
  concurrency: [1]
  sampling: {temperature: 0, seed: 42}
  prefix_cache: false
  speculative_decoding: false
statistics:
  warmup_runs: 2
  measured_runs: 7
  primary: median
  intervals: bootstrap_95pct
power:
  boundary: ac_wall
  meter: "..."
  sample_hz: 10
  idle_subtraction: report_both
thermal:
  ambient_c: 24.0
  soak_minutes: 30
```

manifest 不是文书负担，而是防止日后把版本差异解释成硬件差异。比如 NVIDIA release notes 截至 2026-07 已是 driver 580.159.03、CUDA 13.0.2、kernel 6.17，而 llama.cpp 上游表记录 driver 580.95.05、CUDA 13.0、kernel 6.11。[S04](./sources-benchmarks.md#s04--dgx-spark-release-notes) [S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表) 仅写“DGX OS”无法判断结果跨越了哪些更新。

### 10.2 系统采集：避免 `nvidia-smi` 统一内存陷阱

采集应覆盖 CPU/GPU/内存/固件/拓扑，而不是只贴一张 `nvidia-smi`。后者在 iGPU 的 memory usage 不受支持。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues) 可以保存以下只读输出；实际发布前审查 hostname、IP、serial 和用户名：

```bash
uname -a
cat /etc/os-release
lscpu
free -b
cat /proc/meminfo
lsblk -o NAME,MODEL,FIRMWARE,SIZE,TYPE,FSTYPE,MOUNTPOINTS
lspci -nnk
nvidia-smi -q
nvidia-smi topo -m
docker version
docker image ls --digests
```

若 `nvidia-smi` 某字段为 N/A，保留 N/A，不用第三方脚本猜值填上。UMA 采样至少包括 `MemAvailable`、`SwapFree`、major page faults、process RSS/PSS、runtime allocator 指标与 OOM 日志。`cudaMemGetInfo` 可附上但不能作为唯一可用内存。服务器启动前、加载权重后、填满 KV 后和测试结束均采样，才能分辨静态权重、增长 cache 与泄漏。

固件需采 UEFI、EC、NIC firmware、SSD firmware 和显示预留。伙伴 OEM 更新节奏可能与 FE 不同，所以“同 driver”仍可能不是同平台状态。若改变 power mode、fan curve、display reserve、swap 或 kernel 参数，保存变更前后值与恢复步骤；为了追求最高分关闭安全/管理功能，不应伪装默认用户体验。

### 10.3 模型与 tokenizer 锁定

模型仓库 tag 可移动，必须把 revision 解析为 commit，保存下载文件 SHA-256。大型分片不必复制进结果仓库，但 hashes 要公开。记录总文件 bytes、实际映射/常驻 bytes、量化配置、未量化模块、MoE total/active experts、context config、rope scaling 和 license。

tokenizer 单独锁定，因为同模型权重可以配新版 tokenizer/chat template。保存 `tokenizer.json`、special token map、chat template、generation config 的 hash；把最终发送给 server 的渲染文本和 API 请求 JSON 存档。若许可证或隐私不允许公开 prompt，至少公开可生成等价 token 长度/分布的脚本和 prompt hash，不应只写“ShareGPT”。ShareGPT 版本、过滤、截断和随机种子都会改变结果。

量化对比先做质量门。使用同一个校准/评测集，报告原模型和量化模型的 perplexity 或任务指标；若不同框架无法读取同一 artifact，就设相同质量容差而非相同“4-bit”名称。记录转换 commit、命令、calibration sample hashes、group size、scale dtype、KV dtype。NVFP4 与 MXFP4 的 block/scale 不同，文件大小和误差不能由标签推断。[S09](./sources-benchmarks.md#s09--nvidianvfp4-格式说明)

### 10.4 runtime 冻结与启动日志

Docker tag 必须解析 digest；源码 build 记录 commit、submodules、compiler、CMake flags 与 binary hash。`latest` 和 `nightly` 可以用于探索，但报告中必须保存当日 digest。官方 playbook 的 SGLang `latest-cu130`、vLLM tag 与 TRT-LLM release 是可运行起点，不是可追溯终点。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

保存完整 server command 和经过脱敏的环境变量。至少记录：tensor/pipeline/expert parallel；max model len、max sequences、max batched tokens；GPU/UMA utilization；KV dtype/block；attention backend；CUDA Graph 捕获 shapes；prefix cache；chunked prefill；async output；speculative decoding；CPU offload/swap；scheduler policy；tokenizer mode；trust remote code。只写 runtime version 会遗漏最能改写结果的参数。

启动日志应能确认实际 kernel/attention dispatch。配置想用 FlashInfer，不代表运行中没有 fallback；想用 CUDA Graph，不代表每个 shape 成功捕获。社区 SGLang 与 Marlin 案例说明 dispatch 与 graph 可改变百分之十至数十的吞吐和内存。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果) [S28](./sources-benchmarks.md#s28--nvidia-forumsm121-上-nvfp4marlin-路径) 保存 warning、fallback、graph capture 和 OOM 信息，不能只保留最终成功行。

### 10.5 三层 workload 套件

第一层为可快速回归的内核套件：固定 synthetic token，不依赖网络，分别测试 pp 和 tg。推荐模型覆盖小 dense、中 dense、MoE 大容量，而不是只挑一个最适合架构的模型。上下文至少 0/4K/16K/32K，输出 32 用于日常回归、256/1024 用于稳态。batch 1/4/16/32，但无法容纳的组合标 OOM，不静默降低。

第二层为 closed-loop 在线套件：并发 1/2/4/8/16/32，客户端完成一个请求后立即发下一个；固定每个请求实际 input/output token，测 aggregate、per-request、TTFT/TPOT/ITL/E2E 分位、queue time、失败率。closed-loop 会因服务器变慢而自动降低发请求速率，适合“固定用户数”，不适合容量上限。

第三层为 open-loop：Poisson arrival 或业务 trace，逐步提高 0.05、0.1、0.2、0.3、0.5 requests/s，保持长度分布和 burstiness。测 SLO goodput，并找到 p99 TTFT/TPOT 失控的饱和点。Djangodevreng 的 Office workload 展示平均吞吐正常但 p99 E2E 超过一分钟，说明这一层不可省。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集)

每层再分两种 cache：prefix cache off，建立不重复输入基线；prefix cache on，使用明确共享前缀比例，报告 hit rate 和节省。不能让同一 prompt 重复预热后一端命中 100%、另一端没缓存。生产确实有 system prompt 共享时，cache-on 是真实场景，但应和冷前缀结果并列。

### 10.6 输入、输出与停止条件

synthetic workload 的 token IDs 应由指定 tokenizer 生成并存档，避免随机 IDs 落到特殊 token 或无效分布。真实 prompt 应涵盖中文、英文、代码、长文档和业务工具调用，因为 tokenization、输出长度与模型路径可能不同。每个请求记录 requested 与 actual input/output tokens。

性能回归最好用 greedy 或固定 seed 的受控 sampling，强制 minimum output，避免 EOS 提前结束；但不要改出不自然的 server 路径。若使用 `ignore_eos`，显式记录，因为它改变真实生成语义。生产 trace 则保留自然 EOS，把实际 token 与完成率计入。两个实验回答不同问题。

流式与非流式要分开。TTFT 需要流式；总吞吐可从 server usage/事件时间核算。客户端时钟使用 monotonic clock，并校验多机 NTP/PTP 只用于跨主机对齐；不要用 wall clock 的跳变算 ITL。保存每个 token/chunk 到达时间和 usage，分析脚本再聚合，不能只保存终端打印的一行平均数。

### 10.7 预热、重复、随机化与热稳态

首次运行会包含模型 load、JIT、CUDA Graph、page faults 和 cache；稳态 benchmark 至少单独 warm-up，直到连续三次主要指标变化落入预设阈值。冷启动是用户关心的另一指标，应在明确 page cache 状态下独立报告 load-to-ready、first-request TTFT 和首轮功耗。

短 benchmark 易受 boost 与后台任务影响。OEM 热比较至少连续三十至六十分钟，直到温度/clock 进入稳态；对每个系统交叉随机化 workload 顺序，避免总是让某模式在冷机。环境温度每分钟记录，超过容许范围的 run 不删除，而标 invalid 并保留原因。

至少七次短测适合中位数与 bootstrap interval；长 trace 可三次但应给每次值。不要只报告最好一次。离群点若由已确认的系统更新/备份造成，可同时给全量与预注册剔除后的结果；原因和原始行保留。运行前写好停止规则，避免看到分数后继续跑直到出现喜欢的数。

版本 A/B 比较采用 ABBA 或随机顺序，防止温升/时间趋势。模型多时使用 block randomization；OEM 多时在同环境轮换。若只有一台样机，明确“设备内重复不是设备间样本”，不能由七次 run 声称七台机器的可靠性。

### 10.8 功耗与热的同步采样

墙功耗仪表至少 1 Hz，短 TTFT/峰值最好 10 Hz 以上；记录仪表型号、固件、精度、功率因数和校准。telemetry 与 wall 使用统一 run marker 对齐。每条请求保存开始/首 token/结束事件，才能积分 prefill 与 decode 的阶段能耗。

能耗表给出：idle 前后；model load；warm-up；steady workload；cooldown；总 Wh；扣 idle Wh；J/new input token；J/accepted output token；J/successful request；失败重试能耗。若功率采样只有整秒，不能把 100 ms TTFT 的瞬时能耗写到高精度；应延长重复任务或提高采样。

温度至少记录 CPU/GPU/NVMe/NIC、clocks、throttle flags、fan RPM（若可用）和 ambient。不同传感器采样点不可直接排序绝对温度；更关注同机器时序与是否触发 throttle。噪声测试与功耗同步，固定距离、方位、noise floor、LAeq 窗口和 workload phase。

### 10.9 多机附加协议

先跑每口链路与双口 RDMA microbench，再跑 NCCL collectives 的 message-size sweep，最后跑模型。记录 `ib_write_bw` 的 message size、QP、MTU、bidirectional 与 device；官方约 189.85 Gb/s 只对应其设置，复测不能只报“差不多 190”。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

NCCL 要保存算法带宽和 bus bandwidth，解释二者公式；测试 all-reduce、all-gather、reduce-scatter、send/recv，从几 KiB 到数 GiB。模型 profiler 再记录每层 collective 大小与 overlap。若 microbench 很快而模型慢，瓶颈可能是小消息 latency、同步、bubble 或 kernel；若 microbench 已慢，先修链路而不是调模型。

TP/PP/EP 各跑 batch/concurrency sweep，不能只取各自最佳点互比，因为最佳点的延迟可能不同。比较可用两种方式：相同 SLO 下最大 goodput；相同并发/长度下 TTFT/TPOT。对 OOM、kernel crash、rank timeout 单列稳定性矩阵。节点掉线恢复时间和 engine 重启也属于生产性能。

### 10.10 分析输出与“不能推断”列

每张结果表强制最后一列“不能推断”，示例：

| 结果 | 直接观察 | 允许推断 | 不能推断 |
|---|---|---|---|
| c1 tg 中位数 58.7 tok/s | 指定 GGUF/commit/context/短输出的离线生成 | 该配置的单流量级与版本回归基线 | 在线 p99、其他模型、模型质量、全年稳定性 |
| c128 aggregate 924 tok/s | 指定 vLLM 配方跨请求总输出 | 高并发下系统可提高 aggregate | 每用户 924、每用户流畅、SLO 合格 |
| 两口 RDMA 189.85 Gb/s | 特定 verbs 大消息吞吐 | 链路与 RDMA 在该配置接近标称 | NCCL、TP、应用加速比、TCP 吞吐 |
| GPU telemetry 70 W | 传感器域在该 phase 的峰值 | 可做同机同传感器时序比较 | 墙功耗、PSU 利用率、任务 Wh |
| 32K tg 比浅层低 27% | 同模型/commit 的 context 衰减 | 长上下文会降低该路径 decode | 所有模型固定降低 27%、原因完全是带宽 |
| OEM A 温度低 5°C | 该样机/ambient/phase 的传感器差 | 风道/曲线可能不同，需看 clocks | OEM A 必然更快、更静音或寿命更长 |

汇总脚本应从 raw events 重新算指标，而不是手抄终端。统计代码固定 commit，输出样本数、mean/median/std、分位、置信区间和失败数。图纵轴从零与否明确，速度比同时给绝对数；小于测量误差的差距标“不可区分”，不强行排序。

### 10.11 一套建议的最小公开矩阵

若资源有限，仍建议完成下列矩阵，足以避免最严重误导：

| 维度 | 最小取值 | 目的 |
|---|---|---|
| 模型 | 7–8B dense、约 30B dense、约 20/30B MoE、约 120B MoE | 分开容量、dense 流带宽与 active experts |
| 精度 | BF16/FP8 中至少一项，加一个 FP4/GGUF 低比特 | 验证低精度路径，不把格式混写 |
| 上下文 | 2K、8K、32K，若宣称长上下文再加 128K | 观察 KV/attention 退化 |
| 输出 | 32 与 256；能效/稳态加 1024 | 分开快速回归和持续 decode |
| 并发 | 1、4、16、饱和附近一点 | 分开单用户与 aggregate |
| 模式 | offline、closed-loop、open-loop 一条 | 分开 kernel、固定用户与到达率 |
| 版本 | 当前稳定版、最新适配版 | 评估可部署性与新 kernel 收益 |
| 能耗 | wall total + telemetry；cold + steady | 防止 PSU/传感器/任务能耗混用 |
| 稳态 | 短测与至少 30 分钟热浸泡 | 发现 fan/throttle/内存增长 |
| 多机 | 单机、双机 TP、双机 PP、独立副本 | 区分容量、延迟与 scale-out |

每格不必所有 runtime 都跑，但同一结论至少有一个可复现控制和一个目标生产配方。若只跑最佳配置，必须说明调参预算是否公平：每个 runtime 同等工程时间、同样允许 nightly/patch、同样允许 quant conversion。给一方专家调三天、另一方用默认命令，测的是调优投入而不是软件上限。

## 11. 基准陷阱逐项审计：一个数字如何在不造假的情况下误导

### 11.1 把输入处理和输出生成加在一起

`pp=4000 tok/s` 与 `tg=50 tok/s` 描述不同阶段。相加成 4050“总 tok/s”没有物理或用户语义，因为 2048 个输入与 128 个输出的工作量、持续时间不同。正确端到端时间近似为 `ISL/pp + OSL/tg + fixed overhead`，而不是用 `(ISL+OSL)/(pp+tg)`。例如 2048/4000 约 0.512 秒，128/50 约 2.56 秒，未计开销总计约 3.07 秒；错误相加法会得到约 0.537 秒，夸大近六倍。

MoE、长 context、在线 scheduler 下 pp/tg 还不恒定，精确值应来自每阶段事件。若 API 只给 E2E 和 usage，可用 TTFT 近似包含 queue+prefill，输出阶段用 token timestamps；不要为了补齐表而从不兼容指标反算虚假精度。

### 11.2 把 batch aggregate 当单用户

高并发表最醒目的往往是 c128 aggregate。对采购服务容量，它有意义；对桌面聊天，它几乎回答错问题。报告必须同时给 total output tok/s、每请求 p50/p99 TPOT、TTFT 与 goodput。粗除并发只给均值，且请求长度不同、continuous batching 和抢占会让长尾更差。

“系统同时服务 128 用户仍有 924 tok/s”若没有 arrival 与请求持续时间，也不等于稳定支持 128 active users。closed-loop 可能在每个请求完成后立即补发，open-loop 可能排队无限增长；需要观察 queue length 是否稳态、结束时是否清空 backlog。压测到固定请求数后停止输入，再忽略清队列时间，会高估可持续吞吐。

### 11.3 把总参数当每 token 工作量

GPT-OSS-120B、Qwen3-30B-A3B 等 MoE 的 total parameters 决定常驻容量，但 active parameters 更接近每 token 计算/权重流量。拿 120B MoE 与 32B dense 按总参数比较 token/s，可能出现“大模型更快”却不解释原因。反过来只写 active 3B，又会低估 30B 权重占用与加载。

公平表应并列 total parameters、active parameters、weight bytes、experts total/selected、shared expert、每层 routing。active parameters 不完全等于访问字节：专家 load balance、top-k、量化块、cache 与小 GEMM 利用率会改变。参数数用于解释，不是替代 profiler。

### 11.4 相同“4-bit”却不是相同模型

Q4_K_M、AWQ、GPTQ、NVFP4、MXFP4、bitsandbytes NF4、动态 FP4 在分组、scale、zero point、校准、未量化层和 kernel 上不同。文件大小、质量和速度都可能不同。只按位宽分组相当于把不同编解码器同称“压缩视频”。

比较低精度应至少给：源模型 revision；转换工具/commit；calibration dataset/hash；group size；scale dtype；哪些层例外；artifact hash/bytes；KV dtype；质量指标；实际 kernel。若运行时显示 fallback 到 BF16/GEMM，标签 FP4 不能证明全链路使用 FP4。

### 11.5 用模型名称代替 artifact

同名仓库会更新 config、tokenizer、chat template 与权重；社区又可能有多个量化发布者。写“Llama 3.1 8B FP4”不足以复现。即使 hash 相同，server 可应用不同 rope scaling、max context 与 generation config。表格中 model 列应是 `repo@resolved-commit/artifact-sha256`，人类可读名称只是旁注。

媒体没有 hash 时，不能擅自猜测最可能版本补齐。应写 unknown，使该结果停留在方向性等级。缺失本身是审计发现，不能为了完整排名伪造确定性。

### 11.6 短输出、EOS 与计时窗口

tg32 快速但易受启动和计时分辨率影响；模型可能提前 EOS，实际只生成几 token。若客户端用 requested 32 而非 actual 计数，速度虚高。强制 `ignore_eos` 可稳定长度，却改变自然工作负载。正确做法是 kernel 回归用固定强制长度、生产 trace 用自然 EOS，两表并列。

流式输出的计时起点要明确：请求发送前、server 收到后或 tokenization 后；终点是最后 token 到达、usage chunk 还是连接关闭。网络客户端在同机/异机也改变 TTFT。server-side 与 client-side 时间均可保存，不能混成一个小数。

### 11.7 只测重复 prompt，却不报告 prefix cache

连续对同一长 system prompt 发请求，prefix cache 开启后大部分 prefill 可被复用，TTFT 显著降低。这对真实多轮对话有价值，但若对方每次使用新 prompt，比较不公平。缓存命中率、共享前缀 token、cache 是否跨请求、淘汰与预热必须报告。

KV cache 和 OS page cache 还不同。权重加载后第二次运行更快可能只是页缓存；prefix cache 是模型 KV；CUDA Graph/cache 是执行计划；tokenizer cache 是 CPU。统一写“warm cache”无法解释结果。

### 11.8 把冷加载混入或隐藏

桌面用户频繁切换模型，load-to-ready 是体验；服务常驻数天，稳态 throughput 更重要。把一次 60 秒加载平均进一个 10 秒生成会让 runtime 看似极慢，把它完全删掉又误导短任务。应报告 cold load、cached load、engine build、server ready、first request 和 steady state 五段。

`mmap`、`--mmap 0`、direct I/O、SSD 和 Linux page cache 会改变加载，也可能影响第一次推理。Framework 社区同 GGUF 的 Spark 加 `--mmap 0` 后结果变化，证明这个变量不能省略。[S17](./sources-benchmarks.md#s17--framework-社区同一-gpt-oss-120b-gguf-比较-spark-与-strix-halo)

### 11.9 使用 mutable tag 或只写发布日期

`latest`、`nightly`、甚至版本 tag 都可能对应新 digest；源码 main 更会每日改变。文章发布日期不能确定测试日期和 bytes。保存 digest、commit 与 dependency lock，原始日志中打印版本。若旧镜像已无法拉取，报告仍可解释历史，复现评级下降；不能把今天的同名 tag 结果当原文复核。

新版本性能提高也不使旧结果“造假”。旧结果描述当时可买体验，当前采购需重测。版本曲线应保留，展示生态成熟速度与回归风险。只保留最新最好一项会隐藏不稳定性。

### 11.10 不同 attention 与 KV 设置

FlashAttention、FlashInfer、Triton、Marlin、CUTLASS 与 fallback 路径差异可显著；KV FP16/BF16/FP8/FP4 影响容量、带宽和质量；sliding window、MLA/GQA 改变上下文成本。表只写权重量化而不写 KV dtype，会把一部分内存和速度收益错归给权重。

attention backend 还可能按 shape 切换。启动日志声称 backend A，不保证每个层/长度都走 A；profiler 或 debug log需验证。某一 context 突然退化可能是 kernel boundary、graph miss 或 cache paging，不一定是物理带宽耗尽。

### 11.11 CUDA Graph、编译和首次 shape

CUDA Graph 减少 launch overhead，但捕获需要固定/覆盖 shape，首次请求可能触发构建；动态 shape 可能 fallback。社区 SGLang 从禁用到启用 graph 的提升展示其重要性。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果) benchmark 若反复用同一 shape，会享受最佳 graph；生产长度分散时命中率可能低。

报告 capture shapes、首次/稳态、graph memory 和 hit/miss。`torch.compile`、JIT、engine tactic selection 也同理。只取编译后最好吞吐回答稳态上限；用户体验还需 cold shape 延迟。

### 11.12 speculative decoding 未披露

草稿模型一次预测多个 token，主模型验证，accepted output tok/s 可能大增；收益取决于 acceptance、draft 大小、prompt 与 sampling。若一方开 speculative、另一方关闭，不能称同 runtime 基准。也不能把 draft/rejected token 加进用户输出。

公平报告包含 draft artifact/hash、draft KV、lookahead、acceptance rate、主模型 calls、最终质量、总内存和 wall energy。平台最佳赛道可允许 speculative，但控制赛道应关闭或双方同设。

### 11.13 prompt 长度与总 context 混淆

在已有 32K KV 后新增 2K 的 pp 与从空 cache 处理 32K 不是一个实验。前者 attention 查询面对深 cache，后者包含整个 prompt 构建。写 `context=32K` 仍不够，要分 `cached_before`、`new_input`、`output`。多轮聊天还要记录是否截断旧历史。

官方 128K/1K 与 32K/1K 表是不同问题，不能把 128K pp tok/s 直接用于 2K 日常聊天，也不能用 2K 表承诺长文档。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark)

### 11.14 忽略 tokenizer、CPU 与前后处理

offline synthetic 常跳过 tokenization；online E2E 包含 CPU tokenizer、JSON、chat template。多模态还有图像解码、视觉 encoder 与 token 展开。Spark 的 20-core Arm CPU、内存共享与 Python wheel 可能影响这一层。把多模态视觉 token 的“prompt tok/s”与文本 tokenizer 行横排尤其危险。

应分别计 CPU preprocess、queue、GPU prefill、decode、postprocess。若 runtime 无法提供阶段事件，使用 profiler/服务端 timestamp。CPU-only benchmark 与 CPU+GPU 共享带宽也可能相互干扰，后台 embedding、检索或工具进程不能忽略。

### 11.15 热机与短跑

十秒 microbenchmark 可能在高 boost、低风扇下完成，持续 agent 或 batch 服务会达到另一温度。OEM 热曲线显示 prefill/decode 对 CPU/GPU/NVMe/NIC 的压力不同。[S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review) 只跑一个模式不足以验证整机散热。

报告前五分钟、三十分钟、六十分钟 throughput/clock/temperature，比较斜率。温度高但 clock/吞吐稳定不等于 throttling；温度较低但功率策略保守可能反而慢。需看 `throttle reason` 与同一 workload 的时序。

### 11.16 功率边界偷换

240 W PSU、140 W GB10 TDP、70 W GPU telemetry、60–90 W wall LLM 出现在同一段时，必须逐项标计量边界。PSU 额定大不等于浪费 240 W，GPU telemetry 低不等于整机低。若作者只写“机器使用 100 W”，没有插座/传感器、平均/峰值、workload，不能计算能效。

token/s/W 还会偏爱高并发 aggregate，用户可能无法接受延迟。能效应在相同 SLO 与质量下比较 goodput/W 或 J/successful task。否则把请求积压后一次大 batch 可能得到漂亮吞吐/瓦，却不符合在线体验。

### 11.17 忽略失败和 OOM

只把成功请求用于吞吐、删掉 OOM/timeout，会让激进内存设置获胜。失败必须计数，并在任务级效率中视为未完成；自动重试的时间/能量也纳入。多机 rank crash 后框架可能重启并丢请求，稳定性比峰值重要。

容量比较中 OOM 不应记作 0 后与可行系统求平均，因为“不可运行”是类别结果；应单列 feasibility，再在双方可行的交集做速度比较。这样不会用 0 制造无限倍，也不会隐藏容量价值。

### 11.18 只测速度，不测质量

量化、speculative、不同 chat template 与 early stop 可让输出更快却变差。模型之间 token 长度也不同：更啰嗦模型完成任务用更多 token，tok/s 高不代表任务快。代码 agent 应看成功解决数、总 wall time、J/success；RAG 应看答案准确和引用；摘要看质量/压缩率。

质量评测也要版本和随机种子。若无足够质量数据，结论写“吞吐更高，质量影响未测”，不能简化为“性能更好”。

### 11.19 只给平均数，不给分布

在线服务 p99 往往由 queue、reclaim、长请求或 graph miss决定。Djangodevreng Office 例中 median TTFT 约 1.05 秒、p99 约 3.02 秒，median E2E 约 29.29 秒、p99 约 62.77 秒。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集) 单一 average 会隐藏用户最差体验。

分位计算要说明样本量和方法；样本 20 时 p99 几乎只是最大值。输出 ECDF 或至少 raw events。多次 run 先在请求层合并还是先算每轮分位再汇总，会产生差异，分析脚本需固定。

### 11.20 图表小数与统计显著性

来源可能给 39.55 与 39.42，保留两位不表示测量能区分 0.13。没有重复/误差，不能给名次。媒体自动表格常显示高精度只是软件格式。报告速度比时带 confidence interval；区间重叠或差异小于预设 practical threshold，写“同量级/不可区分”。

实际采购的显著性还包括工程意义。提高 2% 但需要 nightly patch、偶发 crash，未必胜过稳定版；提高 20% 且质量相当才更可能改变选择。统计与实际阈值都应预注册。

### 11.21 调参预算不对称

框架 A 使用作者推荐 image、CUDA Graph、最佳 quant、调一周；框架 B 使用 pip 默认、未启 flash attention，然后排名，结果主要是投入差异。公平性可用固定调参预算：同一工程师时长、相同文档/专家帮助、允许同等级 patch，记录每次尝试。也可设“默认体验”赛道，但必须双方用官方推荐默认。

平台生态本就是产品一部分，最佳配方比较合理；问题在于不能把它称“纯硬件”。报告同时给 out-of-box 与 tuned，可量化部署成本和上限。

### 11.22 选择性展示模型与上下文

只选 Spark 擅长的长 prefill，或只选 Mac 擅长的 dense decode，都会真实但片面。测试矩阵应在看到结果前定义，至少覆盖 small dense、large dense、MoE、短/长 context、c1/high concurrency。无法跑的格保留。

结论按场景加权时公开权重，例如本地编码 60% c1 decode、20% pp、20% load；文档批处理可能 70% prefill、30% decode。一个“综合分”没有公开权重不可审计。

### 11.23 网络 microbench 冒充模型扩展

189.85 Gb/s RDMA 不代表 TP 加速 1.9 倍；collective 还受 latency、消息、同步和计算重叠。相反应用慢也不证明 NIC 坏。网络、NCCL 和应用三层各有基线，逐层定位。200 Gb/s 与 273 GB/s 的 bit/byte 差异必须换算。

多机图若只给节点数和 tok/s，缺并行策略，无法解释。独立副本 scale-out、TP、PP、EP 是不同实验，不能在折线里连成一种“扩展”。

### 11.24 供应商样机与独立性

第三方媒体即使收厂商样机也能做有价值测量，但应披露 preproduction/loaner、厂商是否参与配置、文章赞助和 embargo。STH 明示 NVIDIA 提供 preproduction sample，所以其早期结果应绑定该状态。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页)

“第三方”不自动等于完全独立；“官方”也不自动等于错误。证据评级看方法透明、原始数据和复现，而非仅看作者身份。最佳结论往往由官方定义加透明第三方/社区测量互相约束。

## 12. 场景化测试设计：不同用户需要不同 benchmark

### 12.1 单人本地聊天与编码助手

目标通常是 c1/c2 交互：TTFT、连续输出节奏、模型质量、上下文增长、load-to-ready 与噪声。推荐用真实聊天长度分布：2K、8K、32K 历史；输出 128/512；工具调用包含 JSON。报告每轮 context 累积、prefix cache、p50/p95 ITL 与 UI 客户端开销。

单人场景不应以 c128 aggregate 决策。一个 120B MoE c1 约 20–60 tok/s 可能足够，但长 context 可能降速；更小模型输出更快却质量不同。用固定编码任务仓库测解决成功率和总时间，比只看 tg 更贴近价值。编译/测试工具可占 CPU 与 UMA 带宽，应在 agent 全流程中保留，而另有纯模型 baseline 用于定位。

噪声和 idle 更重要：机器多数时间等待用户，22 与 40 W idle 会影响日耗，短 prefill 风扇尖峰影响桌面体验。测显示连接、headless、NIC link、夜间 idle 和一小时 agent 循环，不只测满载。

### 12.2 多用户内网服务

目标是 SLO goodput 与容量。使用 open-loop 到达率和真实 ISL/OSL 分布，逐步负载直到 p99 TTFT/TPOT 超阈值。报告 aggregate、per-user、queue、failure、KV occupancy 与 power。closed-loop c128 峰值只能作为饱和上限，不等于可服务人数。

vLLM/SGLang 的 scheduler、max batched tokens、prefix cache 与 KV dtype 会主导。固定质量和安全余量，不能为了最高 aggregate 把 UMA 设到频繁 reclaim。测试一小时以上并注入长请求，观察短请求是否 head-of-line blocking。若有优先级/SLA 队列，分别报告。

部署可用两台独立副本做高可用/scale-out，也可模型并行。若单机已放得下，独立副本常减少跨机通信并改善故障域；但每副本 KV/权重重复。比较 load balancer、会话粘性、prefix cache 命中与故障切换，不能只跑 TP。

### 12.3 长文档、RAG 与批量摘要

RAG 端到端包含检索、rerank、拼 prompt、tokenization、prefill、generation。Spark 的长 prompt pp 可能是优势，但 128K context 会提高 TTFT/attention/KV，且检索进程与 GPU 共享内存。分别测模型-only 和 full pipeline，记录 CPU、SSD、NIC 与 UMA。

输入长度用真实分布而不是每次刚好 128K；测试 8K/32K/64K/128K，并验证 retrieval quality。长 context 能装下不代表比检索更准确。prefix cache 对固定文档/系统前缀可能有益，命中率需现实。批量摘要可提高 batch aggregate，但还要看每文档完成时间和能耗。

对文档隐私，公开 benchmark 可用生成文本但保持 token/段落结构；企业内部应保存 prompt hash 与访问控制。客户端 tokenizer 与 server 一致，避免中文 token 估计误差。

### 12.4 大模型容量探索

目标是“单机是否能运行 120B/200B 类低比特制品”。先做容量预算，再逐级 context/concurrency；报告 load 成功、稳态内存、最小安全余量、c1 tg、32K/128K 退化、OOM/reclaim。官方 200B 定位提供可行性线索，但必须给 exact recipe。[S02](./sources-benchmarks.md#s02--dgx-spark-hardware-overview)

不要为了装下把 swap 当透明显存而不报告。若权重或 KV 实际 page 到 SSD，token/s 与 p99 可能崩溃；“能加载”应和“稳定服务”分级。量化质量尤其重要，大模型极低比特未必胜过更小高精度模型。

双机到 405B 的验证需要模型分片、网络与并行策略；单机 OOM 的模型不计算 speedup，只标 capacity unlock。报告每节点内存、网络 bytes/token、TPOT 和总 wall Wh。

### 12.5 微调与训练

推理 token/s 不能推微调性能。训练包含 forward、backward、optimizer、activation、checkpoint、数据加载；FP4 inference peak 与训练精度路径不同。测试需写 sequence length、global/micro batch、gradient accumulation/checkpointing、LoRA rank/target modules、optimizer、precision、tokens/s、step time、最大稳定 batch、peak UMA、checkpoint time 和 loss/质量。

128 GB UMA 可让较大 LoRA/QLoRA 配方可行，但 CPU/OS 同样需要余量；optimizer offload、activation checkpoint 以计算换内存。若一步能跑但频繁 OOM/reclaim，不是稳定训练。至少热浸泡多个 epoch/固定数百 step，保存 loss、clock、temperature 与 wall energy。

不同平台训练生态差异比 llama.cpp 推理更大，MLX、PyTorch CUDA/ROCm 的 optimizer/kernel 不同。只能比较完成相同训练目标的时间/能耗/质量，不能由 decode 表推断。

### 12.6 多模态与视觉语言模型

多模态 benchmark 必须拆图像 decode/resize、vision encoder、projector、text prefill、generation。图像分辨率、patch/token 数、视频帧数和预处理线程需固定。官方表的 Qwen2.5-VL 高 prompt token 数不能直接与纯文本行比较，因为 token 语义/计数不同。[S06](./sources-benchmarks.md#s06--nvidiadgx-spark-上的生成式-ai-性能)

任务指标可用 VQA/文档 OCR/图表理解准确率与端到端 latency。若视觉 encoder 结果缓存，cache-on/off 分列。视频会增加 SSD/CPU/内存带宽，统一内存争用更明显；只测预编码 image embeddings 会漏掉用户链路。

### 12.7 批处理数据生成

目标是 aggregate、J/token、稳定性和输出质量，不是 c1。离线 runtime 可将 batch 提高到显存/KV饱和，测不同 input/output length bucket。长度混合会产生 padding 或 scheduler 差异，按 bucket 与真实 mix 都测。

吞吐高但失败/重复/低质量会增加后处理。按 accepted records、通过质量过滤的 token 和完成全部数据集的 wall time/Wh 报告。机器一夜运行要检查热、内存泄漏、SSD log 与恢复；短峰值不够。

若多台 Spark，各跑独立 shard 通常比一个模型跨机容易线性，除非单个模型放不下。记录数据 shard、随机 seed、去重和失败重试，避免把重复输出当 throughput。

### 12.8 低延迟工具调用与 agent

agent 有多次短模型调用、tool latency、长系统 prompt、KV/prefix cache 和并行分支。单次 OSL 可能只有几十 token，TTFT 比 tg 更重要；CUDA Graph/HTTP/tokenizer 固定开销占比高。用完整任务 DAG 测 wall time、成功率、模型调用数、tool wait、tokens 与 Wh。

官方 autonomous agents 博客的 128K/1K 和 concurrency 表提供特定大调用基线，但不能代表短工具调用。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark) 应添加 2K/64、8K/128、共享 system prefix 的场景。独立 agent 可分散到多机，测 scale-out；共享一个大模型时测 queue 与 cache。

### 12.9 软件开发与兼容性验证

Spark 也可能用于在桌面验证 CUDA/Arm64 容器和模型转换，目标不是最高吞吐。benchmark 应记录 build 成功率、依赖安装时间、engine build、模型转换、磁盘占用、错误与可移植性。一个 runtime 速度略慢但官方容器可直接运行，可能减少工程成本。

版本成熟度用回归矩阵：稳定版、NGC 推荐、新 nightly；相同 smoke/性能/质量；记录 kernel fallback/crash。NVIDIA 已知问题称最新性能常先进入 NGC 容器，host CUDA 仅按发布状态验证。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues) 这意味着“host 安装失败”与“硬件不支持”不能混写，容器/host 两条路径都要测。

### 12.10 OEM 采购验收

采购比较除了同 runtime 吞吐，还应测冷/热 SSD、持续温度、噪声、idle/load wall、NIC 双口、USB-C 供电、睡眠/唤醒、firmware 更新、稳定性和可维护性。电源适配器必须使用原配，官方警告其他适配器可能降性能或关机。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

统一脚本跑至少三台同型号若条件允许，才能估设备间差异；只有一台时写 case study。热测试同 ambient 与摆放间距，避免一台吸入另一台热风。噪声同时记录 tonal，SSD/NIC 温度不能因只看 GPU 而遗漏。

验收标准用阈值而非名次：目标模型 c1 tg 不低于 X；32K p99 TTFT 不超过 Y；一小时无 throttle/crash；wall energy 不超过 Z；noise/temperature 在限制内；可用内存在安全余量下满足。这样不同 OEM 接近时可同时合格，不强行选“快 0.5%”者。

## 13. 性能争议逐案裁决

### 13.1 “Spark 实际只有广告性能的一半”

**判定：表述无定义，不能成立。** 广告分母若是 sparse FP4 1 PFLOP，而实测是 dense FP4、FP8、BF16、模型 prefill 或 decode，比例均不同。去掉稀疏后理论 FP4 约减半，本身就可能被描述成“一半”，但这不是硬件未达标，而是 workload 不满足稀疏条件。再换到 BF16，理论折算继续变化。

可验证版本应写：“固定 MAMF commit、矩阵形状与 dense BF16，测得 X，相对同口径理论 Y 为 Z%；固定模型/runtime，端到端指标为另一组。”The Register 的约 101 TF BF16/207 TF FP8 提供量级证据，但缺完整 microbenchmark 复现字段，不能作为最终合规测试。[S23](./sources-benchmarks.md#s23--the-registerstrix-halo-vs-dgx-spark-深度测试)

### 13.2 “1 PFLOP 所以任何模型都应该极快”

**判定：错误。** Batch-1 decode 常受权重/KV 内存流限制，273 GB/s 比算术峰值更能约束；prefill 较容易复用权重并用 Tensor Core。上游表中 pp 数千而 tg 数十正是阶段差异。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表)

“极快”还需相对模型、上下文和质量定义。20B MoE 的 80 tok/s、120B MoE 的 50 tok/s、dense 32B 的 10 tok/s可以同时合理。不能用参数标签或算力单项预测。

### 13.3 “128 GB 就是 128 GB 显存”

**判定：营销化简写，不适合作容量规划。** 它是统一内存，价值在 CPU/GPU 可共享大池并减少传统拷贝/独显容量墙；代价是 OS、CPU、显示、runtime、权重和 KV 共同占用。官方明确 `nvidia-smi` iGPU memory 不受支持，并说明 `cudaMemGetInfo` 局限。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

采购可称“128 GB coherent unified memory”，不能承诺“128 GB 模型可用显存”。真正可用量由稳定 SLO 下的失败边界定义。较新固件显示预留 2/4 GB 只是其中一项，不是唯一扣除。

### 13.4 “能跑 200B，所以 200B 都能流畅”

**判定：错误外推。** 官方支持/定位证明某些低精度、模型结构和上下文配方可运行；不证明 BF16 dense、任意 KV、任意 runtime。参数总数对 MoE 的容量和 active compute 含义不同。[S02](./sources-benchmarks.md#s02--dgx-spark-hardware-overview)

应要求给 exact artifact、weight bytes、active parameters、context、concurrency、pp/tg/TTFT 与余量。若仅能以极短 context、慢 decode 装载，仍是容量成就，但不能称交互流畅。

### 13.5 “273 GB/s 足以解释所有 token/s”

**判定：只可作一阶 roofline。** Dense c1 decode 可用有效带宽/权重字节估上限；Qwen3-32B Q4 的等效约 193 GB/s 提供一个透明例子。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench) Prefill、batch、MoE、长 attention、cache 和量化解包会改变算术强度/流量。

若要因果归因，需要硬件 counter、profiler 与敏感性实验。只看到 tg 下降，不能断定“带宽饱和”；可能是 kernel fallback、KV、graph miss、温度或调度。

### 13.6 “Ollama 只有十几 token/s，硬件不行”

**判定：证据过时且字段不足。** STH 早期 preproduction/Ollama 对 GPT-OSS-120B 记录约 14.48，但精确制品、版本、prompt/context 不全；后续 llama.cpp MXFP4/commit 的短基准约 58.72。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表)

二者巨大差异提醒重测，不能凭缺字段资料归因。可能是制品、runtime、context、统计或软件成熟度；不得挑最新数字反过来指控早期作者，也不得用早期体验代表 2026 当前状态。

### 13.7 “某框架比另一框架快五倍”

**判定：除非同模型/量化/请求/版本/调参预算，否则不可接受。** 论坛中 TRT-LLM 约 62、vLLM/SGLang 数百的聚合差距缺少完全同调优证明；同帖 SGLang 仅修 graph/config 就从约 243 升至 323。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果)

合理陈述是“公开脚本中的配置 A 在该请求集得到 X，配置 B 得到 Y；由于 engine/kernel/并行等未冻结，不归因于框架固有上限。”若厂商要主张框架优势，应公开完整 artifact、commands、raw requests 和调优过程。

### 13.8 “vLLM/SGLang 不支持 Spark”

**判定：过时或绝对化。** vLLM 官方已有 `sm_121` 配方与数字，SGLang 也有可运行镜像/社区结果；但特定 release、wheel、kernel 或量化可能不支持/回退。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方) [S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果)

支持是矩阵而非布尔值：版本、Python、CUDA、architecture、quant、attention、single/multi-node。报告具体失败组合和修复版本，不能把一个 pip wheel 安装失败提升为平台永久不支持，也不能由一个成功 demo 宣称所有模型生产成熟。

### 13.9 “双口只能跑 96 Gb/s”或“必定跑满 200 Gb/s”

**判定：两种绝对说法都错误。** STH 早期 `iperf3` aggregate 约 96；官方后期 RDMA 两 link 约 189.85。协议、工具、固件、拓扑和参数不同。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

TCP 用户实际吞吐需 iperf 参数/线程/CPU；RDMA 需 message/MTU/QP；NCCL 需 collective；模型需 runtime。每层分别复测。链路标称只是上限，应用不能借 microbench 作保证。

### 13.10 “两台一定快两倍”

**判定：取决于问题。** 官方 Llama 70B decode TPOT 从 1 到 2 台约 2.02 倍，但 TTFT 仅约 1.56 倍；StorageReview GPT-OSS BS1 的 PP 慢于 TP，高 batch PP 又大幅领先。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark) [S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review)

两台使单机 OOM 模型可运行，是容量收益而非速度倍数；各跑独立 job 更易近线性；跨机单模型受通信。必须明确 TP/PP/EP、batch、指标、总功耗和成本。

### 13.11 “PP 总比 TP 快”

**判定：错误。** GPT-OSS 高 batch 的 PP 优势来自填满 pipeline、减少每层 collective；BS1 pipeline bubble 使 TP 领先。Llama 8B Decode-heavy 中 TP 到 BS128 仍可能领先。[S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review)

策略选择应做目标 workload sweep，寻找 crossover；还要看延迟 SLO。只取 PP 最佳 aggregate 对 TP c1，或反之，是选择性比较。

### 13.12 “240 W 太耗电”与“只耗 70 W”

**判定：边界混乱。** 240 W 是 PSU，140 W 为 GB10 TDP，约 70 W 是某媒体 GPU telemetry，60–90 W 是另一个早期 LLM wall 范围，combined stress 略低 200 W。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review)

用户电费使用 wall Wh；散热设计参考规定 TDP/最坏状态；同机调优可用 telemetry。没有 workload 与积分，无法称能效高低。

### 13.13 “更新后所有机器 idle 都是 22 W”

**判定：过度外推。** 一次媒体测得 FE headless 约 22 W、显示连接约 25 W，早期约 37 W；Dell 在其条件下仍 35–37 W。[S25](./sources-benchmarks.md#s25--toms-hardware更新后空闲功耗) 说明版本/NIC/display/OEM重要，不是统一常数。

复测要固定 UEFI/EC/OS/driver、ConnectX link、显示、桌面、等待时间与仪表。即使同版本，外围设备和电源效率也会影响 wall。

### 13.14 “温度接近 88°C 所以必然降频”

**判定：温度单独不足。** Dell CPU prefill 峰值约 87.7°C，但媒体报告稳定、无明显 throttling；GPU/其他部件曲线不同。[S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review)

要看 clock、功率、throttle reason 和吞吐是否随时间下降。传感器上限由部件定义；不能用桌面 CPU 经验替代。反过来“未观察降频”也只适用于其一小时/环境，不保证更热房间或灰尘条件。

### 13.15 “Founders Edition 安静”或“OEM 更安静”

**判定：需区分标准声明与实测。** 官方 FE 有运行声压约 29 dB、idle 约 13 dB 的声明口径；STH 约 1–1.5 m `<40 dBA` 是较粗媒体观察；ASUS 风道照片没有声学数据。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页) [S19](./sources-benchmarks.md#s19--servethehome-asus-ascent-gx10-review)

只能说 FE 有官方声明且媒体主观认为安静。跨 OEM 要同房间/距离/noise floor/workload 的 LAeq/频谱；散热更强可能用更低转速，也可能追求更高功耗，不能由孔洞推断。

### 13.16 “Apple 带宽高，所以一定胜 Spark”

**判定：只对部分内存受限 decode 有方向性。** 媒体见 M4 Max 部分 dense/MoE decode 领先，Spark 长 prefill 领先；具体模型幅度不同。[S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai)

内存带宽不是唯一约束，Metal/MLX/CUDA、量化、Tensor Core、attention 和 context 都影响。相同 llama.cpp/GGUF 是控制赛道，MLX vs TRT/vLLM 是平台最佳赛道；两者不能混成 silicon结论。

### 13.17 “MLX 就是 llama.cpp 的 Apple backend”

**判定：错误。** llama.cpp 有 Metal backend；MLX/MLX-LM 是独立框架。[S30](./sources-benchmarks.md#s30--apple-mlx-与-mlx-lm-官方仓库) 媒体连写不应作为技术定义。

报告必须写实际 runtime。若 Mac 用 MLX、Spark 用 llama.cpp，差异包含框架；若双方用 llama.cpp，不能推出 MLX 最佳表现。

### 13.18 “同一 GGUF 就是纯硬件测试”

**判定：比不同制品公平，但仍是平台栈测试。** 同 GGUF、同 harness 控制模型字节/tokenizer，CUDA/ROCm/Vulkan/Metal kernel、编译、driver、OS 与 cache仍不同。Framework 社区同制品因 `--mmap 0` 与 build 更新改变结果。[S17](./sources-benchmarks.md#s17--framework-社区同一-gpt-oss-120b-gguf-比较-spark-与-strix-halo)

应称“可移植工作负载的端到端平台比较”，不是裸 silicon。真正硬件 microarchitecture 对比需同等优化 kernel与计数器，仍很难完全消除软件。

### 13.19 “量化越低，速度必然越快”

**判定：不保证。** 更低位宽减少流量并可能提高 Tensor Core 吞吐，但若 kernel 不成熟、需解包/回退、小 shape 利用差，收益可小或为负。社区 Marlin/FlashInfer 路径即显示 dispatch 重要。[S28](./sources-benchmarks.md#s28--nvidia-forumsm121-上-nvfp4marlin-路径)

量化还影响质量和 KV/工作区。比较实际 artifact+kernel，不根据位宽名预测；质量未测时写明。

### 13.20 “媒体数字有两位小数，所以很精确”

**判定：格式精度不等于测量精度。** 若没有重复、环境、raw data 与误差，39.55 和 39.42 可能不可区分。桌面后台、温度和 scheduler 都可造成百分之几波动。

保留原报告小数以忠实引用，但分析应四舍五入到证据支持的有效位，并用“约”。跨来源尤其不能按 0.1 token/s 排名。

### 13.21 “社区结果不可信”与“官方结果都是营销”

**判定：按身份一刀切都错误。** 官方最适合定义规格、格式、版本与推荐命令；社区仓库可公开 scripts/raw logs，复现性有时高于媒体；媒体提供样机横向与仪表；每类都有偏差。

本章按环境完整与复现评级，而非作者标签。llama.cpp 上游/社区表因命令公开可到 A-；官方营销表缺 artifact/hash 可能只有 B；二手社交转述为 D。结论用不同属性证据交叉，而不是投票。

### 13.22 “一次跑通就说明生产稳定”

**判定：错误。** 一次请求无法发现热、内存增长、长尾、kernel边界、多机 rank crash、NIC error。四机社区矩阵的 illegal instruction/EP crash 提醒成功格之外的稳定性。[S29](./sources-benchmarks.md#s29--nvidia-forum--dgxarley4-台-asus-gx10-集群矩阵)

生产验收需长 trace、版本锁定、失败注入/恢复和至少数百请求；“可运行”与“SLO 稳定”分级。

### 13.23 “相同 token/s 就有相同用户体验”

**判定：错误。** 一个系统 TTFT 低但 decode 较慢，另一个首等很久后快速输出；aggregate 相同但 p99/ITL 不同；模型输出长度/质量也不同。用户会感知首 token、卡顿、完成时间和答案。

至少画 TTFT、TPOT/ITL、E2E、成功率和输出长度分布。agent 还看整个任务，不把模型 token/s当唯一 KPI。

### 13.24 “没有公开结果就按理论补齐”

**判定：禁止。** 未测字段标 unknown。可复现推导必须单列公式/假设，不能放进“实测”列。例如由 TPOT 269 ms 推导约 3.72 tok/s可以标推导；不能由 273 GB/s 猜某模型实际 15 tok/s再写实测。

图表缺原数时只引用文章文字的方向，不视觉估读到两位小数。来源台账明确记录缺失字段，防止二次传播把估计变事实。

## 14. 对公开数字的二次计算：只做有单位、有假设的推导

### 14.1 从官方 pp/tg 还原近似端到端时间

官方 ISL 2048、OSL 128、BS1 表可用 `2048/pp + 128/tg` 计算不含固定开销的理论阶段和。以 GPT-OSS-120B MXFP4/llama.cpp 的 1725.47 pp、55.37 tg 为例：prefill 约 1.187 秒，decode 约 2.312 秒，合计约 3.499 秒。GPT-OSS-20B 的 3670.42/82.74 则约 0.558+1.547=2.105 秒。[S06](./sources-benchmarks.md#s06--nvidiadgx-spark-上的生成式-ai-性能)

**[可复现推导]** 这些只是由平均速率还原的阶段近似，不包含 tokenizer、queue、首/末固定开销，也假设速率在阶段内恒定。不能写成官方 E2E；用途是展示 20B 与 120B 在该配方的完成时间量级，并证明生成阶段可比 prefill 更耗时。若真实流式 tg 的定义排除首 token，公式还需补 TTFT/固定项。

Qwen3 14B NVFP4/TRT-LLM 的 5928.95/22.71，近似 prefill 0.345 秒、decode 5.636 秒；虽然 pp 比 GPT-OSS-20B 高，tg 更低，整体反而可能更久。这进一步说明不能用 pp 一列排聊天体验。模型生成质量/架构不同，仍不可称 runtime 比较。

### 14.2 从 TPOT 反推单流 decode

官方 Llama 70B 多机表给 TPOT 269/133/72 ms。`1000/TPOT_ms` 分别约 3.72、7.52、13.89 tok/s；相对单机约 1、2.02、3.73 倍。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark)

推导假设 TPOT 是每 accepted token 的平均稳态间隔，没有复杂 speculative 批次；若 TPOT 是均值而 ITL 分布宽，倒数不等于请求平均 tok/s 的严格统计。结果应标“由官方 TPOT 反推”，不放进官方直接测量列。四机 3.73 倍是该模型、BS1、32K/1K、TRT-LLM 的 decode scaling，不是总体扩展效率。

TTFT speedup 用 33415/21384≈1.56、33415/15552≈2.15。将 TTFT 与 TPOT 放在一起可估 1K output 的大致阶段时间：单机约 33.4+约 269 秒，四机约 15.6+约 72 秒；输出阶段占主导，所以 E2E 可能接近 TPOT scaling，但精确首/末 token定义需原始数据。这是设计容量实验的估算，不替代实测。

### 14.3 并发 aggregate 的人均下界式解释

StorageReview Llama 8B FP4 c128 aggregate 924.1，简单平均 7.22 tok/s/request；c1 是 34.1。[S20](./sources-benchmarks.md#s20--storagereview-nvidia-dgx-spark-review) 平均显示每流速率显著下降，但不能当 p50，因为并发请求可能长度不同、非同时活跃。若所有 128 请求在整个测量窗均持续且输出等长，7.22 才接近 per-stream；缺这些条件时只写 aggregate/concurrency 的算术均值。

GPT-OSS-20B c128 611.7，均值约 4.78；GPT-OSS-120B c64 162.7，约 2.54。对交互用户可能偏慢，但服务器会随请求完成重新调度，体验需 TTFT/TPOT。不能由平均宣布“不流畅”，只能指出媒体表缺 SLO 数据。

Qwen3-Coder-30B-A3B FP8 c64 aggregate 482.6，相比 c1 46.5，总 throughput 约 10.38 倍而节点/设备不变，说明 c1 未饱和计算或 scheduler 通过 batching 提高利用；每流平均约 7.54。这个结果支持“batch 提高总效率、降低每请求速率”的一般解释，不支持 FP8 对所有模型 10 倍 scaling。

### 14.4 PP/TP crossover 的倍率与成本

GPT-OSS-120B Equal BS128，PP/TP 为 554.69/252.01≈2.20；BS1 为 28.79/39.55≈0.73，即 PP 慢约 27%。Prefill-heavy BS128 为 310.63/164.99≈1.88；BS1 为 29.60/37.97≈0.78。[S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review)

**[可复现推导]** crossover 不只“PP 随 batch 更好”，也显示 workload shape改变幅度。Equal 可能给 pipeline 更多可重叠工作，prefill-heavy 又受 stage/activation/计算分布影响。缺 exact ISL/OSL 与每请求 latency，不能推 PP 的用户 SLO。两者都用两台，硬件成本近似相同，但 wall energy仍应积分；aggregate高不保证 PP 每成功请求 Wh 更低，尽管完成同批任务更快通常有潜力。

Llama 8B Decode-heavy BS128 TP/PP 366.7/330.5≈1.11，说明小 dense 模型即使高 batch 也未跨到 PP 优势。策略推荐必须以目标模型测试，不用参数规模线性插值。

### 14.5 RDMA 与本地内存的数量级

189.85 Gb/s ÷ 8≈23.73 GB/s；23.73/273≈8.69%。如果 TP 某步必须跨机传与本地权重读取相近字节且无法重叠，网络可比本地内存慢约 11.5 倍；实际 collective、双向与算法定义使简单比值不是应用 slowdown。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

这个数量级解释为何细粒度每层 collective 敏感，也解释 PP 减少通信频率可能在高 batch获益。不能拿 8.69% 预测 TP 只剩 8.69% 性能，因为多数计算/内存仍在本地，通信量不等于全部权重流量，并可重叠。正确使用是提醒 profiler关注通信，而非替代 profiler。

STH 96 Gb/s `iperf3` 约 12 GB/s，约为官方 RDMA 一半。若软件只走单条/受 TCP/CPU 限制，这个量级合理；没有端口/线程日志不能确定原因。不得由差值推断硬件有一口坏掉。

### 14.6 内存 roofline 的单位敏感性

若 Qwen dense GGUF 实际 18 GiB，字节为约 19.33 GB；273/19.33≈14.1 tok/s，测 10.7 对应约 207 GB/s、约 75.8% 标称。若“18 GB”是十进制，前述为 15.2 上限、193 GB/s、70.7%。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench)

两种结果差约 7%，说明来源必须给文件准确 bytes。本文引用约 193/71% 时明确沿用 18 GB 十进制近似；不能把它报到三位有效数字。更精确复现从 `stat --printf=%s` 获取 bytes，并确认每 token 实际读哪些层。

理想式忽略 KV/scale/activation 后仍只达到上限。若测量超出 `273/file_bytes`，优先检查 MoE、cache、文件含未激活权重、压缩/共享、单位和 benchmark 定义，而不是宣布突破物理带宽。若远低于上限，需区分内存效率、kernel、context、CPU 和热状态。

### 14.7 长上下文衰减的相对量

上游 GPT-OSS-20B tg 从 83.43 到 32K 的 61.65，保留约 73.9%；GPT-OSS-120B 58.72→42.76，约 72.8%；Qwen3-Coder-30B-A3B 61.06→30.21，约 49.5%；Gemma 3 4B 81.05→62.28，约 76.8%。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表)

相似的 GPT-OSS 百分比可能来自相近架构/kernel，但不能据两点建立平台定律；Qwen 显著更陡说明模型 attention/KV/实现决定性。pp 衰减也不同，GLM-4.7 Flash 2364.18→567.20 只保留约 24%，需要进一步验证命令、attention结构与 backend，不能归咎统一内存单一因素。

长 context 报告最好用相对曲线和绝对数。仅给“下降 50%”可能掩盖 60→30 与 10→5 的体验差；仅给绝对又难比较敏感性。每个点重复、固定 output、记录 KV bytes和 actual context。

### 14.8 官方 agent concurrency 的效率与延迟

Qwen3 Coder Next FP8/vLLM、32K/1K，c1→c4 aggregate generation 38→53，仅约 1.39 倍；完成四任务时间 35→91 秒，约 2.6 倍单任务时间；如果串行四次按 35 秒约 140 秒，所以并行节省约 49 秒或 35%。[S08](./sources-benchmarks.md#s08--nvidiascaling-autonomous-ai-agents-and-workloads-with-dgx-spark)

这三种倍率回答不同问题：瞬时输出吞吐 1.39 倍；相对单任务延迟恶化 2.6 倍；四任务 makespan 比串行快约 1.54 倍。任何一个都不能单独叫“并发扩展率”。官方“4 jobs in 2.6x time”是直观表达，运营者还需要每任务 p99与能耗。

prompt throughput 3261→9616 约 2.95 倍，generation 只 1.39 倍，说明阶段的 batching/瓶颈不同。用总 token/s混合会随 ISL/OSL 比例任意变化。

### 14.9 vLLM 公开配方的 token 时间复算

Nemotron 3 Super 1834/32、TTFT 1.12 秒、decode约 23.7。若把首 token后的 31 个间隔估为 31/23.7≈1.31 秒，总计约 2.43 秒，与博客给出的约 2.47 秒量级一致；7234/124、TTFT 3.84、余下 123/22.9≈5.37，总约 9.21 秒，与约 9.26 接近。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方)

这个交叉核对表明 usage 与时间口径基本自洽，也说明 tg 通常按首 token后的间隔。不能直接用 OSL/tg 加 TTFT，否则会多算一个 token间隔，短 OSL 时差更明显。严谨原始格式应给首末 timestamp和 actual count，避免推断。

### 14.10 open-loop Office 的服务含义

200 prompts、Poisson 0.3 request/s，理想平均到达跨度约 667 秒，实测 duration 698.24 秒同量级，说明运行末尾还需清队列/随机到达；aggregate output 139.05、peak concurrency16。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集)

median TPOT 61.54 ms 对应约 16.25 tok/s 的中位相邻速率，p99 85.59 ms约11.68；与 aggregate139不同，因为多个请求同时输出。median E2E29.29、p9962.77 受约500 output tokens、TTFT、queue和长度变化。不能用 aggregate/peak concurrency=8.69 代替p50，因为并发随时间变化。

零失败是该到达率/运行的积极信号，不能证明更高到达率或长期零失败。需做 rate sweep找 SLO knee。

### 14.11 功耗区间的任务能耗示例

若某 LLM 在 80 W wall 下持续 60 秒，任务能耗为 80 Wh/60≈1.33 Wh，即4.8 kJ；若生成 1000 accepted output tokens，是4.8 J/output-token。这里只是演示公式，不是来源中的 Spark实测任务，因为 STH 的60–90 W与具体完成时间/模型未一一绑定。[S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页)

若错误用240 W PSU计算，会得到14.4 J/token，夸大三倍；若用70 W GPU telemetry，则漏整机。这个例子说明没有同步功率时间序列就不要发布 J/token。实际还需包含input工作，说明是否扣idle。

对全年 idle，22 W连续一年约192.7 kWh，40 W约350.4 kWh，差约157.7 kWh；这是数学情景，不是每台全年实耗，因为机器会睡眠/负载、版本/外围不同。可用于说明更新/OEM idle为什么重要，不能当电费承诺。

### 14.12 声学数字不可用普通线性平均

dB 是对数。两台各30 dBA同处并非60 dBA，理想不相关声源合成约33 dBA；背景32.6 dBA附近测到小差异也需能量相减/仪表不确定度。官方29 dB声明与媒体`<40 dBA`不能直接求平均。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S18](./sources-benchmarks.md#s18--servethehome-dgx-spark-review四页)

多机部署噪声要按同室声源合成实测；距离翻倍在自由场近似降6 dB，但桌面房间反射不满足理想。产品页声功率和操作员位置声压更不能互换。

## 15. 证据审计矩阵：从“看到数字”到“可进入结论”的门槛

### 15.1 规格主张

规格如 128 GB、273 GB/s、接口、TDP、PSU、官方声学声明，应引用 NVIDIA 产品/硬件文档；第三方拆机或系统枚举用于核验，不用媒体数字替代一手定义。规格表的“up to”必须保留。若 OEM 适配器 280 W，不改变 GB10官方TDP，也不说明更高性能。

进入结论所需：一手 URL、页面/文档版本、访问日期、脚注和单位。不能推断：持续应用速度、实际 wall、所有 OEM相同。

### 15.2 官方性能主张

官方博客可证明厂商在给定配方得到数字，优点是模型/精度/框架常有说明；缺点是 artifact、digest、raw log、重复/功耗可能不足。进入正文时保留“官方配方”，不称独立测量。

升级到强证据所需：public script、container digest、model hash、request files、raw outputs、statistics。不能推断：跨模型runtime排名、任意版本上限。

### 15.3 第三方媒体

STH、StorageReview、The Register、Tom's 提供 wall meter、OEM横向、跨平台和真实体验，是官方资料没有的维度。评级取决于样机披露、命令、原始数据和字段，而非媒体知名度。媒体图只有视觉柱而无 CSV，不应人工估读。

进入方向性结论所需：设备/日期、workload、指标定义。进入可排名控制所需：artifact/hash、version、commands、ISL/OSL/concurrency、repeat/raw。不能推断项随缺字段列出。

### 15.4 开源仓库与社区

llama.cpp上游表、Dandin脚本、Djangodevreng数据集和dgxarley仓库可查看命令/配置/日志，部分复现性高于媒体。作者可能只测一台、缺仪表或未经独立重复，仍需限制外推。论坛单帖适合发现bug变量，不作为永久排名。

进入强结论所需：固定commit、model hash、raw data、重复、机器/driver。缺功耗时不能谈能效；缺质量不能谈综合优劣；缺设备样本不能谈制造差异。

### 15.5 二手转述与社交言论

John Carmack相关二手报道能证明争议存在，不能证明约100 W、半性能、重启是普遍事实。[S26](./sources-benchmarks.md#s26--toms-hardware用户质疑-dgx-spark-性能) 同理，论坛“我得到X”若无命令，只用于生成假说。

进入正文时标社区/二手，不将具体数并入汇总；待复现实验填补 workload、meter、version和log。不可因为发言者资历高而跳过方法。

### 15.6 可复现推导

推导可在原始资料不完整时提供数量级，如TPOT倒数、bit到byte、权重roofline、任务能耗积分。每项写公式、单位、输入来源、假设、有效位和不能推断。推导结果不能回填为来源“实测”。

若来源输入本身是约数，结果也用约数；18 GB与18 GiB例说明不要伪精确。两层以上假设相乘时给范围而非单点。

### 15.7 复现等级与采购权重

A/A-来源可作为工程基线，但仍需本机复测；B用于量级和设计测试；C用于方向/变量；D只用于争议线索。采购评分不应按来源数量投票，十个互相转载的D不胜一个公开raw的A。相同原始数据被多篇媒体引用只算一条证据链。

安全关键、预算关键结论至少两条相对独立证据：一手规格加独立/开源测量；若不一致，保留冲突并解释测试差异，不选喜欢的一条。无法解释时结论为unknown。

## 16. 版本漂移审计：Spark 的“当前性能”需要时间轴

### 16.1 硬件未变，数字仍会大幅变化

2025年10月的preproduction样机/初版软件、2026年2月llama.cpp build、2026年6月vLLM配方、2026年7月DGX OS 7.5.0处于不同软件阶段。driver、CUDA、kernel、UEFI、EC、runtime和model artifact都可能变。[S04](./sources-benchmarks.md#s04--dgx-spark-release-notes)

因此报告应有时间轴，而不是用最新数字覆盖旧结果。旧数回答首发体验/生态成熟，最新数回答当前部署；二者差异可衡量软件改进，但只有同机同artifact A/B才能量化升级因果。

### 16.2 固件影响的不只是性能

ConnectX hot-plug/idle、UMA/OOM报告、显示预留、供电兼容和伙伴OEM同步都会改变功耗、可用内存与稳定性。release notes称OOM与内存报告改进，意味着旧工具数可能与新版本不同；不一定实际物理容量改变。

升级前后 benchmark要保存 firmware/OS全量并运行功能回归，不能只追吞吐。若新版本减少idle但影响NIC唤醒或某kernel，均需记录。生产升级还测回滚/镜像可得性。

### 16.3 runtime与模型仓库同步漂移

nightly修复sm_121 kernel可提高速度，也可能引入回归；模型仓库可能更新量化、config或tokenizer。只锁runtime不锁artifact仍无法比较。容器中依赖也可能tag不变而digest变。

每月/每release运行同一golden suite，绘制pp/tg/TTFT/p99/Wh/quality与失败；超过阈值自动标回归但不自动归因。bisect时一次改变一层：driver、runtime、artifact、参数。跨多层一次升级只能称“栈版本变化”。

### 16.4 什么叫“当前最佳”

当前最佳至少有三个版本：稳定可部署版、官方推荐容器、实验nightly最高分。它们风险/支持不同。报告三列：性能、已知问题、复现digest；不要用nightly峰值承诺稳定SLA，也不要用旧stable低分否认硬件潜力。

调优patch若未上游，附commit和维护成本。社区Marlin修复的观察可指向潜力，但进入采购基线要等可固定、可复做、质量通过的版本。[S28](./sources-benchmarks.md#s28--nvidia-forumsm121-上-nvfp4marlin-路径)

## 17. 建议建立的 Spark 标准测试卡

以下测试卡不是为了生成一个总分，而是把容量、算力、带宽、延迟、吞吐、能耗、热与稳定性分别定位。每张卡都有“问题—固定条件—输出—不能推断”，任何实现可在不改语义的情况下替换具体模型，但替换必须创建新版本，不能覆盖历史。

### 卡 A：低精度矩阵算力

**问题**：GB10 在 dense FP4/FP8/BF16 的不同 GEMM 形状下可达到多少持续算力，sparse路径是否按定义工作？

**固定条件**：开源microbenchmark固定commit、compiler/CUDA、数据类型、accumulator、dense/sparse、M/N/K形状；形状覆盖大方阵、prefill常见高M、decode常见小M；每项预热并持续至少数秒；记录clock、temperature和wall/telemetry。sparse输入需验证满足硬件结构，不能只给稀疏率名称。

**输出**：每形状TFLOP/s、相对同口径理论利用率、均值/中位/误差、功耗与clock。MAMF约207 TF FP8/101 TF BF16可作外部量级参照，但新卡必须公开命令/commit/raw，补齐其缺项。[S23](./sources-benchmarks.md#s23--the-registerstrix-halo-vs-dgx-spark-深度测试)

**不能推断**：LLM token/s、所有kernel利用率、模型质量；dense BF16与sparse FP4不可共用一个百分比分母。

### 卡 B：内存与统一内存行为

**问题**：CPU、GPU读写与并发争用下的有效带宽、延迟、可分配边界和reclaim行为是什么？

**固定条件**：顺序/随机、读/写/拷贝、不同行列stride、工作集从cache到超过cache；CPU-only、GPU-only、同时运行；固定NUMA/线程；显示/NIC状态；逐步分配到OOM/性能阶跃。记录`MemAvailable`、SwapFree、fault、allocator、DRAM counters、温度。

**输出**：GB/s随工作集/访问模式曲线；共享争用；最大成功分配、最大SLO稳定分配；reclaim/swap与p99。273 GB/s作为标称roofline而非通过线。[S05](./sources-benchmarks.md#s05--dgx-spark-porting-guide-overview)

**不能推断**：某模型token/s；microbench达到带宽不保证量化kernel达到；勉强分配不等于生产可用RAM。

### 卡 C：小型 dense 控制模型

**问题**：计算较轻、容量不受限时，Spark的prefill、decode和online固定开销怎样？

**固定条件**：选择公开7–8B dense，锁定BF16/FP8或统一GGUF；ISL 128/2048/8192/32768，OSL 32/256/1024，c1/4/16；offline与online；prefix off；固定artifact、tokenizer、runtime。

**输出**：pp/tg、TTFT/TPOT/ITL/E2E、aggregate/per-request、wall J/token、context衰减。Llama 3.1 8B媒体表可作方向参照，但因缺完整server字段不作为验收阈值。[S20](./sources-benchmarks.md#s20--storagereview-nvidia-dgx-spark-review)

**不能推断**：大模型容量、MoE、200B、训练或跨runtime固有排名。

### 卡 D：中型 dense 带宽模型

**问题**：约30–32B dense低比特在batch1 decode是否接近内存roofline，长context如何退化？

**固定条件**：同一Qwen3-32B类Q4_K_M或等质量artifact；精确file bytes；llama.cpp固定commit/build；context 0/4K/16K/32K；OSL 256/1024；c1；采DRAM counters与wall。另以同质量vLLM/TRT配方做平台最佳但不与GGUF混成runtime控制。

**输出**：实测tg、`weight_bytes×tg`等效流量、硬件counter、KV bytes、J/token。社区约10.7 tok/s/约193 GB/s推导为历史参照。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench)

**不能推断**：全文件等效流量就是实际DRAM；MoE可沿用；不同量化同质量。

### 卡 E：中型 MoE 活跃参数效应

**问题**：总参数接近30B、active约3B的MoE与dense32B在容量/速度上的分裂有多大？

**固定条件**：同模型家族尽可能统一tokenizer/质量；记录total/active、experts/top-k、artifact bytes；相同ISL/OSL/context；c1和batch sweep；profiler记录expert负载与小GEMM。

**输出**：weight residency、pp/tg、expert imbalance、context曲线、quality。Dandin Qwen3-30B-A3B约89.3 tg与dense32B约10.7只作结构示例，不作模型优劣。[S14](./sources-benchmarks.md#s14--dandinpowerllamacpp_bench)

**不能推断**：总参数大的MoE质量一定更高；active parameters准确等于流量；所有MoE同样快。

### 卡 F：120B级容量与长上下文

**问题**：单机运行约59 GB低比特120B MoE时，短/长context、c1/并发、余量和稳态如何？

**固定条件**：GPT-OSS-120B MXFP4精确GGUF/hash；llama.cpp当前固定commit；context 0/4K/8K/16K/32K，必要时更长；OSL 32用于回归、256/1024用于稳态；c1/4/16/32；记录UMA、swap、温度、wall。

**输出**：上游约2443.91 pp/58.72 tg浅层及32K约1567.08/42.76可作为可复做历史点；新卡给七次raw、热浸泡和功耗。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表)

**不能推断**：所有120B、BF16、在线服务同速；59 GB文件每token全部读取；短tg32代表长输出。

### 卡 G：vLLM NVFP4 服务配方

**问题**：`sm_121`当前稳定/推荐镜像在大MoE在线请求中的单流与服务容量？

**固定条件**：Nemotron 3 Super 120B-A12B NVFP4 resolved revision；stable与推荐nightly digest两列；KV dtype、max-seqs、memory utilization、attention、graph固定；复现58/2、1834/32、7234/32、1834/108、7234/124；再加32K/256和open-loop。

**输出**：与vLLM博客约23 tok/s decode配方核对；TTFT/TPOT/E2E、内存、load、p99、Wh和质量。[S10](./sources-benchmarks.md#s10--vllm-官方博客dgx-spark-配方)

**不能推断**：nightly永久性能、llama.cpp/TRT/SGLang排名；不同NVFP4制品相等。

### 卡 H：四runtime公平矩阵

**问题**：vLLM、SGLang、TRT-LLM、llama.cpp在“共同可行控制”和“各自最佳配方”两种定义下表现怎样？

**固定条件**：控制赛道尽可能使用相同模型语义、输入集、tokenizer、quality；若artifact不可共用，公开每个bytes与质量。客户端统一llama-benchy/自有开源runner；ISL/OSL、arrival、sampling、cache、speculative、warm-up相同。最佳赛道给每框架相同调参人时，锁digest/commit。

**输出**：offline和online分表；pp/tg/TTFT/p99/goodput/Wh/peak memory；安装/转换/engine build时间；crash/fallback。论坛数只用于检查CUDA Graph/配置敏感性，不做目标排名。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果)

**不能推断**：控制赛道等于最佳体验；最佳赛道等于纯runtime或纯硬件；质量未知时不称胜者。

### 卡 I：上下文阶梯与KV压力

**问题**：同一模型从2K到128K的prefill、decode、TTFT、内存与并发容量如何变化？

**固定条件**：至少一dense、一MoE；总cached和新增input分开；KV dtype两档；c1/5/10；prefix off；输出256；每点稳态。超过可行边界标OOM/SLO failure。

**输出**：context横轴的pp/tg/TTFT/p99/GB/J；每请求与aggregate。Djangodevreng Gemma数据的4K到25K曲线提供公开样例。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集)

**不能推断**：一个模型衰减百分比外推所有模型；KV dtype无质量影响；能加载即稳定。

### 卡 J：在线到达率与goodput

**问题**：在真实长度分布下，何种arrival rate开始排队/尾延迟失控？

**固定条件**：200或更多请求；Poisson rate阶梯、固定seed与burstiness；4000/500等基准分布加业务分布；SLO例如TTFT p99<3 s、TPOT p99<100 ms；失败/重试计入。

**输出**：rate—goodput、queue、p50/p99、aggregate、peak concurrency、failure、Wh。Office公开结果0.3 rps、p99 E2E约62.77 s是一个点，不是容量结论。[S15](./sources-benchmarks.md#s15--djangodevreng-dgx-spark-benchmarks-数据集)

**不能推断**：零失败点之外仍零失败；closed-loop cN等价同arrival；平均吞吐满足SLO。

### 卡 K：冷启动与模型切换

**问题**：桌面/开发工作中首次下载后、磁盘冷读、page-cache热读、engine build和模型切换耗时/能耗？

**固定条件**：相同SSD状态与artifact；分别定义OS reboot cold、drop-cache测试（仅在专用安全环境）、process cold、cached；记录load-to-ready、first request、resident after unload。不能在共享机器擅自清cache。

**输出**：下载外的load、engine build、first TTFT、steady；SSD read、CPU、wall Wh。社区Spark约100→56 cold/23 cached的历史观察只作变量提示。[S17](./sources-benchmarks.md#s17--framework-社区同一-gpt-oss-120b-gguf-比较-spark-与-strix-halo)

**不能推断**：缓存快等于冷启动；SSD差异等于GPU；一次加载代表常驻服务。

### 卡 L：一小时OEM热噪

**问题**：FE/ASUS/Dell/Acer/Gigabyte等在相同GB10 workload下的持续clock、温度、噪声和wall差异？

**固定条件**：同版本、模型、ambient、摆位；Equal/Prefill-heavy/Decode-heavy各阶段；至少一小时；同声级计距离/noise floor；同AC meter；随机顺序或并行隔离。

**输出**：CPU/GPU/NVMe/NIC温度时序、clock/throttle、throughput、LAeq/tonal、wall/telemetry、SSD load。StorageReview约87.7°C CPU peak等作样例，不作阈值。[S21](./sources-benchmarks.md#s21--storagereview-dell-pro-max-with-gb10-review)

**不能推断**：低温必然快/静/寿命长；telemetry等于wall；单台代表型号分布。

### 卡 M：idle与外围状态

**问题**：固件、显示、ConnectX/10GbE link、桌面/headless、睡眠如何影响空闲功耗？

**固定条件**：FE与OEM各自最新/基线版本；每状态稳定15分钟；同适配器/仪表；记录后台任务、NIC和显示。升级前后仅在可安全回滚时A/B。

**输出**：p50/范围wall W、温度、唤醒时间、网络功能；与媒体FE约22/25 W、旧37 W和Dell35–37 W方向核对。[S25](./sources-benchmarks.md#s25--toms-hardware更新后空闲功耗)

**不能推断**：一个状态全年耗电；更新单一组件因果；所有OEM达到FE数。

### 卡 N：双机网络分层

**问题**：两口物理、RDMA、NCCL和模型通信在哪层损失？

**固定条件**：link/MTU/firmware；每口与双口；message size sweep；QP sweep；RDMA读写/latency；NCCL collectives；模型TP/PP。保存拓扑、counter与日志。

**输出**：Gb/s先按bit；转换GB/s；algbw/busbw；collective latency；应用communication fraction。官方92.57+97.28为特定RDMA基线。[S07](./sources-benchmarks.md#s07--nvidia-官方双机性能测试指南开源-playbook)

**不能推断**：RDMA等于NCCL、NCCL等于token speed、单次大消息等于小collective。

### 卡 O：双机TP/PP策略图

**问题**：目标模型在何种batch/ISL/OSL/SLO出现TP/PP crossover？

**固定条件**：GPT-OSS-120B与8B dense各一；BS1/2/4/8/16/32/64/128；Equal/Prefill/Decode shapes；相同runtime/artifact/network；功耗同步。PP microbatch与stage平衡、TP collective固定记录。

**输出**：aggregate、每请求p99、TTFT/TPOT、memory、network、Wh；用等SLO最大goodput选策略。StorageReview crossover为外部核对。[S22](./sources-benchmarks.md#s22--storagereview-dgx-spark-cluster-review)

**不能推断**：一个模型策略外推另一个；BS128 aggregate说明交互；两机容量解锁可计算速度倍数。

### 卡 P：独立任务scale-out

**问题**：2/4台各跑独立副本时总任务吞吐、负载均衡、能效和故障恢复？

**固定条件**：每节点相同模型/digest；请求分片或load balancer；会话粘性与prefix cache策略；arrival按节点增加；注入单节点故障；PDU计总能耗。

**输出**：成功任务/h、goodput、p99、总Wh、恢复时间、丢失/重试。与单模型TP/PP分图。

**不能推断**：独立job近线性意味着一个模型也线性；总吞吐提高意味着单用户更快。

### 卡 Q：四机实验稳定性

**问题**：更大拓扑的kernel/EP/网络成熟度、收益与失败矩阵？

**固定条件**：先复现社区4×GX10环境或建立官方等价拓扑，固定100/200Gb路径与runtime版本；PP/TP/EP逐格；每格三次及长跑；保存crash/core/log。

**输出**：成功/失败热图、c1/c8、network、memory、Wh。社区三机PP3约16.0/77.4、四机TP4/EP4约15.6/70.7只作历史案例。[S29](./sources-benchmarks.md#s29--nvidia-forum--dgxarley4-台-asus-gx10-集群矩阵)

**不能推断**：四机永久慢；100Gb socket代表200Gb RDMA；开发版bug代表稳定版。

### 卡 R：质量—速度—能耗前沿

**问题**：BF16/FP8/NVFP4/MXFP4/GGUF量化在相同任务质量门槛下的Pareto前沿？

**固定条件**：源模型、calibration/eval、prompt、seed；质量指标至少perplexity加业务任务；性能同ISL/OSL/c1和服务；wall energy；artifact bytes/KV。每格式给实际kernel/fallback。

**输出**：质量、tg/TTFT、J/task、capacity；只标非支配配置。速度快但质量低于门槛不参加推荐。

**不能推断**：位宽名决定质量；一个eval代表全部能力；token/s高等于任务效率。

### 卡 S：agent端到端

**问题**：本地编码/研究agent完成真实任务的成功率、总时间和能耗，而非单次模型速度？

**固定条件**：版本化任务集、隔离仓库、相同工具/权限、最大轮数/预算；记录每次模型ISL/OSL、tool time、cache、失败；至少多个seed/任务。

**输出**：success、median/p95 task time、tokens、model/tool breakdown、J/success、修复质量。并附model-only卡定位。

**不能推断**：不同模型token/s直接决定agent；工具慢归GPU；一次成功代表可靠。

### 卡 T：微调可行性

**问题**：目标LoRA/QLoRA配置的最大稳定batch、训练速度、内存、能耗与质量？

**固定条件**：model/revision、dataset hash、seq length、LoRA rank/targets、precision、optimizer、gradient accumulation/checkpointing；固定step数与checkpoint；热浸泡。

**输出**：train tokens/s、step time、peak/stable UMA、loss、eval、checkpoint time/size、wall Wh、OOM边界。

**不能推断**：推理1 PFLOP等于训练；一步成功等于长训稳定；QLoRA速度可由llama.cpp tg预测。

## 18. 结果发布与同行复核模板

### 18.1 摘要必须是条件句

合格摘要示例：“在 Founders Edition、UEFI X/EC Y、driver Z、llama.cpp commit C、GPT-OSS-120B MXFP4 artifact hash H、flash attention、`--mmap 0`、context 0、pp2048/tg256、两次预热七次测量中，单请求generation中位数为X，95% bootstrap区间为[L,U]；32K为Y；墙上任务能耗为E。该结果不能外推到vLLM、其他120B制品或online p99。”

不合格摘要：“DGX Spark跑120B有60 tok/s。”它缺版本、制品、上下文、输出、模式和统计。摘要不是越短越好；至少让读者知道结论边界。

### 18.2 每张图旁的最小注释

图旁必须列model hash/revision、quant/KV、runtime digest/commit、ISL/OSL/context、mode/concurrency、warm-up/repeats/statistic、system version、功率边界。若空间不足，用run ID链接manifest；不能只把信息藏在未发布脚注。

横轴/纵轴单位写全，Gb/s与GB/s、ms与s、W与Wh、aggregate与per-request区分。柱图从零若用于绝对比较；非零轴需醒目标断轴。误差条说明是run variation、request percentile还是confidence interval，三者不同。

### 18.3 原始数据与隐私

发布raw event JSONL、summary脚本、环境manifest和hash。敏感prompt可用不可逆hash/公开等价生成器，序列号/IP/用户名脱敏。脱敏不应删除token长度、错误类别和时间。模型受许可限制时不重发权重，只给官方仓库/revision/hash。

原始数据采用只追加/内容寻址，分析修订不覆盖。给license与schema version。第三方能从raw重新生成表，才算可审计。

### 18.4 复现报告如何处理差异

复现者先确认artifact、digest、firmware和命令；报告绝对值与相对差，不只说“复现/未复现”。若差异超阈值，按系统—模型—runtime—workload—统计逐层比对；保持raw。不同OEM/版本的结果是外部有效性测试，不应假装完全复现。

原作者应欢迎失败结果，但不能在未核对环境时归因硬件。复现者也不能以未知字段断言原结果虚假。透明列出差异，设计一次只变一项的A/B。

### 18.5 排名发布规则

只有同一赛道控制项齐全、质量达门槛、统计可区分时才排序。其他写“不同实验，不可排名”。总分若必须存在，公开场景权重、归一化、缺失处理和敏感性；改变合理权重会换冠军时，应说明没有稳健总冠军。

OOM/unsupported单列，不用0进入几何平均；失败率进入goodput/任务得分。调参/engine build与部署复杂度另表，避免只奖励不可维护峰值。

## 19. 仍然缺失的关键证据

### 19.1 缺严格同制品四runtime矩阵

截至截止日，尚未找到同时固定model bytes或等质量量化、tokenizer、请求集、KV、attention、digest、调参预算并公开raw的vLLM/SGLang/TRT-LLM/llama.cpp完整矩阵。论坛结果暴露变量，但不足以给总排名。[S27](./sources-benchmarks.md#s27--nvidia-forum两台-spark-上-vllmsglangtrt-llm-设置与结果)

因此任何“最快框架”结论均需限定配方。下一步优先执行卡H，而不是继续收集不同模型柱图。

### 19.2 缺独立、标准化的OEM声学横向

官方FE有声明，媒体有主观/部分方法，StorageReview有热而非完整噪声。没有同室、同距、同版本、同workload覆盖主要OEM的声压/频谱/功耗/性能联合数据。不能给最安静OEM。

风道设计和温度可生成假说，不是声学证据。执行卡L并至少多台样本。

### 19.3 缺任务级能效开放原始时间序列

Tom's采用固定任务Wh是正确方向，但正文未给全部chart原数/CSV；STH给功率范围未与token事件同步；StorageReview telemetry边界不同。[S24](./sources-benchmarks.md#s24--toms-hardwareapple-silicongb10-与-strix-halo-的本地-ai)

当前不能给可信跨平台J/token总榜。需要相同AC meter、任务、质量、raw power/event timeline，并报告idle total/dynamic。

### 19.4 缺官方1 PFLOP完整微基准定义

产品页脚注说明sparse FP4理论，但缺公开矩阵形状、时钟、持续条件和一键复做脚本。第三方MAMF缺完整commit/命令。可以纠正单位误读，不能完成严格峰值合规审计。

厂商若发布dense/sparse FP4/FP8/BF16 shape sweep、raw与功耗，将显著减少争议。

### 19.5 缺UMA“安全可用”统一方法

官方正确指出`nvidia-smi`/`cudaMemGetInfo`局限，却没有跨runtime统一的可用内存指标。不同allocator、reclaim、swap和SLO使一个数字不可能完全通用。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

需要以稳定服务边界定义，卡B/I测memory+tail，而非再找单一命令。每个runtime发布推荐余量和OOM telemetry会有帮助。

### 19.6 缺固件前后因果分解

空闲功耗下降与ConnectX hot-plug等更新相关，但公开媒体未逐一隔离UEFI/EC/OS/driver/NIC。OEM同步不同。只能说栈更新后观察变化，不能把全部节省归单组件。[S25](./sources-benchmarks.md#s25--toms-hardware更新后空闲功耗)

专用机器上可做逐版本A/B，注意固件回滚风险；无安全回滚时不要为研究强行降级。

### 19.7 缺多机应用通信profile与总能耗

有RDMA microbench、双机TP/PP应用表、官方1/2/4指标和社区4机矩阵，但缺同一模型把verbs、NCCL、runtime通信、TTFT/TPOT和每节点wall完整串起的公开数据。

因此不能由189.85 Gb/s预测scale，也不能完善多机J/task。卡N/O/P提供补齐路径。

### 19.8 缺量化质量一致的速度比较

多数性能表不带perplexity/任务质量，NVFP4、MXFP4、FP8、GGUF结果无法判断是否同质量。低精度速度更高只证明其配方吞吐，不证明综合更优。

卡R以质量门槛和Pareto替代“位宽榜”。对代码/agent还需任务成功，不只perplexity。

### 19.9 缺长期可靠性与设备间样本

媒体通常一台样机、一小时级测试；社区也多单机。没有数周负载、灰尘/高ambient、SSD耐久、风扇、ECC/错误、同型号多台分布。不能由短测评价寿命或故障率。

企业验收需burn-in、日志与RMA数据；公开报告应避免“温度低所以寿命长”的推断。

### 19.10 缺训练的同等深度证据

本章公开证据以推理为主。官方容量定位不等于LoRA/训练吞吐；1 PFLOP inference表述也不直接给训练。训练采购必须执行卡T，不能套推理结论。

## 20. 最终审计结论

### 20.1 已确认

**[官方事实]** Spark 的核心硬件叙事可以自洽：128 GB统一内存提供大模型容量，273 GB/s形成明显带宽上限，1 PFLOP是带稀疏的FP4理论峰值，GB10 TDP与PSU额定分开。官方文档也主动承认UMA计量、适配器和容器版本等限制。[S01](./sources-benchmarks.md#s01--nvidia-dgx-spark-产品页) [S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

**[第三方/公开实测]** Spark能在指定llama.cpp/vLLM/TRT配方运行从小dense到120B/更大分片模型；batch1 decode常为数十token/s量级但随模型/量化/context大幅变化；prefill通常远高；并发提高aggregate同时恶化单请求；OEM稳态吞吐接近而热行为不同；多机TP/PP有明确crossover；软件版本和一个flag/kernel可改变结果。

**[可复现推导]** 公开数据支持“dense decode受到内存roofline约束”“RDMA带宽远低于本地内存”“TPOT与aggregate必须分开”“任务Wh需要积分”这些机制性解释。推导不等于未公开实测。

### 20.2 已证伪或不成立的简化

不能把1 PFLOP当任意精度持续算力或token/s；不能把128 GB当GPU独占可用；不能把240 W当固定功耗；不能把c128 aggregate当单用户；不能把200 Gb/s RDMA microbench当模型带宽；不能用不同模型表给runtime排名；不能由同GGUF称纯芯片；不能由MLX与Metal混写；不能认为两机必两倍或PP永胜TP。

这些错误常不是数据造假，而是省略限定。审计的工作是恢复限定，并在无法恢复时降级证据。

### 20.3 合理的产品定位

在现有证据下，Spark最鲜明的优势是单桌面大容量CUDA开发/推理池、可运行普通独显放不下的量化模型、较强prefill与NVIDIA生态；限制是273 GB/s共享LPDDR使部分batch1 dense decode不如更高带宽系统，Arm64/`sm_121`新平台依赖特定容器/kernel成熟，多机通信与成本需要按策略验证。

这不是“迷你数据中心GPU”等价物，也不是只看内存带宽的Mac/Strix替代；它是容量、生态、算力、带宽、功耗和软件成熟度的特定组合。是否值得取决于目标模型能否装下、SLO、工程栈与总成本。

### 20.4 对读者的最低决策规则

采购前只接受带exact model/revision/quant/runtime/context/concurrency的数字；本地c1看TTFT/TPOT而非aggregate；服务看open-loop goodput/p99；大模型先测稳定容量和质量；跨平台分控制/最佳赛道；多机分别测独立副本、TP与PP；能效用wall Wh/J/task；OEM用长时热噪和支持，不按1%峰值排序。

如果资料缺关键字段，答案不是猜一个数，而是“目前不能推断”，随后运行最小测试卡。这一列是本章最重要的输出：它防止理论、媒体、社区和营销在二次传播中被压成一个看似精确、实际没有共同定义的排行榜。

## 21. 指标数据字典与计算约定

为了让不同作者的 JSON/CSV 能合并，建议采用以下数据字典。名称可以映射，但语义不能悄悄改变。

### 21.1 请求级时间戳

- `client_submit_ns`：客户端准备好完整请求并开始发送的单调时钟。
- `server_receive_ns`：服务端收到可处理请求；跨机时需同步时钟，或只计算各自内部间隔。
- `queue_enter_ns`、`queue_leave_ns`：scheduler排队区间。框架不暴露时写unknown，不能把TTFT全部称prefill。
- `prefill_start_ns`、`prefill_end_ns`：实际新token prefill。prefix cache命中部分应另记`cached_prefix_tokens`。
- `first_output_ns`：第一个accepted、可交付token生成或到达客户端；server/client两份分别记录。
- `output_token_times_ns[]`：每个accepted token事件。流式chunk含多token时保存chunk并说明无法细分。
- `request_end_ns`：最后有效token及usage完成；`connection_close_ns`另列，避免keep-alive影响。

客户端TTFT=`first_output_client-client_submit`；服务端queue=`queue_leave-queue_enter`；prefill时长按内部事件；E2E=`request_end_client-client_submit`。若字段缺失，不应把`TTFT-queue`猜成prefill。TPOT常定义为从首到末输出的间隔除以`output_tokens-1`；只有一个输出token时为undefined，不填零。ITL为相邻事件差并报告分布。

### 21.2 token字段

- `requested_input_tokens`不是可靠实测字段；应记录`server_prompt_tokens`，并保存tokenizer/revision。
- `cached_prefix_tokens`与`new_prompt_tokens`分开；pp分母通常用新处理token，若含cache lookup另说明。
- `requested_output_tokens`、`accepted_output_tokens`、`draft_tokens`、`rejected_draft_tokens`、`reasoning_tokens_hidden`分别保存。
- `stop_reason`区分EOS、length、stop sequence、cancel、timeout、error。提前EOS不能按requested计数。
- 多模态另给image/video/audio token或encoder units，不能未经定义加进text tokens。

输出throughput的aggregate分母为测量窗口内所有成功accepted output tokens；窗口从第一请求提交到最后请求完成还是steady interval必须写。若排除warm-up，明确事件ID。per-request tg由该请求token间隔计算，不能用aggregate除平均并发替代。

### 21.3 工作负载字段

`mode`取offline、online_closed_loop、online_open_loop；`arrival_distribution`、rate、burstiness、seed只在open-loop适用。`configured_concurrency`与`observed_active_concurrency`分开；后者给时间序列或平均/峰值。`batch_size`若是runtime动态batch，不能用concurrency代替，需记录scheduler观测。

输入长度至少有`cached_context_before`、`new_prompt_tokens`、`context_after_prefill`，输出后还有`context_at_end`。若达到窗口发生截断，记录dropped tokens与策略。ISL缩写在不同工具可能指新输入或总序列，公开表必须展开。

请求集记录source、license、resolved version、filter、length buckets、hash。随机合成要给generator commit/seed/token分布。ShareGPT不是唯一数据集标识；采样100条还需索引或hash。

### 21.4 throughput与延迟统计

每个指标给`count`、`mean`、`median`、`std`、`p90/p95/p99`和置信区间适用项。请求分位与run间置信区间不同：p99描述请求尾部，bootstrap interval描述估计不确定性。图例必须写明。

多run汇总建议保留每轮结果，再以run中位数作为主要硬件比较；在线尾延迟可合并事件但需检查每轮负载相同。样本太少时不发布p99或标最大值近似。失败请求不进入token速率分子，但进入failure rate、goodput和任务完成时间。

`goodput`需写SLO条件，例如同时满足TTFT<3 s、TPOT<100 ms且成功完成的requests/s。不同SLO的goodput不可比较。若只约束平均值，不称SLO goodput。

### 21.5 内存字段

记录物理总量、`MemAvailable`、SwapTotal/Free、模型文件bytes、进程RSS/PSS、runtime allocator、KV allocated/used、workspace、page faults、OOM/reclaim。由于UMA与官方限制，不设名为`gpu_vram_used`的权威字段；若采`nvidia-smi`，标unsupported telemetry并保留原数。[S03](./sources-benchmarks.md#s03--dgx-spark-known-issues)

`peak_memory`需注明来源/采样周期；低频采样会漏峰值。server启动、模型loaded、warm KV、peak workload、结束分别打点。可用容量结果是`max_loaded`、`max_stable_under_slo`、`oom_boundary`三类，不能合并。

### 21.6 功率、能量与热字段

`power_boundary`取AC_wall、system_dc、soc、gpu_domain、unknown；PSU rating单独为规格，不放测量列。原始功率含timestamp、W、仪表；能量由梯形或仪表累计积分，并保存算法。`idle_baseline_w`给测试前/后、状态与窗口；total和dynamic energy都发布。

能效分母明确new input、accepted output、successful request或successful task。模型load/warm是否包含用`energy_scope`标cold_job、warm_request、steady_service。跨平台只在同scope/quality比较。

温度每传感器保存名称、值、采样；不同OEM同名未必同位置。ambient独立仪表。clock、fan、throttle flags与温度对齐。声学保存LAeq、LAFmax、距离、方位、noise floor、房间和workload，不能只写“安静”。

### 21.7 网络与多机字段

每节点/rank列出NIC、firmware、link、MTU、RDMA/TCP、IP/port脱敏标识、PCIe拓扑。microbench保存direction、message bytes、QP、iterations、one/two links；单位原始Gb/s，另列GB/s换算。

NCCL保存version、algorithm/protocol、channels、collective、ranks、message、algbw、busbw、latency。模型保存TP/PP/EP degree、pipeline stages/microbatch、expert placement、每rank memory、通信时间。应用speedup必须以同模型单机可行基线；单机OOM写capacity unlock。

总能量为各节点同步积分之和，交换机是否纳入标scope。节点失败、重连、重启、重试均有事件，不能只保存最终成功吞吐。

### 21.8 质量与任务字段

量化比较记录eval名称/version、样本hash、prompt/template、metric、confidence；perplexity还需tokenizer。agent任务记录success rubric、grader、人审盲法、tool versions、最大预算。速度表中的quality unknown不能自动视为相等。

任务级`time_to_success`包括必要模型与工具；`energy_per_success`把失败尝试能量计入总分母。若不同模型成功率不同，J/token不能替代J/success。

## 22. 发布前审稿问卷

作者在发布任何“Spark更快/更慢”结论前，应逐项回答。任一关键项为否，结论需降级或补“不能推断”。

### 22.1 研究问题

1. 比较的是硬件控制、完整平台最佳、runtime、量化、OEM、版本还是多机策略？是否一次只归因一个层级？
2. 用户场景是c1交互、在线服务、批处理、长上下文、训练或agent？主指标是否匹配，而非选择最高token/s？
3. 测试矩阵是否在看结果前定义？有没有省略失败、OOM或不利模型？

### 22.2 环境与制品

4. 是否给OEM、OS、kernel、driver、CUDA、UEFI、EC、NIC/SSD和显示/功率状态？
5. 是否给model resolved commit、artifact hashes/bytes、tokenizer、chat template、quant与KV dtype？
6. runtime是commit或container digest，而非只有`latest/nightly`？实际attention/kernel/graph dispatch是否从日志验证？
7. server命令、环境变量、build flags、内存/调度/并行参数是否公开并脱敏？

### 22.3 工作负载与指标

8. 是否分pp、tg、TTFT、TPOT/ITL、E2E？aggregate与per-request是否分开？
9. ISL是新增还是总context？OSL是requested还是actual accepted？EOS/stop/失败如何处理？
10. offline、closed-loop、open-loop是否标明？arrival、concurrency、batch、prefix/speculative是否记录？
11. 客户端用server exact usage/tokenizer而非chunk/字符估计？多模态token口径是否单列？

### 22.4 统计与稳定性

12. 是否预热、重复并保存所有run？主要统计和error/置信区间是否定义？
13. 是否报告p95/p99与failure，而非仅平均/最好一次？样本量足以支撑分位吗？
14. 是否做热稳态并记录ambient、clock、temperature/throttle？版本A/B顺序是否随机/交叉？
15. 小差距是否超过测量变异和实际意义阈值？否则是否写不可区分？

### 22.5 能耗、网络与质量

16. 功率是PSU/TDP/telemetry/wall哪一种？是否积分为同scope Wh/J，而非混用W？
17. 多机是否分link、RDMA、NCCL、runtime与应用？TP/PP/EP/独立副本是否分开？
18. 量化/框架比较是否质量达相同门槛？若未测，是否明确“质量影响未知”？

### 22.6 透明度与表述

19. raw events、manifest、分析脚本能否生成图？缺失字段是否保留unknown而非猜测？
20. 每个表是否有“不能推断”？标题是否为条件句而非平台永久排名？
21. 样机/赞助/调参协助是否披露？来源转载是否识别为同一证据链？
22. 是否区分官方事实、第三方测量、社区观察、可复现推导？推导有没有冒充实测？

问卷不是追求不可能的完美。探索性帖子可以缺功耗或质量，但应缩小结论；采购白皮书和“冠军”主张则需要更高门槛。透明的unknown比精致但不可追溯的排行榜更有用。

## 23. 一页式复现实验交接单

如果只能给下一位工程师一页信息，至少包含：

```text
目标问题：
主结论候选与反例：
机器/OEM/固件/OS/driver/CUDA：
模型repo@commit、文件hash/bytes、tokenizer：
量化、KV、attention/kernel：
runtime commit或image digest、完整command：
ISL(new)/cached context/OSL(actual)、mode、arrival/concurrency：
prefix/speculative/sampling/seed：
warm-up、重复、主要统计、失败规则：
wall meter/telemetry/ambient/soak：
raw目录、schema、分析commit：
直接观察：
可复现推导及公式：
不能推断：
下一项只改一个变量的实验：
```

这张交接单能阻止最常见的信息丢失：几个月后团队知道某次得到“58 tok/s”，却不知道是哪个artifact、32还是256输出、浅层还是32K、旧build还是新build。性能工程的资产不是一个峰值，而是可复做的实验链。

## 24. 面向正文编辑的引用纪律

本章数字进入最终文章时，建议每段只承担一种证据功能。规格段引用官方文档并保留“最高、理论、稀疏、统一内存”等限定；实测段注明作者、时间、样机和配方；机制解释标为推导；论坛内容标社区观察。不要把四类证据揉成一句“官方和实测证明”，否则读者无法知道哪部分可独立核验。

引用速度数字时至少在同一句或紧邻表头给出模型、精度、框架、输入/输出、并发。若篇幅不足，宁可删掉小数和次要模型，也不要删条件。诸如“GPT-OSS-120B 约58.72 tok/s”应写成“llama.cpp build 7941、59.02 GiB MXFP4 GGUF、浅上下文、tg32离线测试约58.72 tok/s；32K约42.76”，并立即说明不是在线p99或所有120B。[S13](./sources-benchmarks.md#s13--llamacpp-仓库中的当前-dgx-spark-原始表)

同一表若包含官方、媒体和社区数据，应新增“证据属性”和“环境完整度”，不能只在脚注笼统免责声明。不同来源不满足共同控制时用分组表或案例框，不计算平均、几何平均和冠军。小数保留原值用于追溯，叙述使用“约”；只有公开重复/误差时讨论微小差距。

标题不宜写“DGX Spark真实算力只有多少”或“击败某平台”。更准确的标题是“指定模型、runtime与上下文下的实测范围”“1 PFLOP sparse FP4与应用吞吐为何不同”“双机TP/PP的batch crossover”。条件化标题不是回避判断，而是让判断可证伪。

当来源互相冲突，先列环境差异，不选新或高的一项自动覆盖。例如早期idle 40–45 W与更新后22–25 W共同构成版本证据；早期Ollama与后续llama.cpp不是同一配方；TCP约96 Gb/s与RDMA约189.85 Gb/s不是同协议。只有同机同配置A/B，才可把差异主要归于单项更新。

编辑还应避免“可运行”和“可用”互换。可加载模型是容量事实；能生成一段是功能事实；在目标context、并发、p99、质量和一小时稳态下通过才是服务可用。官方200B/405B陈述应放容量能力框，不与8B c128吞吐同榜。

最后，任何结论都应保留更新时间。Spark的软件栈在2025至2026明显演进，文章发布数月后，runtime、驱动和模型制品会改变。建议表格提供“测试日期、不可变版本、当前是否复核”三列；没有重新跑的数据仍可作历史，不称当前最佳。读者据此知道应复用结论还是复用实验方法。
