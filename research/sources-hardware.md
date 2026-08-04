# NVIDIA DGX Spark“硬件、架构与性能边界”来源台账

> 访问日期：2026-08-04（Asia/Shanghai）<br>
> 本表只登记本章实际使用或用于交叉核验的资料。正文以 `[Hxx]` 引用。URL 采用可长期访问的官方页面或官方 PDF。网页会更新，因此涉及版本、价格、固件和已知问题的结论必须连同访问日期理解。

## 来源等级

- **A1**：NVIDIA 官方产品规格、用户指南、监管/合规材料、正式数据表；可作为硬件参数与明确限制的主要证据。
- **A2**：NVIDIA 官方技术博客、新闻稿、开发者指南；适合解释架构、软件优化和官方测试口径，但其中营销性性能结论不能替代独立复测。
- **B1**：芯片/IP/接口厂商的一手资料；用于解释组件的一般能力，不自动证明 DGX Spark 已启用该组件的全部能力。
- **C**：第三方评测或社区报告；本章当前版本未用其数值下定论，若未来引入必须保留完整测试环境。

## 逐项来源

### [H01] NVIDIA DGX Spark 官方产品页

- 标题：**Personal AI Supercomputer Powered by Blackwell | NVIDIA DGX Spark**
- URL：https://www.nvidia.com/en-us/products/workstations/dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：GB10 Grace Blackwell；20 核 Arm（10×Cortex-X925、10×Cortex-A725）；128GB coherent unified LPDDR5x；256-bit、273GB/s；4TB NVMe M.2 自加密；ConnectX-7 200Gb/s；Wi-Fi 7、Bluetooth 5.4；240W 电源、140W GB10 TDP；150×150×50.5mm、1.2kg；HDMI 2.1a、最多三个 USB-C DP Alt Mode 显示输出；单 NVENC/单 NVDEC；1 PFLOP 的脚注为“理论 FP4、使用稀疏性”；模型规模宣传口径；噪声申报值。
- 注意：页面是 Founders Edition 的现行产品页；合作伙伴 GB10 系统不能未经核验直接套用全部机械、固件与接口参数。

### [H02] DGX Spark User Guide：Hardware Overview

- 标题：**Hardware Overview — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：6144 CUDA cores、两条 copy engines；第五代 Tensor Core、第四代 RT Core；LPDDR5x 4266MHz/8533MT/s、16 通道/256-bit、273GB/s；1TB 或 4TB NVMe M.2 SED；后置四 USB-C（一个供电）、HDMI、RJ-45、双 QSFP；5–30°C、10%–90% 非凝露；240W 外置电源与 140W SoC TDP；低规格电源可能降速、不能启动或意外关机；单机最多 200B、双机 405B 的官方能力描述。
- 注意：`4266 MHz` 与 `LPDDR5X 8533` 是时钟/等效传输率的两种表示，不能相加或当成两套不同内存。

### [H03] DGX Spark Porting Guide：System Overview

- 标题：**System Overview — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/overview.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：Armv9.2 混合 CPU；两个簇，每簇 5 个 X925 与 5 个 A725；X925 每核 2MB L2、A725 每核 512KB L2；高性能簇 16MB L3、高能效簇 8MB L3；动态无固定 carve-out 的 CPU/GPU 统一内存；256-bit/273GB/s；iGPU 的 NVENC/NVDEC；Arm 弱内存序与 x86_64 的差异。
- 注意：该页一处写 Bluetooth 5.3，而较新的产品页/硬件页写 5.4；正文按更新且更专门的产品资料列 5.4，并保留版本差异说明。

### [H04] DGX Spark User Guide：ConnectX-7 Networking

- 标题：**ConnectX-7 Networking — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/spark-clustering.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：两个 QSFP 口各最高 200Gb/s；仅支持 Ethernet 配置；更高速线缆不提高端口上限；已批准 Amphenol/Luxshare 线缆型号；NIC 到 SoC 为两条独立 PCIe Gen5 x4；物理端口、PCIe function、Linux Ethernet 与 RoCE 名称映射；NVIDIA Sync 支持的拓扑上限。

### [H05] NVIDIA Sync User Guide：Cluster Assistant

