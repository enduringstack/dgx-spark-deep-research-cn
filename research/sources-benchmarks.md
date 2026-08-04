# DGX Spark 第三方基准与实测方法：来源审计台账

> 截止日期：2026-08-04。访问日期若无特别说明，均为 2026-08-04。
>
> 本台账只回答“这个来源能支持什么、还缺什么”，不把媒体榜单或厂商图表直接升级为普遍结论。正文引用采用 `Sxx` 编号。

## 评级规则

- **环境完整度 A**：能定位设备、模型精确制品或 revision、量化、运行时/镜像、核心命令、输入输出长度、并发、重复次数中的绝大部分；**B**：能复做主要路径，但仍缺一至两个会显著改变结果的字段；**C**：只有部分配置或图表，适合做方向性证据；**D**：主要是体验、转述或营销摘要。
- **可复现性 A**：公开原始输出/脚本且固定版本，第三方有较高概率得到同量级结果；**B**：方法清楚但存在可变镜像标签、未公开输入集、缺少原始日志等问题；**C**：只能复现测试类别，不能核验原数；**D**：无法独立复现。
- **来源属性**：官方事实只能证明规格、官方支持路径或厂商在给定配方下的结果；第三方测量不自动等于独立、无赞助或跨版本永恒有效；社区观察用于发现变量和失败模式；可复现推导必须公开公式与假设。

## 一、NVIDIA 官方规格、软件状态与官方配方

### S01 — NVIDIA DGX Spark 产品页

- URL: https://www.nvidia.com/en-us/products/workstations/dgx-spark/
- 来源属性：厂商一手规格与营销表述。
- 环境完整度：B（硬件规格完整，性能宣称的工作负载定义不完整）。
- 可复现性：C（规格可核验；“最多 1 PFLOP”“可运行 200B”等不是可直接复做的应用基准）。
- 支持的主张：GB10；20 核 Arm CPU；128 GB LPDDR5x 统一内存；256-bit；273 GB/s；ConnectX-7 200 Gb/s；10 GbE；GB10 TDP 140 W；240 W 电源；Founders Edition 尺寸和重量；最高 1 PFLOP FP4；官方噪声声明中运行声功率/声压与空闲声功率/声压。
- 关键限定：页面脚注将峰值定位为带稀疏性的理论 FP4 运算；240 W 是随附电源额定能力而非每次推理的墙上功耗；200B 是容量/软件配方能力陈述，不是流畅度保证。
- 缺失字段：1 PFLOP 对应的具体矩阵形状、时钟、稀疏结构、可持续时间、数据搬运；“运行 200B”所用模型、量化、上下文、输出速率和内存余量；噪声测试的完整工况与测距需结合产品声明文件。

### S02 — DGX Spark Hardware Overview

- URL: https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 来源属性：官方硬件文档。
- 环境完整度：A（规格），D（应用性能）。
- 可复现性：A（枚举硬件），D（不含性能实验）。
- 支持的主张：128 GB coherent unified system memory、273 GB/s；环境建议 5–30°C；单机官方定位到 200B、双机到 405B；接口与系统组成。
- 缺失字段：用户态真正可分配内存、不同 BIOS/显示预留、系统负载、模型制品和吞吐。

### S03 — DGX Spark Known Issues

- URL: https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 来源属性：官方已知问题，页面 2026-08-03 更新。
- 环境完整度：A。
- 可复现性：A（问题和规避方式可检查）。
- 支持的主张：应使用随附电源适配器，其他适配器可能降性能、阻止启动或导致关机；iGPU 上 `nvidia-smi` 的显存使用量不受支持；统一内存由 CPU、GPU 和其他设备共享；`cudaMemGetInfo` 会受 swap/reclaim 影响，不能单独代表可分配容量；官方建议结合 `/proc/meminfo` 的 `MemAvailable` 与 `SwapFree`；最新优化通常先进入 NGC 容器。
- 缺失字段：不同工作负载下“安全余量”的统一数值；伙伴 OEM 的固件同步时间；回收、swap 对延迟尾部的定量影响。

### S04 — DGX Spark Release Notes

- URL: https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 来源属性：官方版本台账。
- 环境完整度：A。
- 可复现性：A。
- 支持的主张：截至 2026 年 7 月的 DGX OS 7.5.0、580.159.03 驱动、CUDA 13.0.2、Linux 6.17、UEFI 1.110.13、EC 3.5.8 等版本组合；显示内存预留默认 2 GB、可设 4 GB；OOM 与 UMA 内存报告曾持续改进；OEM 发布节奏可能不同。
- 缺失字段：每项固件/驱动变化对指定模型吞吐、温度与空闲功耗的独立影响。

### S05 — DGX Spark Porting Guide: Overview

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/overview.html
- 来源属性：官方移植文档。
- 环境完整度：A（架构），C（性能）。
- 可复现性：A（架构事实）。
- 支持的主张：CPU 与 iGPU 共享 128 GB 动态 UMA；缓存和内存系统概况；256-bit、273 GB/s。
- 缺失字段：应用可见有效带宽、不同访问模式、页迁移/分配器开销和持续功耗。

### S06 — NVIDIA：DGX Spark 上的生成式 AI 性能

- URL: https://developer.nvidia.com/blog/?p=107650
- 来源属性：厂商性能博客。
- 环境完整度：B。
- 可复现性：B-（给出模型、精度、框架和 ISL/OSL/BS，但镜像 digest、完整命令和原始日志不足）。
- 支持的主张：在官方配方、输入 2048、输出 128、batch 1 下，Qwen3 14B NVFP4/TRT-LLM 为 5928.95 prompt tok/s 与 22.71 generation tok/s；GPT-OSS-20B MXFP4/llama.cpp 为 3670.42 与 82.74；GPT-OSS-120B MXFP4/llama.cpp 为 1725.47 与 55.37；Llama 3.1 8B NVFP4/TRT-LLM 为 10256.9 与 38.65；双机 Qwen3 235B NVFP4/TRT-LLM 为 23477.03 与 11.73。
- 不能支持：这些行不能用来给 TRT-LLM 与 llama.cpp 排名，因为模型、架构、精度和单/双机均不同；多模态一行的 token 口径也不能与纯文本直接等同。
- 缺失字段：精确模型 revision、请求文本、tokenizer revision、镜像 digest、warm-up、重复次数、尾延迟、功耗与质量。

### S07 — NVIDIA 官方双机性能测试指南（开源 playbook）

- 页面 URL: https://github.com/NVIDIA/dgx-spark-playbooks/blob/main/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- Raw URL: https://raw.githubusercontent.com/NVIDIA/dgx-spark-playbooks/main/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- 来源属性：官方公开命令/运维配方。
- 环境完整度：A-。
- 可复现性：B+（命令充分，但 `latest`、release tag 而非镜像 digest/commit 会漂移）。
- 支持的主张：TRT-LLM `release:1.2.0rc6`、vLLM `25.12-py3`、SGLang `latest-cu130` 和 llama.cpp native build 的离线/在线命令；GPT-OSS-20B、ISL 128、OSL 128、单请求示例；在线路径包含 HTTP、scheduler 和 KV cache，不能与离线 harness 混算；llama.cpp 使用 `GGML_CUDA_CUB_3DOT2=on`、commit 标记 `121a`、`--mmap 0`；双链路 `ib_write_bw` 示例得到 92.57 与 97.28 Gb/s，合计约 189.85 Gb/s。
- 不能支持：189.85 Gb/s 只是指定消息尺寸、MTU、QP 的原始 RDMA 写带宽，不是 NCCL、TP all-reduce 或模型端到端带宽；SGLang 的 `latest` 无法固定历史结果。
- 缺失字段：所有容器 digest、完整原始输出、重复次数、温度、墙上功耗、相同制品在四个 runtime 的同口径结果。

### S08 — NVIDIA：Scaling Autonomous AI Agents and Workloads with DGX Spark

- URL: https://developer.nvidia.com/blog/scaling-autonomous-ai-agents-and-workloads-with-nvidia-dgx-spark/
- 来源属性：厂商性能博客。
- 环境完整度：B。
- 可复现性：B-。
- 支持的主张：在 128K input/1K output、BS1 的官方配方中，Nemotron 3 Super 120B NVFP4/TRT-LLM 报告 99 s 端到端、44 s prefill、2855 prompt tok/s、18 generation tok/s；Qwen3.5 35B-A3B FP8/vLLM 为 73 s、41 s、3080、35.75；Qwen3 Coder Next 80B FP8/vLLM 为 89 s、54 s、2390、28.95。Qwen3 Coder Next、32K/1K 从并发 1 到 4 时总 output throughput 增长，但单请求响应恶化。Llama 3.3 70B NVFP4/TRT-LLM 从 1/2/4 台的 TTFT 为约 33.415/21.384/15.552 s，TPOT 为 269/133/72 ms。
- 支持的限定：官方也明确推理的细粒度跨节点通信不一定线性；相互独立的任务更容易近线性扩展。
- 缺失字段：模型 revision、量化产物 hash、网络拓扑细节、NCCL 指标、完整请求集、功耗与统计分布。