- 标题：**Cluster Assistant for Configuring a Multi-Node DGX Spark Cluster**
- URL：https://docs.nvidia.com/sync/latest/cluster-assistant.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：引导式工具支持 2–4 台；两台直连、三台直连环、2–4 台经交换机；四台直连不支持；每条链路仅一根线，两机接两根线不会提升性能；协商速率检查为 200Gbit/s；要求 2026 年 4 月或之后的软件；工具只配置网络/SSH，不替用户部署 Slurm 或 Kubernetes。

### [H06] DGX Spark Regulatory Compliance Information

- 标题：**Regulatory Compliance Information — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/compliance.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：P4242 型号；48V DC/5A；单 USB-C 5V/3A、USB-C 总输出 30W；5–30°C；20cm 射频人体距离；IEC/UL 62368-1 安全；欧盟 617/2013 小型服务器分类；230V/50Hz 下 233.2W 最大、38.0W 空闲、4.1W 关机；Level VI 外置电源；公开服务 22/tcp 与 80/tcp；中国 SRRC 等合规编号。
- 注意：监管功耗是在给定标准与电压下的申报结果，不等同于任意工作负载、任意地区插座上的实测功耗。

### [H07] DGX Spark Quick Start Guide（PDF）

- 标题：**NVIDIA DGX Spark Quick Start Guide**
- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/dgx-spark/DGX-Spark-Quick-Start-Guide.pdf
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：包装内容；只能使用随附 240W 适配器；前方 10cm、两侧各 2cm、后方 40cm 的净空；本地显示器/键鼠与通过私有热点初始化的两种路径。

### [H08] DGX Spark Known Issues

- 标题：**Known Issues — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：非原装电源风险；iGPU 上 `nvidia-smi` 显示 `Memory-Usage: Not Supported` 属预期行为；UMA 没有专属 framebuffer；`cudaMemGetInfo` 不计可回收 page cache/swap，可能低估可分配量；HDMI 深度睡眠等已知问题（具体状态以页面更新为准）。

### [H09] DGX Spark Release Notes

- 标题：**DGX Spark Release Notes — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：截至访问日 Founders Edition 的 DGX OS/驱动/CUDA/内核/UEFI/EC/TPM/SoC 版本；2026-07 的 OOM 处理与 2GB/4GB display reserved memory；2026-06 的 NVIDIA Sync Cluster Assistant 和 NCCL 更新；2026-01 的 ConnectX-7 热插拔省电最高 18W；版本只适用于 Founders Edition，OEM 更新节奏可能不同。

### [H10] NVIDIA 正式出货新闻稿

- 标题：**NVIDIA DGX Spark Arrives for World’s AI Developers**
- URL：https://nvidianews.nvidia.com/news/nvidia-dgx-spark-arrives-for-worlds-ai-developers/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：2025-10-13 出货时间点；GB10、ConnectX-7 200Gb/s、NVLink-C2C、128GB coherent memory；“相对 PCIe Gen5 五倍带宽”的 NVIDIA 宣传口径。
- 注意：新闻稿包含前瞻性/营销表述；正文不会把它当作独立性能测量。

### [H11] NVIDIA 2026 软件与模型优化技术博客

- 标题：**New Software and Model Optimizations Supercharge NVIDIA DGX Spark**
- URL：https://developer.nvidia.com/blog/new-software-and-model-optimizations-supercharge-nvidia-dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：双机 256GB 分布式总内存；200Gb/s ConnectX-7；官方称双机 Qwen-235B 的 NVFP4+speculative decoding 相对 FP8 最高 2.6×、内存约少 40%；llama.cpp MoE 平均提升 35%；双机 FSDP+LoRA 70B playbook；这些提升来自软件、格式和模型组合而不是新增硬件。
- 注意：文章未在正文给出足够完整的绝对 tokens/s、批量、上下文和功耗条件；只能当“厂商测得的相对增益”。

### [H12] NVIDIA Blackwell Architecture

- 标题：**The Engine Behind AI Factories | NVIDIA Blackwell Architecture**
- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：Blackwell 第五代 Tensor Core、第二代 Transformer Engine、FP4 微缩放的一般原理；Blackwell 家族与 DGX Spark 的关系。
- 注意：页面大量参数描述数据中心 Blackwell/Blackwell Ultra，不可直接套到 GB10；正文只引用家族级机制，并以 DGX Spark 专属规格为边界。

### [H13] DGX Spark Porting Guide：Optimization

- 标题：**Optimization for DGX Spark**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/optimization.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：混合核调度、64B cache line；`-mcpu=gb10` 的编译器版本要求；UMA 内存报告；`cudaMemGetInfo` 与可回收内存的差异；推荐 profile/microbenchmark；Nsight/perf。