### S09 — NVIDIA：NVFP4 格式说明

- URL: https://developer.nvidia.com/blog/introducing-nvfp4-for-efficient-and-accurate-low-precision-inference/
- 来源属性：厂商格式说明。
- 环境完整度：A（格式），C（具体模型质量）。
- 可复现性：A（格式定义），B（质量例子）。
- 支持的主张：NVFP4 使用 4-bit 数值，按 16 个值一组配 E4M3 scale，并有 tensor 级 FP32 scale；MXFP4 常按 32 值分组；实际存储、带宽与误差不能简单等于“参数数 × 0.5 byte”。
- 缺失字段：每个 Spark 模型导出管线的实际 metadata 开销、质量回归、kernel 覆盖与运行时兼容矩阵。

### S10 — vLLM 官方博客：DGX Spark 配方

- URL: https://vllm.ai/blog/2026-06-01-vllm-dgx-spark
- 来源属性：运行时项目官方博客，而非 NVIDIA 独立硬件测试。
- 环境完整度：A-。
- 可复现性：B+（输入/输出、模型、镜像家族和重复方式清楚；使用 nightly，未固定 digest）。
- 支持的主张：需要面向 `sm_121` 的构建；统一内存由系统、权重、KV cache 和工作区共同占用，应留余量并限制 `max-num-seqs`；单机更适合本地、小批量；Nemotron 3 Super 120B-A12B NVFP4 在该配方中，约 1834/32 tokens 时 TTFT 1.12 s、prefill 1636 tok/s、decode 23.7 tok/s，7234/124 时 TTFT 3.84 s、prefill 1884、decode 22.9；数字是一次 warm-up 后三次中位数，usage token 计数而非 SSE chunk 数。
- 不能支持：不能将 nightly 上的配方数字视为 vLLM 或硬件永久上限；不能与不同模型/量化的 llama.cpp 数字直接排名。
- 缺失字段：镜像 digest、server 参数全量导出、功耗、温度、长时间尾延迟和跨版本回归。

### S11 — RAPIDS on DGX Spark FAQ

- URL: https://docs.nvidia.com/spark-rapids/user-guide/26.04/faq.html
- 来源属性：NVIDIA 官方应用文档。
- 环境完整度：A（该应用）。
- 可复现性：A。
- 支持的主张：在 Spark RAPIDS 的统一内存场景中，文档建议约 0.4 的 GPU 分配比例，以免 CPU 被饿死，证明“全部内存都给 GPU”并非通用安全策略。
- 不能支持：0.4 不是 LLM 推理的普适最优值。
- 缺失字段：LLM runtime 的对应最优余量。

## 二、透明开源基准与原始日志

### S12 — llama.cpp 官方 DGX Spark benchmark discussion

- URL: https://github.com/ggml-org/llama.cpp/discussions/16578
- 来源属性：上游开源项目维护者/社区基准讨论。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：公开 Spark 的 llama.cpp 构建、命令、模型文件、上下文深度、batch/ubatch、flash attention 与 `--mmap 0`；结果会随 2025-10 到 2026-02 的 build 显著变化；同机同制品下可拆分 `pp` 与 `tg`。
- 缺失字段：墙上功耗、温度、模型下载 hash、每次原始采样和误差条；社区机器个体状态。

### S13 — llama.cpp 仓库中的当前 DGX Spark 原始表

- 页面 URL: https://github.com/ggml-org/llama.cpp/blob/master/benches/dgx-spark/dgx-spark.md
- Raw URL: https://raw.githubusercontent.com/ggml-org/llama.cpp/master/benches/dgx-spark/dgx-spark.md
- 来源属性：上游仓库基准记录。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：Ubuntu kernel 6.11.0-1016、driver 580.95.05、CUDA 13.0、llama.cpp commit `11fb327bf`/build 7941；`-fa 1 -ub 2048 -ngl 99 --mmap 0` 等命令；GPT-OSS-20B MXFP4、GPT-OSS-120B MXFP4、Qwen3-Coder-30B-A3B Q8_0、Qwen2.5-Coder-7B Q8_0、Gemma 3 4B Q4 等的 pp/tg 与深上下文表；batched benchmark 的 aggregate throughput。
- 不能支持：batched 表中的 262 tok/s 等不是每个用户的速率；只代表 llama.cpp/GGUF/MXFP4 等指定路径；不能推出 TRT-LLM/vLLM 排名。
- 缺失字段：功耗、质量、长时间稳态、在线调度尾延迟和 HTTP 开销。

### S14 — DandinPower/llama.cpp_bench

- URL: https://github.com/DandinPower/llama.cpp_bench
- 来源属性：社区公开脚本与报告。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：精确列出 Qwen/Ministral GGUF Q4_K_M 文件、测试脚本、`ngl=99`、flash attention、`--mmap 0`、batch/ubatch、深度 512/2048、重复次数；Qwen3-32B dense 约 762 pp512 tok/s、10.7 decode tok/s，而 Qwen3-30B-A3B MoE 为约 2541 与 89.3；由约 18 GB 权重和 10.7 tok/s 可作约 193 GB/s 的一阶隐含读带宽推导。
- 不能支持：273/18 的理想 roofline 不是保证；MoE 不能用全文件体积除带宽估算单 token；量化 scales、KV、激活、缓存命中会改变流量。
- 缺失字段：机器固件/驱动完整清单、功耗、温度、质量、文件 cryptographic hash。

### S15 — Djangodevreng DGX Spark Benchmarks 数据集

- Hugging Face: https://huggingface.co/datasets/Djangodevreng/dgx-spark-benchmarks
- GitHub: https://github.com/djangodevreng/dgx-spark-benchmarks
- 来源属性：社区可下载结构化结果与日志。
- 环境完整度：A-。
- 可复现性：A-。
- 支持的主张：截至 2026-06-23，约 161 rows、17 models；原始 stdout/config；固定 seed 42、三次运行取均值，声称 run-to-run 约 2%；示例 Gemma 4 26B-A4B NVFP4 使用 vLLM `v0.23.0-aarch64-cu129-ubuntu2404`、KV FP8、prefix cache off、async on、GPU util 0.85；固定并发的 4K/8K/16K/25K 上下文，以及 Poisson open-loop Office workload 可检查 TTFT/TPOT/E2E 尾部。
- 不能支持：161 行不代表所有组合；没有能耗/环境温度；容器使用 tag 而非 digest；`bench-spark` runner 当时尚未完全公开，不能给 A+。
- 缺失字段：所有模型文件 hash、server 启动命令统一快照、墙功耗、失败重试语义、独立复核。

### S16 — llama-benchy 通用 benchmark harness

- GitHub: https://github.com/eugr/llama-benchy
- NVIDIA 论坛说明: https://forums.developer.nvidia.com/t/new-tool-llama-benchy-llama-bench-style-benchmarking-for-any-llm-backend-vllm-sglang-llama-cpp-etc/356698
- 来源属性：开源测试工具与作者说明。
- 环境完整度：A（工具），B（论坛样例）。
- 可复现性：A-。
- 支持的主张：同一 harness 可对 OpenAI-compatible runtime 记录 pp、tg、上下文深度、并发和 JSON；适合降低客户端口径差异。
- 不能支持：同一客户端不自动消除服务器量化、KV dtype、tokenizer、scheduler、attention backend 与 chat template 差异。
- 缺失字段：每个后端都需要额外的 server manifest 和版本锁定。

### S17 — Framework 社区：同一 GPT-OSS-120B GGUF 比较 Spark 与 Strix Halo

- URL: https://community.frame.work/t/dgx-spark-vs-strix-halo-initial-impressions/77055
- 来源属性：社区实测，命令和表格公开。
- 环境完整度：A-。
- 可复现性：B+。
- 支持的主张：同一个 59.02 GiB GPT-OSS-120B MXFP4 GGUF 与相近 llama.cpp harness 下，Spark 初始 CUDA 配置、加入 `--mmap 0` 后，以及 Strix ROCm/Vulkan 后端的 pp/tg 可比较；仅一个 mmap 参数就可改变加载与 steady result；Spark 后续上游 build 又继续提升，软件版本会改变早期“胜负”。
- 不能支持：不是纯芯片比较，因为 OS、后端和构建不同；冷加载还混入 SSD/page cache；不代表 vLLM/MLX/TRT-LLM。
- 缺失字段：完整驱动与固件、功耗、温度、重复统计和文件 hash。

## 三、媒体实测、OEM 与跨平台资料

### S18 — ServeTheHome DGX Spark Review（四页）

- URLs:
  - https://www.servethehome.com/nvidia-dgx-spark-review-the-gb10-machine-is-so-freaking-cool/
  - https://www.servethehome.com/nvidia-dgx-spark-review-the-gb10-machine-is-so-freaking-cool/2/
  - https://www.servethehome.com/nvidia-dgx-spark-review-the-gb10-machine-is-so-freaking-cool/3/
  - https://www.servethehome.com/nvidia-dgx-spark-review-the-gb10-machine-is-so-freaking-cool/4/