### [H14] DGX Spark Porting Guide：ARM CPU Architecture

- 标题：**ARM CPU Architecture — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/cpu.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：从 x86_64 移植到 Arm 的 ISA、intrinsics/汇编、弱内存序注意事项。

### [H15] DGX Spark Porting Guide：SIMD

- 标题：**SIMD — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/changes-to-cpu-arch.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：NEON 与 SVE/SVE2；128-bit 向量；P 核每周期最多 retire 六个 128-bit NEON/SVE2 操作、E 核两个；SVE 与 NEON 的理论峰值关系以及更强的复杂循环向量化能力。

### [H16] DGX Spark Support / Field Diagnostics

- 标题：**Get the Right Support for Your DGX Spark**
- URL：https://docs.nvidia.com/dgx/dgx-spark/support.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：官方 field diagnostic 包；CPU/SSD/内存测试依赖 `stress-ng`、`fio`、`memtester`；ConnectX-7 stress 另需 DOCA OFED/MFT；现场诊断约 30 分钟；运行前关闭 Secure Boot、结束后恢复；其定位是健康检查与 RMA 预检。

### [H17] DGX Spark Software Stack（用于硬件可用性边界）

- 标题：**DGX Spark Software Stack — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/software-requirements.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：单内置 M.2 NVMe、SED；USB 3.2 驱动；CX7 为 PCIe SmartNIC；DP Alt Mode；无 DLA、无 ISP、无 dGPU attach、无 CSI/eDP；UEFI、TPM/Secure Boot 的软件支持。
- 注意：这是“平台支持矩阵”，不应把未启用项目理解为芯片物理上绝对不存在。

### [H18] DGX Spark Porting Guide：Dependencies & Tools

- 标题：**Dependencies & Tools — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/dependencies.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：截至 2026-04-15 的 CUDA、cuDNN、Container Toolkit 等最低支持版本和不支持项；说明“CUDA 生态”不等于所有 x86 CUDA 包原样可用。

### [H19] NVIDIA ConnectX-7 Ethernet Datasheet

- 标题：**ConnectX-7 Ethernet Datasheet**
- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/networking/ethernet-adapters/connectx-7-datasheet-Final.pdf
- 访问日期：2026-08-04
- 来源等级：A1（组件级）
- 支持的主张：ConnectX-7 家族的一般 RoCE、GPUDirect Storage、ASAP²、SR-IOV、NVMe-oF、加密卸载和 PCIe Gen5 能力。
- 注意：该数据表覆盖多个独立适配卡 SKU。除 DGX Spark 指南明确确认的 Ethernet/RoCE、200Gb/s 与 PCIe 拓扑外，不能据此宣称 Spark 固件暴露了所有 400G、IPsec、MACsec、SR-IOV 或存储卸载能力。

### [H20] NVIDIA NVLink-C2C

- 标题：**NVLink-C2C | Chip Interconnect Technology | NVIDIA**
- URL：https://www.nvidia.com/en-us/data-center/nvlink-c2c/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：NVLink-C2C 是芯片到芯片的高带宽一致性互连；支持 CPU/加速器一致性访问与 atomics；DGX Spark/GB10 属使用产品之一。
- 注意：该通用页的能效/面积相对 PCIe Gen6 数字不是 GB10 系统实测；Spark 的具体互连带宽以专门资料为准，未公开的绝对数值标“未公开”。

### [H21] NVIDIA NVFP4 技术博客

- 标题：**NVFP4 Trains with Precision of 16-Bit and Speed and Efficiency of 4-Bit**
- URL：https://developer.nvidia.com/blog/nvfp4-trains-with-precision-of-16-bit-and-speed-and-efficiency-of-4-bit/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：NVFP4 的 16 元素 micro-block、E4M3 scale、随机舍入等一般机制；Blackwell 原生支持 FP4；4-bit 训练仍是持续研究领域。
- 注意：文章中的 GB200/GB300 GEMM 与 12B 预训练结果不是 GB10/DGX Spark 的性能数据。

### [H22] CUDA Programming Guide

- 标题：**CUDA Programming Guide**
- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：CUDA 的统一/系统内存、异步执行、性能测量与架构可见性的通用语义；用于解释为什么容量可见性、页面迁移和 API 返回值不等同于有效带宽或端到端性能。

### [H23] NVIDIA Marketplace：DGX Spark