- 来源属性：第三方媒体；NVIDIA 提供的 preproduction sample，2025-10-14。
- 环境完整度：C+。
- 可复现性：C。
- 支持的主张：初版软件下 idle wall power 约 40–45 W、CPU-only 约 120–130 W、CPU+GPU combined stress 略低于 200 W、LLM 常见约 60–90 W wall；主观/仪表观察为安静、约 1–1.5 m 不到 40 dBA；早期 `iperf3` 双口 aggregate 约 96 Gb/s；Ollama 开箱体验有 GPT-OSS-20B 约 49 tok/s、GPT-OSS-120B 约 14.48、Qwen3-32B 约 9–10 的记录；统一内存容量明显优于普通显卡，而带宽是主要约束。
- 不能支持：Ollama 数字缺精确 artifact、prompt、context、version，不能入跨机排名；preproduction 和早期软件不能代表 2026 固件；`iperf3` 不等于 RDMA/NCCL；“不到 40 dBA”不能替代标准声学声明。
- 缺失字段：墙功耗仪表型号/采样率、声级计完整设置、环境温度、模型 hash、重复次数、原始日志、赞助/样机条件之外的采购独立性。

### S19 — ServeTheHome ASUS Ascent GX10 Review

- URL: https://www.servethehome.com/asus-ascent-gx10-review-a-new-nvidia-gb10-solution/
- 来源属性：第三方媒体，2026-01-04。
- 环境完整度：B（硬件），D（性能）。
- 可复现性：C。
- 支持的主张：ASUS 与 DGX Spark 同属 GB10/128 GB 平台；机壳、开孔、气流路径与电源适配器存在 OEM 差别，说明“同芯片”等于“同整机”的假设不成立。
- 不能支持：页面没有同口径性能与稳态热数据，不能据外观/风道直接推断更快或更凉。
- 缺失字段：热浸泡、噪声、墙功耗、同版本同模型吞吐。

### S20 — StorageReview NVIDIA DGX Spark Review

- URL: https://www.storagereview.com/review/nvidia-dgx-spark-review-the-ai-appliance-bringing-datacenter-capabilities-to-desktops
- 来源属性：第三方媒体实测。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：vLLM online serving 的并发曲线；Qwen3-Coder-30B-A3B BF16 从 c1 27.8 output tok/s 到 c64 aggregate 166.2，FP8 从 46.5 到 482.6；Llama 3.1 8B BF16/FP8/FP4 在 c1 为 13.6/23.2/34.1，c128 aggregate 为 408.6/752.8/924.1；GPT-OSS-20B NVFP4 c1 39.7、c128 611.7；GPT-OSS-120B NVFP4 c1 31.4、c64 162.7。文章明确多并发是跨请求 aggregate output throughput。
- 不能支持：c128 的 924.1 不是单会话 924.1；不同模型、量化不能横排；文章正文不足以复做精确服务端配置。
- 缺失字段：vLLM image/commit、model revision/hash、ISL/OSL、请求数据、arrival model、warm-up、失败率、尾延迟、功耗。

### S21 — StorageReview Dell Pro Max with GB10 Review

- URL: https://www.storagereview.com/review/dell-pro-max-with-gb10-review
- 来源属性：第三方媒体 OEM 横向与热测试，2026-03-03。
- 环境完整度：B。
- 可复现性：C+。
- 支持的主张：约一小时 Equal/Prefill-heavy/Decode-heavy 阶段；Dell CPU prefill 峰值约 87.7°C、持续 decode 约 80–83°C，GPU 峰值约 80°C、decode 约 68–71°C，NVMe 峰值约 63–64°C，NIC 在 70°C 左右；GPU telemetry 峰值约 70 W，Founders Edition ceiling 约 74 W；文中称没有明显 throttling；Acer/Gigabyte/Dell/FE/ASUS 在 AI 吞吐上大体接近，但热曲线有差别；Dell 配 280 W 适配器并使用不同 SSD。
- 不能支持：GPU telemetry 不是墙功耗、不是 GB10 140 W TDP、也不是 PSU 额定值；单轮样机不能给 OEM 永久排名；吞吐差距可能落在桌面系统运行波动内。
- 缺失字段：声压、环境温度/湿度、热电偶校准、完整 runtime 版本、模型 hash、所有原始时序、是否 vendor-provided。

### S22 — StorageReview DGX Spark Cluster Review

- URL: https://www.storagereview.com/review/nvidia-dgx-spark-cluster-review-distributed-inference-on-dell-gigabyte-and-hp
- 来源属性：第三方媒体双机分布式实测，2026-05-11。
- 环境完整度：B+。
- 可复现性：B-。
- 支持的主张：直接 200 Gb fabric 上比较 TP=2 与 PP=2；GPT-OSS-120B 在 batch 128 Equal 中 TP 252.01、PP 554.69 aggregate tok/s，在 BS1 则 TP 39.55、PP 28.79；prefill-heavy BS128 PP 310.63、TP 164.99；Llama 3.1 8B BF16 的 crossover 随 batch/workload 变化；TP 每层多次 all-reduce，PP 每 token 主要传 activation 但有 pipeline bubble；OEM pair 间差别小于并行策略差别。
- 不能支持：PP 永远优于 TP 或反之；BS128 aggregate 不是每用户；原始 RDMA 带宽不能直接预测这些值。
- 缺失字段：精确 runtime/image、模型 revision、输入输出长度、请求数据、NCCL 拓扑 dump、功耗、重复误差。

### S23 — The Register：Strix Halo vs DGX Spark 深度测试

- URL: https://www.theregister.com/on-prem/2025/12/25/tested-amds-strix-halo-vs-nvidias-dgx-spark/2098514
- 来源属性：第三方媒体技术测试。
- 环境完整度：B。
- 可复现性：C+。
- 支持的主张：正确区分官方 1 PFLOP sparse FP4 与推导的 dense FP4/FP8/BF16；MAMF 得到约 207 TFLOP/s FP8、101 TFLOP/s BF16，并按理论 dense 250/125 计算约 83%/81%；llama.cpp 单 batch 中 Spark 的 prefill 优势通常大于 decode，Strix 某些 Vulkan decode 可领先；vLLM BF16 Qwen3-30B-A3B 的结果与 llama.cpp 结论可不同，说明 runtime 也是测试对象。
- 不能支持：MAMF 缺 commit/完整命令，不能当成最终微基准；图表未在正文逐项给出原数；系统 OS/后端不同，不能只归因于芯片。
- 缺失字段：原始 CSV、每次运行、功耗积分、驱动/固件全量、MAMF build、模型 hashes。

### S24 — Tom's Hardware：Apple Silicon、GB10 与 Strix Halo 的本地 AI

- URLs:
  - https://www.tomshardware.com/desktops/exploring-apple-silicons-local-ai-performance-with-the-mac-studio-and-m4-max-m4-max-beats-gb10-and-strix-halo-in-decode-throughput-but-memory-bandwidth-isnt-everything/2
  - https://www.tomshardware.com/desktops/exploring-apple-silicons-local-ai-performance-with-the-mac-studio-and-m4-max-m4-max-beats-gb10-and-strix-halo-in-decode-throughput-but-memory-bandwidth-isnt-everything/3
- 来源属性：第三方媒体跨平台测试，2026。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：用 llama.cpp/llama-benchy 比较 Qwen3.6-35B-A3B、Gemma 4 12B、GPT-OSS-120B 时，M4 Max 在部分 decode 领先 GB10，而 GB10 在 prefill、尤其长上下文可领先；能效实验采用 GPT-OSS-120B、约 pp2048 at context 32768 + output 1024，以任务 Wh 而非仅 W 比较；噪声记录给出 32.6 dBA noise floor、18 inch 测距。
- 不能支持：正文缺少所有 chart 原数、精确 GGUF hash/build/命令；方向性结论不能变成每个模型的永久排名；文章将 Metal 与 MLX 概念混写时不能用来证明二者相同。
- 缺失字段：原始 CSV、墙功耗仪表与采样、环境温度、风扇模式、完整 artifact 与重复误差。

### S25 — Tom's Hardware：更新后空闲功耗

- URL: https://www.tomshardware.com/tech-industry/artificial-intelligence/nvidia-dgx-spark-update-cuts-idle-power-by-32-percent-or-more-hot-plug-detection-on-connectx-nic-makes-for-a-more-efficient-ai-workstation
- 来源属性：第三方媒体版本前后测量。
- 环境完整度：B-。
- 可复现性：C。
- 支持的主张：Founders Edition 在一次更新前后，连接显示器的墙上 idle 约从 37 W 降到 25 W，headless 约 22 W；文章将节省与 ConnectX hot-plug detection 联系；Dell 样机在其条件下仍约 35–37 W。说明空闲功耗强依赖固件、NIC 状态、显示和 OEM。
- 不能支持：不能把 22 W 当所有 Spark 的固定空闲值，也不能仅凭媒体因果归因拆分每项固件收益。
- 缺失字段：完整 BIOS/EC/OS/driver before-after 清单、仪表校准、稳定时间、统计误差。