- 标题：**NVIDIA DGX Spark — A Grace Blackwell AI Supercomputer on your desk**
- URL：https://marketplace.nvidia.com/en-us/enterprise/personal-ai-supercomputers/dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A1（销售页）
- 支持的主张：访问日美国市场的 Founders Edition 商品摘要、4TB 版本、90 天 AI Enterprise 许可促销和价格。
- 注意：价格、库存、礼包、许可与区域政策高度易变；正文不把访问日美元价格写成全球固定售价。

### [H24] NVIDIA 新闻博客：2026 年开放模型与性能更新

- 标题：**NVIDIA DGX Spark and DGX Station Power the Latest Open-Source and Frontier Models From the Desktop**
- URL：https://blogs.nvidia.com/blog/dgx-spark-and-station-open-source-frontier-models/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：llama.cpp 官方称平均 35% 提升；NVFP4 模型与创作场景；厂商演示对比；OEM 合作伙伴名单。
- 注意：绝对设置不完整的演示和跨平台倍率不能作为采购基准，只能作为待复测线索。

## 证据冲突与处理记录

| 主题 | 资料差异 | 本章采用方式 |
|---|---|---|
| Bluetooth | Porting Guide 概览写 5.3 + LE；现行产品页与硬件页写 5.4 | 主规格列 5.4，脚注保留 5.3 文档差异，实际出货以 `lspci`/固件与标签核验 |
| 存储容量 | 硬件指南写 1TB 或 4TB；Founders 产品/销售页写 4TB | Founders Edition 列 4TB；“平台/合作伙伴配置”列 1TB 或 4TB，不推断所有地区均售 1TB |
| 显示保留内存 | 2026-07 发行说明写默认 2GB、可设 4GB；早期资料常只笼统写 128GB | 可用容量计算明确减去显示保留、OS、page cache、网络与进程开销 |
| 双口网络 | 每个 QSFP 物理口最高 200Gb/s，但 Sync 明确同一两节点链路用两根线不会提速 | 不写成“双机 400Gb/s 聚合”；按一个 200Gb/s 链路描述受支持双机拓扑 |
| ConnectX-7 家族能力 | 组件数据表有 400GbE、多种 offload；Spark 指南限定每口 200Gb/s 且 Ethernet 模式 | Spark 专属指南优先；家族功能逐项标“未验证/不自动继承” |
| “1 PFLOP” | 营销页标题容易省略限定；规格脚注明确 theoretical FP4 with sparsity | 正文始终写“理论峰值、FP4、稀疏性”，不得拿来代表 FP16/FP32 或端到端 tokens/s |
| 模型规模 | 官方同时出现 70B 微调、200B 单机推理/开发、405B 双机 | 按工作负载与量化分别呈现，不把“能装下”写成“可高速训练/推理” |

## 尚缺的一手公开数据

截至访问日，在上述公开资料中没有找到足以作为确定规格写入的项目如下；未来若补齐来源，应优先更新正文相应“未公开/待验证”栏，而不是据样机截图或相近芯片猜测。

1. GB10 iGPU 在 FP32、TF32、BF16、FP16、FP8、INT8 各精度下的完整官方峰值表。
2. Tensor Core、RT Core、SM 的精确数量以及 GB10 的完整芯片方框图。
3. GB10 上 NVLink-C2C 的绝对单向/双向带宽与一致性延迟；新闻稿只给相对 PCIe Gen5 的宣传口径。
4. 内置 NVMe 的固定厂牌、控制器、NAND 类型、顺序/随机性能、耐久度 TBW、掉电保护和 SED 标准/证书。
5. 四个 USB-C 口逐口的数据代际、最大数据速率、DP lane 配置、供电/受电角色与同时显示限制的完整矩阵。
6. HDMI 最大分辨率、刷新率、色深、VRR/HDR/HDCP 组合的官方验证表。
7. Wi-Fi 7 的空间流数、信道宽度、MLO 模式与各地区实际开放频段。
8. 连续满载时各热点温度、频率维持曲线、风扇转速和降频阈值。
9. Founders Edition SSD/内存是否由用户可更换、保修条件以及现场维护手册。
10. 两台或多台 Spark 的 NCCL all-reduce/all-gather 绝对带宽与延迟基线；Sync 只提示是否处于期望范围。
11. 在完整、公开、可复现实验条件下的官方 tokens/s、首 token 延迟、能耗/token 与训练 samples/s 表。