### S26 — Tom's Hardware：用户质疑 DGX Spark 性能

- URL: https://www.tomshardware.com/tech-industry/semiconductors/users-question-dgx-spark-performance
- 来源属性：二手报道，汇集社区言论。
- 环境完整度：D。
- 可复现性：D。
- 支持的主张：记录 John Carmack 等人的质疑，包括约 100 W、性能不及预期、热/重启等说法，证明市场存在“1 PFLOP 与实际应用落差”的争议。
- 不能支持：没有公开 workload、计量位置、软件版本和日志，不能据此认定 Spark 统一为“半速”“100 W 上限”或存在普遍硬件故障。
- 缺失字段：几乎全部实验字段；只可作为待验证问题来源。

## 四、跨 runtime、kernel 成熟度与集群社区证据

### S27 — NVIDIA Forum：两台 Spark 上 vLLM/SGLang/TRT-LLM 设置与结果

- URL: https://forums.developer.nvidia.com/t/setting-up-vllm-sglang-or-tensorrt-on-two-dgx-sparks/353338
- 来源属性：社区工程讨论，含脚本/结果与后续修正。
- 环境完整度：B。
- 可复现性：B-。
- 支持的主张：同一讨论中的 GPT-OSS-120B、100 个 ShareGPT prompts、concurrency 32，早期 SGLang output 约 242.76、TRT-LLM 62.13、vLLM 292.46 aggregate tok/s；启用 CUDA Graph 后 SGLang 约 292.70，再调 batch/memory 后约 323.21。该过程直接证明一个缺失优化或 kernel bug 足以改写“框架排名”。
- 不能支持：结果存在双机/具体命令上下文歧义，TRT-LLM 配方可能未调优，不能宣布 SGLang/vLLM 永久优于 TRT-LLM；论坛中的单请求数字也不可跨帖拼接。
- 缺失字段：每次 server manifest、镜像 digest、统一模型 hash、网络/NCCL dump、失败请求与完整日志。

### S28 — NVIDIA Forum：SM121 上 NVFP4/Marlin 路径

- URL: https://forums.developer.nvidia.com/t/marlin-fix-nvfp4-actually-works-on-sm121-dgx-spark/365119
- 来源属性：社区 kernel 调试观察。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：社区报告 Spark `sm_121` 与数据中心 Blackwell 的 kernel 能力/dispatch 不能简单互换；某些自动 FlashInfer/CUTLASS 路径曾慢或失败，强制 Marlin 后有人观察到约 16% 提升和约 7 GB 内存减少。用于证明“量化名相同”不代表 kernel 路径相同。
- 不能支持：缺少统一基准表和独立重复，不能把 16% 外推到所有 NVFP4 模型与版本。
- 缺失字段：精确模型、完整命令、commit/digest、原始日志、质量和功耗。

### S29 — NVIDIA Forum + dgxarley：4 台 ASUS GX10 集群矩阵

- Forum: https://forums.developer.nvidia.com/t/multi-node-dgx-spark-cluster-4x-k3s-sglang-vllm-connectx-7-sr-iov-full-benchmark-matrix/365555
- Repo: https://github.com/vroomfondel/dgxarley
- 来源属性：社区多机部署、日志和自动化仓库。
- 环境完整度：A-。
- 可复现性：B+。
- 支持的主张：4× ASUS GX10、100 GbE mesh、MTU 9000、SGLang 0.5.9dev2/0.5.10rc0、vLLM 0.17、NCCL socket 等环境；MiniMax-M2.5-NVFP4 的 3-node PP3 与 4-node TP4/EP4 在 c1/c8 并非节点越多越快；曾出现 illegal instruction、EP crash 等 backend 成熟度问题；公开 Ansible 与日志有助复核。
- 不能支持：一套社区拓扑不能代表官方 200 Gb/s 双机；失败版本不能永久代表后续框架；网络是 100 GbE/socket 路径，不可与 RDMA 189.85 Gb/s 直接比较。
- 缺失字段：墙功耗、交换/直连时延、全部模型 hash、所有成功/失败矩阵的独立复核。

## 五、跨平台运行时定义与辅助资料

### S30 — Apple MLX 与 MLX-LM 官方仓库

- URLs:
  - https://github.com/ml-explore/mlx
  - https://github.com/ml-explore/mlx-lm
- 来源属性：Apple Silicon 运行时一手文档。
- 环境完整度：A（支持范围）。
- 可复现性：A（安装/版本可固定）。
- 支持的主张：MLX 是面向 Apple Silicon 的独立 array framework，MLX-LM 是其语言模型工具；统一内存、lazy evaluation 等是其软件栈属性；MLX 不是 llama.cpp 的 Metal backend。
- 不能支持：MLX 不能在 DGX Spark 上作为同 runtime 对照；用 Mac+MLX 对 Spark+CUDA 比较的是平台最佳软件栈，而非纯内存或纯 silicon。
- 缺失字段：与 Spark 同模型字节、同 tokenizer、同 harness 的官方对照。

### S31 — llama.cpp upstream repository

- URL: https://github.com/ggml-org/llama.cpp
- 来源属性：一手开源 runtime。
- 环境完整度：A。
- 可复现性：A（固定 commit 时）。
- 支持的主张：`llama-bench`/`llama-batched-bench` 工具、CUDA/Metal/Vulkan/ROCm 等后端；commit 和 build flags 必须记录。
- 不能支持：跨后端同源代码不保证 kernel、量化算子和调度完全等价。
- 缺失字段：每个测试必须另附 build 命令和硬件 manifest。

### S32 — NVIDIA DGX Spark Quick Start Guide

- URL: https://www.nvidia.com/content/dam/en-zz/Solutions/dgx-spark/DGX-Spark-Quick-Start-Guide.pdf
- 来源属性：官方产品声明 PDF。
- 环境完整度：B+。
- 可复现性：B（IEC/声明条件可查，但不是用户实际 workload）。
- 支持的主张：官方产品合规/能耗声明可用于区分 idle、off、maximum 与 240 W PSU；PDF 版本中的声明数字应按其规定方法引用，而不能与媒体随手测量混算。
- 缺失字段：LLM 推理任务级 Wh、每个 OEM 对应文件、软件版本。

## 六、引用排除、冲突与使用边界

### 1. 明确不进入“可排名”数据集的材料

- 只有截图、视频口播或社交媒体单句，没有 exact model、ISL/OSL、runtime version 的结果。
- 厂商/媒体写“up to”但未给命令、重复和 token 口径的数字。
- 把 240 W 电源、140 W SoC TDP、GPU telemetry 和 AC wall power 任意互换的表格。
- 把 `pp tok/s + tg tok/s` 相加成“总生成速度”的表格。
- 将多用户 aggregate tok/s 当成单用户 tok/s 的排行榜。
- 不同模型、不同 active parameters、不同量化、不同质量却按 tok/s 排名的图。
- 仅给 model name，未给 revision/制品 hash，且该名称存在 BF16、FP8、NVFP4、MXFP4、GGUF 等多个版本的记录。

### 2. 已识别的主要冲突及解释

| 表面冲突 | 可审计解释 | 尚不能判定 |
|---|---|---|
| 1 PFLOP vs 约 101 TF BF16 | 前者是 sparse FP4 理论峰值，后者是第三方 dense BF16 微基准；精度和 sparsity 不同 | 未知实际 LLM kernel 在各形状下的完整 roofline |
| 240 W vs 60–90 W LLM | 240 W 是 PSU；STH 是特定 LLM 的墙功耗；另有 140 W GB10 TDP | 不知道任一未公开 workload 的实际功耗 |
| 双口 96 Gb/s vs RDMA 189.85 Gb/s | STH 早期 iperf3 与官方后期双 RDMA link、工具/协议/软件不同 | 不能据此给所有固件或 NCCL 应用吞吐 |
| FE 40–45 W idle vs 22–25 W | 软件/固件、ConnectX 热插拔、headless/显示与时间不同 | OEM 同版本并非都达到后一数字 |
| 某框架“第一”后又被追平 | CUDA Graph、attention backend、kernel bug、batch/memory 参数与版本改变 | 没有严格同制品同版本矩阵时不能排名 |
| Mac decode 领先、Spark prefill/任务能耗领先 | decode 更偏权重流，prefill 更偏矩阵计算；完成时间也影响总 Wh | 不能外推到任意模型、runtime 和上下文 |

### 3. 来源覆盖统计

- 官方规格/文档/配方：S01–S11、S32，共 12 组。
- 公开脚本、仓库或结构化原始结果：S12–S17、S29–S31，共 9 组。
- 第三方媒体测量：S18–S26，共 9 组。
- 社区 runtime/kernel 观察：S27–S29，共 3 组（S29 同时属于公开仓库）。
- 核心论点均至少由“一手定义/规格”与“一项实测或公开日志”分开支撑；有争议但环境不全的项目在正文只标作方向性或不可推断。
