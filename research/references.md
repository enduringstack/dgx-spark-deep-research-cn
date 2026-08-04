# 全部参考来源与证据账本

> 本节由各主题来源账本机械合并。访问日期、来源等级和支持主张以各表为准；动态资料在实际采购或升级前须重新核验。


## 编辑总论来源账本

访问日期均为 2026-08-04。

| 编号 | 等级 | 来源 | URL | 支持的主要主张 |
|---|---|---|---|---|
| R01 | A | NVIDIA DGX Spark 产品与规格页 | https://www.nvidia.com/en-us/products/workstations/dgx-spark/ | GB10、CPU、GPU、内存、带宽、存储、网络、I/O、功耗、尺寸重量、噪声、性能口径、200B/70B/双机 405B 能力描述 |
| R02 | A | DGX Spark Release Notes | https://docs.nvidia.com/dgx/dgx-spark/release-notes.html | 2026-07 软件版本、内存管理、显示保留、多机与企业管理、Founders Edition/OEM 更新差异 |
| R03 | A | NVIDIA DGX Spark Arrives for World’s AI Developers | https://nvidianews.nvidia.com/news/nvidia-dgx-spark-arrives-for-worlds-ai-developers/ | 2025-10 出货、伙伴、生态参与者、NVLink-C2C、产品定位 |
| R04 | A | NVIDIA dgx-spark-playbooks | https://github.com/NVIDIA/dgx-spark-playbooks | 官方维护的框架、推理、微调、RAG、多模态、多机和开发工具实践入口 |
| R05 | A | DGX Spark User Guide — NGC | https://docs.nvidia.com/dgx/dgx-spark/ngc.html | ARM64 NGC CLI、NIM 兼容镜像/配置需要逐项确认 |
| R06 | A | NVIDIA-Certified Systems | https://docs.nvidia.com/certification-programs/latest/nvidia-certified-systems.html | 经 NVIDIA 验证的 DGX Spark/GB10 OEM 型号清单 |
| R07 | A | CES 2025: Project DIGITS | https://blogs.nvidia.com/blog/ces-2025-jensen-huang/ | Project DIGITS 公布背景与最初产品叙事 |
| R08 | D/A | NVIDIA Developer Forum: 2026-02-23 Price Change Announcement | https://forums.developer.nvidia.com/t/2-23-2026-price-change-announcement/361713 | Founders Edition MSRP 从 3,999 美元调整为 4,699 美元、无硬件变化；论坛公告需在采购时向商店再次核验 |
| R09 | A | Initial Setup - First Boot / Known Issues | https://docs.nvidia.com/dgx/dgx-spark/first-boot.html | 开箱连接、启动方式、更新注意、显示排障与远程访问 |
| R10 | A | Spark Stacking | https://docs.nvidia.com/dgx/dgx-spark/spark-clustering.html | ConnectX-7 端口、批准线缆、MPI/NCCL 多机连接流程 |
| R11 | A | DGX Dashboard | https://docs.nvidia.com/dgx/dgx-spark/dgx-dashboard.html | Dashboard 功能、JupyterLab、NVIDIA Sync 与 SSH 隧道 |
| R12 | A | System Recovery | https://docs.nvidia.com/dgx/dgx-spark/system-recovery.html | Founders Edition 恢复介质、USB 要求与 OEM 镜像差异 |


## NVIDIA DGX Spark“硬件、架构与性能边界”来源台账

> 访问日期：2026-08-04（Asia/Shanghai）<br>
> 本表只登记本章实际使用或用于交叉核验的资料。正文以 `[Hxx]` 引用。URL 采用可长期访问的官方页面或官方 PDF。网页会更新，因此涉及版本、价格、固件和已知问题的结论必须连同访问日期理解。

### 来源等级

- **A1**：NVIDIA 官方产品规格、用户指南、监管/合规材料、正式数据表；可作为硬件参数与明确限制的主要证据。
- **A2**：NVIDIA 官方技术博客、新闻稿、开发者指南；适合解释架构、软件优化和官方测试口径，但其中营销性性能结论不能替代独立复测。
- **B1**：芯片/IP/接口厂商的一手资料；用于解释组件的一般能力，不自动证明 DGX Spark 已启用该组件的全部能力。
- **C**：第三方评测或社区报告；本章当前版本未用其数值下定论，若未来引入必须保留完整测试环境。

### 逐项来源

#### [H01] NVIDIA DGX Spark 官方产品页

- 标题：**Personal AI Supercomputer Powered by Blackwell | NVIDIA DGX Spark**
- URL：https://www.nvidia.com/en-us/products/workstations/dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：GB10 Grace Blackwell；20 核 Arm（10×Cortex-X925、10×Cortex-A725）；128GB coherent unified LPDDR5x；256-bit、273GB/s；4TB NVMe M.2 自加密；ConnectX-7 200Gb/s；Wi-Fi 7、Bluetooth 5.4；240W 电源、140W GB10 TDP；150×150×50.5mm、1.2kg；HDMI 2.1a、最多三个 USB-C DP Alt Mode 显示输出；单 NVENC/单 NVDEC；1 PFLOP 的脚注为“理论 FP4、使用稀疏性”；模型规模宣传口径；噪声申报值。
- 注意：页面是 Founders Edition 的现行产品页；合作伙伴 GB10 系统不能未经核验直接套用全部机械、固件与接口参数。

#### [H02] DGX Spark User Guide：Hardware Overview

- 标题：**Hardware Overview — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：6144 CUDA cores、两条 copy engines；第五代 Tensor Core、第四代 RT Core；LPDDR5x 4266MHz/8533MT/s、16 通道/256-bit、273GB/s；1TB 或 4TB NVMe M.2 SED；后置四 USB-C（一个供电）、HDMI、RJ-45、双 QSFP；5–30°C、10%–90% 非凝露；240W 外置电源与 140W SoC TDP；低规格电源可能降速、不能启动或意外关机；单机最多 200B、双机 405B 的官方能力描述。
- 注意：`4266 MHz` 与 `LPDDR5X 8533` 是时钟/等效传输率的两种表示，不能相加或当成两套不同内存。

#### [H03] DGX Spark Porting Guide：System Overview

- 标题：**System Overview — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/overview.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：Armv9.2 混合 CPU；两个簇，每簇 5 个 X925 与 5 个 A725；X925 每核 2MB L2、A725 每核 512KB L2；高性能簇 16MB L3、高能效簇 8MB L3；动态无固定 carve-out 的 CPU/GPU 统一内存；256-bit/273GB/s；iGPU 的 NVENC/NVDEC；Arm 弱内存序与 x86_64 的差异。
- 注意：该页一处写 Bluetooth 5.3，而较新的产品页/硬件页写 5.4；正文按更新且更专门的产品资料列 5.4，并保留版本差异说明。

#### [H04] DGX Spark User Guide：ConnectX-7 Networking

- 标题：**ConnectX-7 Networking — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/spark-clustering.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：两个 QSFP 口各最高 200Gb/s；仅支持 Ethernet 配置；更高速线缆不提高端口上限；已批准 Amphenol/Luxshare 线缆型号；NIC 到 SoC 为两条独立 PCIe Gen5 x4；物理端口、PCIe function、Linux Ethernet 与 RoCE 名称映射；NVIDIA Sync 支持的拓扑上限。

#### [H05] NVIDIA Sync User Guide：Cluster Assistant

- 标题：**Cluster Assistant for Configuring a Multi-Node DGX Spark Cluster**
- URL：https://docs.nvidia.com/sync/latest/cluster-assistant.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：引导式工具支持 2–4 台；两台直连、三台直连环、2–4 台经交换机；四台直连不支持；每条链路仅一根线，两机接两根线不会提升性能；协商速率检查为 200Gbit/s；要求 2026 年 4 月或之后的软件；工具只配置网络/SSH，不替用户部署 Slurm 或 Kubernetes。

#### [H06] DGX Spark Regulatory Compliance Information

- 标题：**Regulatory Compliance Information — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/compliance.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：P4242 型号；48V DC/5A；单 USB-C 5V/3A、USB-C 总输出 30W；5–30°C；20cm 射频人体距离；IEC/UL 62368-1 安全；欧盟 617/2013 小型服务器分类；230V/50Hz 下 233.2W 最大、38.0W 空闲、4.1W 关机；Level VI 外置电源；公开服务 22/tcp 与 80/tcp；中国 SRRC 等合规编号。
- 注意：监管功耗是在给定标准与电压下的申报结果，不等同于任意工作负载、任意地区插座上的实测功耗。

#### [H07] DGX Spark Quick Start Guide（PDF）

- 标题：**NVIDIA DGX Spark Quick Start Guide**
- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/dgx-spark/DGX-Spark-Quick-Start-Guide.pdf
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：包装内容；只能使用随附 240W 适配器；前方 10cm、两侧各 2cm、后方 40cm 的净空；本地显示器/键鼠与通过私有热点初始化的两种路径。

#### [H08] DGX Spark Known Issues

- 标题：**Known Issues — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：非原装电源风险；iGPU 上 `nvidia-smi` 显示 `Memory-Usage: Not Supported` 属预期行为；UMA 没有专属 framebuffer；`cudaMemGetInfo` 不计可回收 page cache/swap，可能低估可分配量；HDMI 深度睡眠等已知问题（具体状态以页面更新为准）。

#### [H09] DGX Spark Release Notes

- 标题：**DGX Spark Release Notes — DGX Spark User Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：截至访问日 Founders Edition 的 DGX OS/驱动/CUDA/内核/UEFI/EC/TPM/SoC 版本；2026-07 的 OOM 处理与 2GB/4GB display reserved memory；2026-06 的 NVIDIA Sync Cluster Assistant 和 NCCL 更新；2026-01 的 ConnectX-7 热插拔省电最高 18W；版本只适用于 Founders Edition，OEM 更新节奏可能不同。

#### [H10] NVIDIA 正式出货新闻稿

- 标题：**NVIDIA DGX Spark Arrives for World’s AI Developers**
- URL：https://nvidianews.nvidia.com/news/nvidia-dgx-spark-arrives-for-worlds-ai-developers/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：2025-10-13 出货时间点；GB10、ConnectX-7 200Gb/s、NVLink-C2C、128GB coherent memory；“相对 PCIe Gen5 五倍带宽”的 NVIDIA 宣传口径。
- 注意：新闻稿包含前瞻性/营销表述；正文不会把它当作独立性能测量。

#### [H11] NVIDIA 2026 软件与模型优化技术博客

- 标题：**New Software and Model Optimizations Supercharge NVIDIA DGX Spark**
- URL：https://developer.nvidia.com/blog/new-software-and-model-optimizations-supercharge-nvidia-dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：双机 256GB 分布式总内存；200Gb/s ConnectX-7；官方称双机 Qwen-235B 的 NVFP4+speculative decoding 相对 FP8 最高 2.6×、内存约少 40%；llama.cpp MoE 平均提升 35%；双机 FSDP+LoRA 70B playbook；这些提升来自软件、格式和模型组合而不是新增硬件。
- 注意：文章未在正文给出足够完整的绝对 tokens/s、批量、上下文和功耗条件；只能当“厂商测得的相对增益”。

#### [H12] NVIDIA Blackwell Architecture

- 标题：**The Engine Behind AI Factories | NVIDIA Blackwell Architecture**
- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：Blackwell 第五代 Tensor Core、第二代 Transformer Engine、FP4 微缩放的一般原理；Blackwell 家族与 DGX Spark 的关系。
- 注意：页面大量参数描述数据中心 Blackwell/Blackwell Ultra，不可直接套到 GB10；正文只引用家族级机制，并以 DGX Spark 专属规格为边界。

#### [H13] DGX Spark Porting Guide：Optimization

- 标题：**Optimization for DGX Spark**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/optimization.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：混合核调度、64B cache line；`-mcpu=gb10` 的编译器版本要求；UMA 内存报告；`cudaMemGetInfo` 与可回收内存的差异；推荐 profile/microbenchmark；Nsight/perf。

#### [H14] DGX Spark Porting Guide：ARM CPU Architecture

- 标题：**ARM CPU Architecture — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/cpu.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：从 x86_64 移植到 Arm 的 ISA、intrinsics/汇编、弱内存序注意事项。

#### [H15] DGX Spark Porting Guide：SIMD

- 标题：**SIMD — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/changes-to-cpu-arch.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：NEON 与 SVE/SVE2；128-bit 向量；P 核每周期最多 retire 六个 128-bit NEON/SVE2 操作、E 核两个；SVE 与 NEON 的理论峰值关系以及更强的复杂循环向量化能力。

#### [H16] DGX Spark Support / Field Diagnostics

- 标题：**Get the Right Support for Your DGX Spark**
- URL：https://docs.nvidia.com/dgx/dgx-spark/support.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：官方 field diagnostic 包；CPU/SSD/内存测试依赖 `stress-ng`、`fio`、`memtester`；ConnectX-7 stress 另需 DOCA OFED/MFT；现场诊断约 30 分钟；运行前关闭 Secure Boot、结束后恢复；其定位是健康检查与 RMA 预检。

#### [H17] DGX Spark Software Stack（用于硬件可用性边界）

- 标题：**DGX Spark Software Stack — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/software-requirements.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：单内置 M.2 NVMe、SED；USB 3.2 驱动；CX7 为 PCIe SmartNIC；DP Alt Mode；无 DLA、无 ISP、无 dGPU attach、无 CSI/eDP；UEFI、TPM/Secure Boot 的软件支持。
- 注意：这是“平台支持矩阵”，不应把未启用项目理解为芯片物理上绝对不存在。

#### [H18] DGX Spark Porting Guide：Dependencies & Tools

- 标题：**Dependencies & Tools — NVIDIA DGX Spark Porting Guide**
- URL：https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/dependencies.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：截至 2026-04-15 的 CUDA、cuDNN、Container Toolkit 等最低支持版本和不支持项；说明“CUDA 生态”不等于所有 x86 CUDA 包原样可用。

#### [H19] NVIDIA ConnectX-7 Ethernet Datasheet

- 标题：**ConnectX-7 Ethernet Datasheet**
- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/networking/ethernet-adapters/connectx-7-datasheet-Final.pdf
- 访问日期：2026-08-04
- 来源等级：A1（组件级）
- 支持的主张：ConnectX-7 家族的一般 RoCE、GPUDirect Storage、ASAP²、SR-IOV、NVMe-oF、加密卸载和 PCIe Gen5 能力。
- 注意：该数据表覆盖多个独立适配卡 SKU。除 DGX Spark 指南明确确认的 Ethernet/RoCE、200Gb/s 与 PCIe 拓扑外，不能据此宣称 Spark 固件暴露了所有 400G、IPsec、MACsec、SR-IOV 或存储卸载能力。

#### [H20] NVIDIA NVLink-C2C

- 标题：**NVLink-C2C | Chip Interconnect Technology | NVIDIA**
- URL：https://www.nvidia.com/en-us/data-center/nvlink-c2c/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：NVLink-C2C 是芯片到芯片的高带宽一致性互连；支持 CPU/加速器一致性访问与 atomics；DGX Spark/GB10 属使用产品之一。
- 注意：该通用页的能效/面积相对 PCIe Gen6 数字不是 GB10 系统实测；Spark 的具体互连带宽以专门资料为准，未公开的绝对数值标“未公开”。

#### [H21] NVIDIA NVFP4 技术博客

- 标题：**NVFP4 Trains with Precision of 16-Bit and Speed and Efficiency of 4-Bit**
- URL：https://developer.nvidia.com/blog/nvfp4-trains-with-precision-of-16-bit-and-speed-and-efficiency-of-4-bit/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：NVFP4 的 16 元素 micro-block、E4M3 scale、随机舍入等一般机制；Blackwell 原生支持 FP4；4-bit 训练仍是持续研究领域。
- 注意：文章中的 GB200/GB300 GEMM 与 12B 预训练结果不是 GB10/DGX Spark 的性能数据。

#### [H22] CUDA Programming Guide

- 标题：**CUDA Programming Guide**
- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的主张：CUDA 的统一/系统内存、异步执行、性能测量与架构可见性的通用语义；用于解释为什么容量可见性、页面迁移和 API 返回值不等同于有效带宽或端到端性能。

#### [H23] NVIDIA Marketplace：DGX Spark

- 标题：**NVIDIA DGX Spark — A Grace Blackwell AI Supercomputer on your desk**
- URL：https://marketplace.nvidia.com/en-us/enterprise/personal-ai-supercomputers/dgx-spark/
- 访问日期：2026-08-04
- 来源等级：A1（销售页）
- 支持的主张：访问日美国市场的 Founders Edition 商品摘要、4TB 版本、90 天 AI Enterprise 许可促销和价格。
- 注意：价格、库存、礼包、许可与区域政策高度易变；正文不把访问日美元价格写成全球固定售价。

#### [H24] NVIDIA 新闻博客：2026 年开放模型与性能更新

- 标题：**NVIDIA DGX Spark and DGX Station Power the Latest Open-Source and Frontier Models From the Desktop**
- URL：https://blogs.nvidia.com/blog/dgx-spark-and-station-open-source-frontier-models/
- 访问日期：2026-08-04
- 来源等级：A2
- 支持的主张：llama.cpp 官方称平均 35% 提升；NVFP4 模型与创作场景；厂商演示对比；OEM 合作伙伴名单。
- 注意：绝对设置不完整的演示和跨平台倍率不能作为采购基准，只能作为待复测线索。

### 证据冲突与处理记录

| 主题 | 资料差异 | 本章采用方式 |
|---|---|---|
| Bluetooth | Porting Guide 概览写 5.3 + LE；现行产品页与硬件页写 5.4 | 主规格列 5.4，脚注保留 5.3 文档差异，实际出货以 `lspci`/固件与标签核验 |
| 存储容量 | 硬件指南写 1TB 或 4TB；Founders 产品/销售页写 4TB | Founders Edition 列 4TB；“平台/合作伙伴配置”列 1TB 或 4TB，不推断所有地区均售 1TB |
| 显示保留内存 | 2026-07 发行说明写默认 2GB、可设 4GB；早期资料常只笼统写 128GB | 可用容量计算明确减去显示保留、OS、page cache、网络与进程开销 |
| 双口网络 | 每个 QSFP 物理口最高 200Gb/s，但 Sync 明确同一两节点链路用两根线不会提速 | 不写成“双机 400Gb/s 聚合”；按一个 200Gb/s 链路描述受支持双机拓扑 |
| ConnectX-7 家族能力 | 组件数据表有 400GbE、多种 offload；Spark 指南限定每口 200Gb/s 且 Ethernet 模式 | Spark 专属指南优先；家族功能逐项标“未验证/不自动继承” |
| “1 PFLOP” | 营销页标题容易省略限定；规格脚注明确 theoretical FP4 with sparsity | 正文始终写“理论峰值、FP4、稀疏性”，不得拿来代表 FP16/FP32 或端到端 tokens/s |
| 模型规模 | 官方同时出现 70B 微调、200B 单机推理/开发、405B 双机 | 按工作负载与量化分别呈现，不把“能装下”写成“可高速训练/推理” |

### 尚缺的一手公开数据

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


## DGX Spark 硬件系统工程验证手册：扩展来源

> 访问日期：2026-08-04（Asia/Shanghai）。<br>
> `H01`–`H24` 沿用 [sources-hardware.md](sources-hardware.md)，本文件只登记验证手册新增的 `HX01`–`HX13`。<br>
> 来源等级：A1 为标准组织、NVIDIA、Linux 内核或工具项目的正式规范/文档；A2 为上述组织的解释性技术资料。组件与工具的一般能力不自动证明 DGX Spark 已实现全部可选功能。

### [HX01] USB Power Delivery Compliance Test Specification

- 标题：**USB Power Delivery Compliance Test Specification**
- URL：https://www.usb.org/document-library/usb-power-delivery-compliance-test-specification-0
- 发布信息：USB-IF，Revision Q3 2026，2026-05-31
- 来源等级：A1
- 支持的验证主张：正式 PD 验证需要区分物理层、协议层与电源层；普通功率计或操作系统日志不足以替代合规分析仪。手册据此将“原装适配器身份/协商观察”与“USB-IF 合规认证”严格分开。

### [HX02] USB Type-C 与 PD 测试索引

- 标题：**USB Type-C® and USB Power Delivery Testing Index**
- URL：https://www.usb.org/usbc
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：USB-IF 列出 Type-C 功能、互操作、线缆和 PD CTS 的不同测试套件与批准设备；协议分析仪、供电测试仪和互操作测试各自回答不同问题。

### [HX03] USB PD 240W 与认证标识说明

- 标题：**USB Charger (USB Power Delivery)**
- URL：https://www.usb.org/usb-charger-pd
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：USB Type-C/PD 的扩展功率范围可到 240W，合规和认证标识需对应测试/Integrators List；这不构成使用任意 240W 适配器替换 DGX Spark 原装电源的许可，后者仍受 H07/H08 的整机要求约束。

### [HX04] NVM Express SMART、错误与耐久解释

- 标题：**Features for Error Reporting, SMART, Log Pages, Failures and Management Capabilities in NVMe Architectures**
- URL：https://nvmexpress.org/resource/features-for-error-reporting-smart-log-pages-failures-and-management-capabilities-in-nvme-architectures/
- 访问日期：2026-08-04
- 来源等级：A2（标准组织解释材料）
- 支持的验证主张：Critical Warning、media/data integrity errors、unsafe shutdowns、power-on hours、Percentage Used、available spares、persistent event/telemetry 是不同字段；单一“健康百分比”不能替代完整基线与趋势。

### [HX05] NVMe Base Specification 2.0a

- 标题：**NVM Express Base Specification, Revision 2.0a**
- URL：https://nvmexpress.org/wp-content/uploads/NVMe-NVM-Express-2.0a-2021.07.26-Ratified.pdf
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：SMART/Health Information Log 的标准字段语义；Percentage Used 是厂商特定耐久估计，不能被当成精确寿命倒计时。新控制器可能实现更新规范，现场应记录实际 identify/log 支持。

### [HX06] linux-nvme/nvme-cli

- 标题：**NVMe management command line interface**
- URL：https://github.com/linux-nvme/nvme-cli
- 访问日期：2026-08-04
- 来源等级：A1（Linux NVMe 官方工具项目）
- 支持的验证主张：`nvme list`、`id-ctrl`、`smart-log`、错误/日志读取与 JSON 输出可用于可重复盘点；破坏性 format/sanitize 命令不属于常规验收，必须隔离并单独授权。

### [HX07] fio 文档

- 标题：**fio — Flexible I/O tester documentation**
- URL：https://fio.readthedocs.io/en/latest/fio_doc.html
- 访问日期：2026-08-04
- 来源等级：A1（项目正式文档）
- 支持的验证主张：I/O 结果依赖 engine、block size、iodepth、numjobs、direct、runtime、ramp、读写混合、文件大小和输出格式；不记录 job file 的“顺序读速度”不可复现。写测试具有数据破坏和磨损风险。

### [HX08] iperf3 文档

- 标题：**iperf3 documentation / Invoking iperf3**
- URL：https://software.es.net/iperf/
- URL：https://software.es.net/iperf/invoking.html
- 访问日期：2026-08-04
- 来源等级：A1（ESnet/LBNL 项目文档）
- 支持的验证主张：iperf3 是主动 IP 网络测量工具；可记录 JSON、正向、`-R` 反向、`--bidir` 双向、并行流、绑定接口与服务器端输出；zero-copy/affinity 属显式的极端优化，必须在报告中标明。

### [HX09] Linux 网络接口统计

- 标题：**Interface statistics — The Linux Kernel documentation**
- URL：https://docs.kernel.org/networking/statistics.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：`ip -s`、rtnl、ethtool 标准组和驱动自定义统计的来源不同；错误统计可能存在端口级/主机侧范围差异；应比较负载前后增量，而非只看一次绝对值。

### [HX10] mlx5 ethtool counters

- 标题：**Ethtool counters — Linux mlx5 driver documentation**
- URL：https://docs.kernel.org/networking/device_drivers/ethernet/mellanox/mlx5/counters.html
- 访问日期：2026-08-04
- 来源等级：A1（NVIDIA/内核驱动文档）
- 支持的验证主张：mlx5 计数器按物理端口、VF/PF、优先级、流量和错误分组；某些错误递增提示 NIC、link 或网络问题，`ethtool -S` 通常比汇总接口统计更细。字段集合随驱动/固件变化，判据应基于可解释增量。

### [HX11] NVIDIA nccl-tests 与性能解释

- 标题：**NVIDIA/nccl-tests**
- URL：https://github.com/NVIDIA/nccl-tests
- 标题：**Performance reported by NCCL tests**
- URL：https://github.com/NVIDIA/nccl-tests/blob/master/doc/PERFORMANCE.md
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：多节点构建需 MPI；测试覆盖 correctness 和 performance；消息范围、迭代、warmup、datatype、rank 统计需固定；`algbw` 与按 collective 数据移动量换算的 `busbw` 不是同一列，不能直接与单口线速混读。

### [HX12] ECMA-74 与 ECMA-109

- 标题：**ECMA-74 — Measurement of Airborne Noise emitted by Information Technology and Telecommunications Equipment**
- URL：https://ecma-international.org/publications-and-standards/standards/ecma-74/
- 版本：22nd edition，2025-12
- 标题：**ECMA-109 — Declared noise emission values of information technology and telecommunications equipment**
- URL：https://ecma-international.org/publications-and-standards/standards/ecma-109/
- 版本：11th edition，2025-06
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：声功率、操作者位置声压和统计验证加数是不同量；正式声明需按规定安装、操作、环境和采样方法。普通手机声级计只能做场地内相对筛查，不能宣称复现/推翻厂商 ECMA 声学声明。

### [HX13] Linux PSI

- 标题：**PSI — Pressure Stall Information**
- URL：https://docs.kernel.org/accounting/psi.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：`/proc/pressure/{cpu,memory,io}` 提供因资源压力而停顿的时间比例；它比“剩余内存”更能描述 UMA 压力下任务是否实际等待，适合与延迟、swap 和 OOM 时间线关联。

### 使用限制

1. `HX` 来源定义的是工具/标准的测量语义，不保证某台 DGX Spark 的结果。
2. 手册中的默认判据优先采用“基线无新增错误、结果可重复、无非预期重启/掉盘/OOM”等相对门槛；没有官方下限时不虚构固定吞吐。
3. 需要改变供电、断链、满盘、写盘、固件、安全启动或恢复介质的实验，必须在可丢弃数据、维护窗口和现场监护条件下执行。
4. USB-IF、ECMA、NVM Express 的正式合规/声明需要合格设备与方法；本手册中的低成本筛查不能冒充认证。


## NVIDIA GPU 平台专题来源台账

> 访问日期：2026-08-04（Asia/Shanghai）<br>
> 本账本服务于 GPU 架构、规格、内存、机柜、PCIe/NVLink、RDMA 与 NCCL 七篇专题。正文以 `[NPxx]` 引用。除 PCIe、CXL 等开放标准的规范组织外，产品参数和实现行为优先采用 NVIDIA 官方文档；新闻稿中的未来时间表与性能倍数只按厂商声明处理。

### 证据等级与使用规则

- **A1**：官方编程指南、架构白皮书、用户指南、数据表、规范组织资料；可支持明确机制和规格。
- **A2**：官方技术博客、参考架构、产品页；可解释设计与部署口径，营销性倍数不作为独立实测。
- **A3**：官方新闻稿与路线图；只支持“厂商在该日期披露了什么”，不证明尚未交付产品的最终规格。
- **A4**：NVIDIA 官方开源仓库；适合支持工具用法、测试指标和实现入口，具体发行版仍应对照 Release Notes。

### 架构与兼容性

#### [NP01] CUDA Toolkit、驱动与 GPU 架构矩阵

- URL：https://docs.nvidia.com/datacenter/tesla/drivers/latest/cuda-toolkit-driver-and-architecture-matrix.html
- 等级：A1
- 支持：Fermi 至 Blackwell 的 Compute Capability、CUDA 工具链支持边界和驱动分支寿命。

#### [NP02] CUDA Programming Guide：Compute Capabilities

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/05-appendices/compute-capabilities.html
- 等级：A1
- 支持：Compute Capability 的定义、架构/家族特定目标与后缀；CC 不等于 CUDA 版本。

#### [NP03] NVIDIA Fermi Compute Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/about-us/documents/Fermi_Compute_Architecture_Whitepaper.pdf
- 等级：A1
- 支持：Fermi SM、统一 L2、ECC、GigaThread 与并发内核等代际特征。

#### [NP04] NVIDIA Kepler GK110 Architecture Whitepaper

- URL：https://www.nvidia.com/content/PDF/kepler/NVIDIA-Kepler-GK110-Architecture-Whitepaper.pdf
- 等级：A1
- 支持：Kepler SMX、Hyper-Q、Dynamic Parallelism 与功耗效率方向。

#### [NP05] NVIDIA Maxwell GM204 Architecture Whitepaper

- URL：https://international.download.nvidia.com/geforce-com/international/pdfs/GeForce_GTX_980_Whitepaper_FINAL.PDF
- 等级：A1
- 支持：Maxwell SMM 的分区、调度与能效变化；该白皮书是 GM204 图形产品口径。

#### [NP06] NVIDIA Tesla P100 / Pascal GP100 Whitepaper

- URL：https://images.nvidia.com/content/pdf/tesla/whitepaper/pascal-architecture-whitepaper.pdf
- 等级：A1
- 支持：GP100、HBM2、第一代 NVLink、统一内存寻址与 FP16。

#### [NP07] NVIDIA Tesla V100 / Volta Architecture Whitepaper

- URL：https://images.nvidia.com/content/volta-architecture/pdf/volta-architecture-whitepaper.pdf
- 等级：A1
- 支持：Volta Tensor Core、独立线程调度、HBM2 与第二代 NVLink。

#### [NP08] NVIDIA Turing GPU Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/design-visualization/technologies/turing-architecture/NVIDIA-Turing-Architecture-Whitepaper.pdf
- 等级：A1
- 支持：Turing RT Core、Tensor Core、INT/FP 并发与缓存层级变化。

#### [NP09] NVIDIA A100 Tensor Core GPU Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/data-center/nvidia-ampere-architecture-whitepaper.pdf
- 等级：A1
- 支持：Ampere TF32、结构化稀疏、第三代 Tensor Core、MIG、HBM2e 与 NVLink 3。

#### [NP10] NVIDIA H100 Tensor Core GPU Architecture Whitepaper

- URL：https://resources.nvidia.com/en-us-tensor-core/nvidia-h100-tensor-core-gpu-architecture
- 等级：A1
- 支持：Hopper Transformer Engine、FP8、DPX、TMA、Thread Block Cluster、MIG 与 NVLink 4。

#### [NP11] NVIDIA Blackwell Architecture

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 等级：A2
- 支持：第二代 Transformer Engine、第五代 NVLink、RAS、机密计算和 Blackwell 家族级能力。

#### [NP12] NVIDIA Rubin Platform Announcement

- URL：https://nvidianews.nvidia.com/news/rubin-platform-ai-supercomputer
- 等级：A3
- 支持：Vera CPU、Rubin GPU、NVLink 6、ConnectX-9、BlueField-4、Spectrum-6 的平台级披露与 NVIDIA 公布的时间表。

#### [NP13] CUDA Programming Guide：Introduction

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/01-introduction/introduction.html
- 等级：A1
- 支持：CUDA 于 2006 年推出及 CUDA 编程模型的基本定位。

### 代表产品规格

#### [NP14] Tesla K40 GPU Accelerator Board Specification

- URL：https://www.nvidia.com/content/PDF/kepler/Tesla-K40-Active-Board-Spec-BD-06949-001_v03.pdf
- 等级：A1
- 支持：K40 板卡、显存、带宽、功耗与接口规格。

#### [NP15] Tesla P100 Data Sheet

- URL：https://images.nvidia.com/content/tesla/pdf/nvidia-tesla-p100-datasheet.pdf
- 等级：A1
- 支持：P100 PCIe/SXM2 的显存、带宽、精度与互连规格差异。

#### [NP16] Tesla V100 Data Sheet

- URL：https://images.nvidia.com/content/technologies/volta/pdf/tesla-v100-datasheet-letter-fnl-web.pdf
- 等级：A1
- 支持：V100 PCIe/SXM2 的 HBM2、Tensor 性能、NVLink 与功耗。

#### [NP17] NVIDIA T4 Data Sheet

- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/Data-Center/tesla-t4/t4-tensor-core-product-brief.pdf
- 等级：A1
- 支持：T4 的 16GB GDDR6、70W、PCIe 与推理精度能力。

#### [NP18] NVIDIA A100 Tensor Core GPU Data Sheet

- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/Data-Center/a100/pdf/nvidia-a100-datasheet-nvidia-us-2188504-web.pdf
- 等级：A1
- 支持：A100 40GB/80GB、PCIe/SXM、HBM2e、MIG、NVLink 与功耗口径。

#### [NP19] NVIDIA H100 Tensor Core GPU Data Sheet

- URL：https://resources.nvidia.com/en-us-tensor-core/nvidia-h100-datasheet
- 等级：A1
- 支持：H100 PCIe/SXM/NVL 的 HBM、带宽、功耗、NVLink 与精度规格。

#### [NP20] NVIDIA H200 Tensor Core GPU

- URL：https://www.nvidia.com/en-us/data-center/h200/
- 等级：A1
- 支持：H200 141GB HBM3e、4.8TB/s 级带宽及 HGX/DGX 形态。

#### [NP21] NVIDIA Blackwell GPU / B200

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 等级：A2
- 支持：B200 家族能力、第五代 NVLink、Transformer Engine 与数据中心系统语境。

#### [NP22] NVIDIA Blackwell Ultra / B300

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-ultra/
- 等级：A2
- 支持：B300/Blackwell Ultra 的公开显存与推理精度方向；动态产品规格需按访问日期理解。

#### [NP23] NVIDIA DGX Spark Hardware Overview

- URL：https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 等级：A1
- 支持：GB10 的 CPU/GPU、128GB LPDDR5x 一致性统一内存、带宽、端口和功耗。

#### [NP24] Data Center GPU Line Card

- URL：https://resources.nvidia.com/en-us-data-center-overview/data-center-gpu-line-card
- 等级：A1
- 支持：现售数据中心 GPU 的形态、容量与定位交叉核验。

### 内存、互连与数据路径

#### [NP25] CUDA Programming Guide：Memory Spaces

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/03-advanced/memory-spaces.html
- 等级：A1
- 支持：寄存器、local、shared、global、constant、texture 等 CUDA 内存空间与作用域。

#### [NP26] CUDA C++ Best Practices Guide：Memory Optimizations

- URL：https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html
- 等级：A1
- 支持：合并访问、共享内存、有效带宽、固定页内存与数据传输优化。

#### [NP27] CUDA Programming Guide：Unified Memory

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/04-special-topics/unified-memory.html
- 等级：A1
- 支持：托管内存、页迁移、按需访问、预取与超额订阅的语义。

#### [NP28] Grace Hopper Superchip Architecture In-Depth

- URL：https://developer.nvidia.com/blog/nvidia-grace-hopper-superchip-architecture-in-depth/
- 等级：A2
- 支持：NVLink-C2C、CPU/GPU 一致性内存、Hopper HBM 与 Grace LPDDR 的地址访问路径。

#### [NP29] NVIDIA Multi-Instance GPU User Guide

- URL：https://docs.nvidia.com/datacenter/tesla/mig-user-guide/index.html
- 等级：A1
- 支持：MIG 对计算、显存、缓存和带宽资源的隔离与受支持产品边界。

#### [NP30] NVIDIA NVLink

- URL：https://www.nvidia.com/en-us/data-center/nvlink/
- 等级：A2
- 支持：NVLink/NVSwitch 的代际定位、域规模和厂商带宽口径。

#### [NP31] NVIDIA NVLink-C2C

- URL：https://www.nvidia.com/en-us/data-center/nvlink-c2c/
- 等级：A2
- 支持：芯粒间/CPU-GPU 一致性互连及与 PCIe 的功能边界。

#### [NP32] CUDA for Tegra：I/O Coherency and Unified Memory

- URL：https://docs.nvidia.com/cuda/cuda-for-tegra-appnote/index.html
- 等级：A1
- 支持：集成 GPU/SoC 上的一致性、缓存与内存类型注意事项；不能无条件外推到离散 GPU。

#### [NP33] PCI Express Base Specification Overview

- URL：https://pcisig.com/pci-express-6.0-specification
- 等级：A1
- 支持：PCIe 代际、链路与协议开销的规范组织口径。

#### [NP34] Compute Express Link Specifications

- URL：https://computeexpresslink.org/cxl-specification/
- 等级：A1
- 支持：CXL.io、CXL.cache、CXL.mem 的标准角色；不证明任一 NVIDIA 产品实现了全部协议。

#### [NP35] NVIDIA GPUDirect RDMA Documentation

- URL：https://docs.nvidia.com/cuda/gpudirect-rdma/index.html
- 等级：A1
- 支持：第三方 PCIe 设备直接访问 GPU 显存、内存注册、BAR、拓扑与同步语义。

#### [NP36] NVIDIA GPUDirect Storage Overview Guide

- URL：https://docs.nvidia.com/gpudirect-storage/overview-guide/index.html
- 等级：A1
- 支持：存储到 GPU 的直接数据路径、cuFile、兼容路径与回退边界。

#### [NP37] CUDA Runtime API：Peer Device Memory Access

- URL：https://docs.nvidia.com/cuda/cuda-runtime-api/group__CUDART__PEER.html
- 等级：A1
- 支持：CUDA P2P 能力查询、启用、限制与错误语义。

#### [NP38] NVIDIA System Management Interface Documentation

- URL：https://docs.nvidia.com/deploy/nvidia-smi/index.html
- 等级：A1
- 支持：`nvidia-smi topo`、链路、设备状态与拓扑观测入口。

### 机柜与数据中心系统

#### [NP39] NVIDIA DGX GB Rack Scale Systems User Guide：Hardware

- URL：https://docs.nvidia.com/dgx/dgxgb200-user-guide/hardware.html
- 等级：A1
- 支持：GB200/GB300 NVL72 的计算托盘、NVLink 交换托盘、背板、供电、液冷、管理与托盘网络组成。

#### [NP40] NVIDIA DGX GB Rack Scale Systems User Guide

- URL：https://docs.nvidia.com/dgx/dgxgb200-user-guide/index.html
- 等级：A1
- 支持：单 NVL72 与八机柜 SuperPOD 的系统边界、运维和软件栈导航。

#### [NP41] NVIDIA GB300 NVL72 Enterprise Reference Architecture：Components

- URL：https://docs.nvidia.com/enterprise-reference-architectures/nvl72-ai-factory/latest/components.html
- 等级：A2
- 支持：GB300 NVL72 的机柜功耗、显存、ConnectX-8、BlueField-3、NVSwitch 和网络角色。

#### [NP42] NVIDIA GB300 NVL72 Enterprise Reference Architecture：Logical Network

- URL：https://docs.nvidia.com/enterprise-reference-architectures/nvl72-ai-factory/latest/network-logical-architecture.html
- 等级：A2
- 支持：东西向计算网、南北向客户/存储网、管理网与多平面设计。

#### [NP43] NVIDIA DGX SuperPOD Reference Architecture

- URL：https://docs.nvidia.com/dgx-superpod/reference-architecture-scalable-infrastructure-h100/latest/index.html
- 等级：A2
- 支持：传统 DGX/HGX 节点、计算 fabric、存储 fabric、管理网络与扩展单元设计。

#### [NP44] NVIDIA Mission Control Systems Administration Guide

- URL：https://docs.nvidia.com/mission-control/docs/systems-administration-guide/latest/overview.html
- 等级：A1
- 支持：DGX B200、GB200、GB300 的集群管理、控制平面与故障恢复范围。

#### [NP45] NVIDIA Data Center GPU Manager Documentation

- URL：https://docs.nvidia.com/datacenter/dcgm/latest/index.html
- 等级：A1
- 支持：GPU 健康、诊断、遥测、策略与集群观测能力。

### RDMA、InfiniBand、RoCE 与网络适配器

#### [NP46] NVIDIA GPUDirect RDMA Design Considerations

- URL：https://docs.nvidia.com/cuda/gpudirect-rdma/index.html#design-considerations
- 等级：A1
- 支持：PCIe 拓扑距离、IOMMU、内存钉住、同步和注册缓存等设计约束。

#### [NP47] NVIDIA DOCA RDMA Programming Guide

- URL：https://docs.nvidia.com/doca/archive/3-1-0/doca-rdma/index.html
- 等级：A1
- 支持：RDMA 资源、内存映射、连接、任务与完成语义。

#### [NP48] NVIDIA MLNX_OFED Documentation

- URL：https://docs.nvidia.com/networking/display/mlnxofedv24103250
- 等级：A1
- 支持：Verbs、RoCE、InfiniBand、驱动与用户态栈的官方实现入口。

#### [NP49] NVIDIA RoCE Documentation

- URL：https://docs.nvidia.com/networking/display/mlnxofedv24103250/rdma+over+converged+ethernet+(roce)
- 等级：A1
- 支持：RoCE v1/v2、GID、优先级、ECN/PFC 与配置观测。

#### [NP50] NVIDIA InfiniBand Architecture Overview

- URL：https://docs.nvidia.com/networking/display/ibdiagnetutilityv2250/infiniband+architecture+overview
- 等级：A1
- 支持：HCA、交换机、子网管理、LID/GID 与 InfiniBand fabric 基本角色。

#### [NP51] NVIDIA ConnectX-7 SmartNIC

- URL：https://www.nvidia.com/en-us/networking/ethernet/connectx-7/
- 等级：A1
- 支持：ConnectX-7 的 Ethernet/InfiniBand、速率、RDMA、GPUDirect 与卸载能力。

#### [NP52] NVIDIA ConnectX-8 SuperNIC

- URL：https://www.nvidia.com/en-us/networking/ethernet/connectx-8/
- 等级：A1
- 支持：ConnectX-8 的 800Gb/s 级网络、RoCE、GPUDirect、拥塞控制和遥测能力。

#### [NP53] NVIDIA BlueField-3 DPU

- URL：https://www.nvidia.com/en-us/networking/products/data-processing-unit/
- 等级：A1
- 支持：BlueField-3 的 DPU、网络/存储/安全卸载定位；与纯计算 HCA 的职责区分。

#### [NP54] NVIDIA SHARP In-Network Computing

- URL：https://docs.nvidia.com/networking/display/sharpv311
- 等级：A1
- 支持：聚合运算卸载、SHARP manager/daemon 与支持条件；不等同于任意 NCCL 作业自动启用。

### NCCL 与集合通信

#### [NP55] NVIDIA NCCL Documentation

- URL：https://docs.nvidia.com/deeplearning/nccl/
- 等级：A1
- 支持：当前 NCCL 发行说明、安装指南和用户指南入口。

#### [NP56] NCCL User Guide：Collective Operations

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/collectives.html
- 等级：A1
- 支持：AllReduce、Broadcast、Reduce、AllGather、ReduceScatter、AlltoAll、Gather、Scatter 等语义。

#### [NP57] NCCL User Guide：Environment Variables

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/env.html
- 等级：A1
- 支持：网络、P2P、算法、协议、调试与 RAS 环境变量；版本适用性以当前文档为准。

#### [NP58] NCCL User Guide：Troubleshooting

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting.html
- 等级：A1
- 支持：GPU Direct、ACS、ATS、共享内存、容器拓扑、网络选择与故障诊断。

#### [NP59] NCCL User Guide：RAS

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting/ras.html
- 等级：A1
- 支持：NCCL 2.24 起的 RAS 健康查询、默认地址、状态与异常解释；2.29 起监控模式。

#### [NP60] NVIDIA nccl-tests

- URL：https://github.com/NVIDIA/nccl-tests
- 等级：A4
- 支持：集合通信性能测试、`algbw`/`busbw` 输出和多进程启动方式。

#### [NP61] NCCL User Guide：Communicator Creation and Error Handling

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/communicators.html
- 等级：A1
- 支持：communicator 生命周期、异步错误、abort/finalize 及多 communicator 注意事项。

#### [NP62] NCCL User Guide：Quality of Service

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/communicators.html#quality-of-service
- 等级：A1
- 支持：traffic class、QoS 与 communicator 配置边界。

#### [NP63] NCCL User Guide：GPU Troubleshooting

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting/gpu_troubleshooting.html
- 等级：A1
- 支持：本机 P2P、GPUDirect RDMA、DMA-BUF、ACS/ATS 与 `/sys` 拓扑发现。

#### [NP64] NCCL API Reference

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/api.html
- 等级：A1
- 支持：NCCL API、数据类型、操作符、group semantics 和错误码。


## NVIDIA DGX Spark 软件栈、开发运维与工作流：来源台账

> 访问日期统一为 **2026-08-04（Asia/Shanghai）**。本文采用“主张—来源”编号：正文中的 `[Sxx]` 对应本表。除非另有说明，A 级为 NVIDIA 官方产品文档、官方开发门户或 NVIDIA 官方仓库；B 级为相关开源项目/发行版的一手文档；C 级为社区资料，只能证明“有人做过”，不能证明 NVIDIA 支持；D 级为作者推导、操作建议或待实机验证内容。动态页面、容器标签和支持矩阵可能变化，部署当天必须复核。

### 1. NVIDIA 官方产品与运维资料（A级）

#### S01 — DGX Spark User Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark/index.html
- 来源等级：A（NVIDIA 官方产品手册）
- 支持主张：用户指南目录与产品软件入口；本地/远程使用方式；更新、恢复、软件和支持文档的权威索引。
- 使用边界：网页持续更新，不能把某次抓取到的版本号永久固化。

#### S02 — DGX Spark Release Notes

- URL: https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 来源等级：A
- 支持主张：截至访问日 Founders Edition 当前栈为 DGX OS 7.5.0、驱动 580.159.03、CUDA Toolkit 13.0.2、Canonical Kernel 6.17；2026 年各次 OTA 的新增与修复；合作伙伴 GB10 系统更新节奏可能不同。
- 使用边界：版本表仅明确适用于 Founders Edition；写作后的新版本应以在线表为准。

#### S03 — Initial Setup - First Boot

- URL: https://docs.nvidia.com/dgx/dgx-spark/first-boot.html
- 来源等级：A
- 支持主张：本地显示器与网络 appliance 两种首次配置路径；初次安装需要稳定网络、可能多次重启、安装过程中不得断电；完成后可用 NVIDIA Sync、SSH、远程桌面或本地方式访问。

#### S04 — DGX Dashboard

- URL: https://docs.nvidia.com/dgx/dgx-spark/dgx-dashboard.html
- 来源等级：A
- 支持主张：Dashboard 提供指标、更新、设置及集成 JupyterLab；JupyterLab 按工作目录创建虚拟环境；用户端口记录在 `/opt/nvidia/dgx-dashboard-service/jupyterlab_ports.yaml`；远程访问可用 NVIDIA Sync 或 SSH 隧道，Dashboard 默认本地端口 11000。

#### S05 — DGX OS

- URL: https://docs.nvidia.com/dgx/dgx-spark/dgx-os.html
- 来源等级：A
- 支持主张：DGX OS 是 Ubuntu 基础上的 NVIDIA 测试/优化系统；提供驱动、平台配置、安全更新；Spark 的恢复流程不同于企业 DGX，不能使用 Enterprise Download Center 的通用 DGX OS ISO；发布节奏与支持说明。

#### S06 — NVIDIA Container Runtime for Docker on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/nvidia-container-runtime-for-docker.html
- 来源等级：A
- 支持主张：NVIDIA Container Toolkit 与 Docker 集成预装；`--gpus all` 暴露 GPU；官方 CUDA 容器验证命令；runtime、权限及驱动/容器不匹配诊断。

#### S07 — NGC on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/ngc.html
- 来源等级：A
- 支持主张：Spark 需要 ARM64 版 NGC CLI；NIM 使用 NGC Personal API Key 并以 `$oauthtoken` 登录；不是所有 NIM 都有 Spark profile；固定容器标签、外置数据卷、密钥保护等最佳实践。

#### S08 — OS and Component Update Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark/os-and-component-update.html
- 来源等级：A
- 支持主张：首选 DGX Dashboard 更新；手工路径为 `apt update/dist-upgrade`、`fwupdmgr refresh/upgrade` 和重启；更新前稳定供电、保存工作、准备恢复方案并选择维护窗口；Founders Edition 限定。

#### S09 — System Recovery

- URL: https://docs.nvidia.com/dgx/dgx-spark/system-recovery.html
- 来源等级：A
- 支持主张：Founders Edition 恢复介质为 NVIDIA 提供的 `tar.gz`，不是 ISO；需至少 16GB U 盘、本地显示器和有线键盘；恢复会彻底擦除内置 SSD；OEM 系统须使用厂商介质。

#### S10 — DGX Spark Known Issues

- URL: https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 来源等级：A
- 支持主张：iGPU 的 `nvidia-smi` 可能显示 `Memory-Usage: Not Supported`；UMA 中 `cudaMemGetInfo` 不包含可从 swap/页缓存回收的潜在内存；调试时可在停止工作负载后清页缓存；系统 CUDA 版本与硬件经该次系统更新验证，最新框架性能通常通过 NGC 容器提供。

#### S11 — Spark Stacking / ConnectX-7 Networking

- URL: https://docs.nvidia.com/dgx/dgx-spark/spark-clustering.html
- 来源等级：A
- 支持主张：物理 QSFP/CX-7 连接注意事项；连接多台 Spark 的官方入口；可在验证后扩展至 Slurm、Kubernetes、Docker 或 Singularity 等编排。

#### S12 — Connect Two Sparks Playbook

- URL: https://build.nvidia.com/spark/connect-two-sparks/stacked-sparks
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/connect-two-sparks/README.md
- 来源等级：A（NVIDIA 官方开发门户及官方仓库）
- 支持主张：相同用户名、QSFP 物理连接、`ibdev2netdev` 识别 Up 接口、netplan/临时 IP 配置、双向免密 SSH、验证和回滚步骤；200GbE 直连的工作流。
- 使用边界：接口名必须以本机输出为准，不能照抄示例；修改 netplan 前必须保留带外/管理网访问。

#### S13 — Connect Multiple DGX Spark through a Switch

- URL: https://build.nvidia.com/spark/multi-sparks-through-switch
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-sparks-through-switch/README.md
- 来源等级：A
- 支持主张：四节点经支持的交换机连接、链路协商、DHCP/静态地址、SSH、NCCL 测试与回滚；用于说明两机之外的扩展路径。

#### S14 — vLLM for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/vllm/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vllm/README.md
- 来源等级：A（具体框架由上游维护，但该配方是 NVIDIA 针对 Spark 发布）
- 支持主张：NGC vLLM 容器、单机 OpenAI 兼容服务、健康检查；两机使用 QSFP、Ray、NCCL 与 tensor parallel；405B 量化示例只适合实验且缺乏生产内存余量；多节点/交换机配方。
- 使用边界：容器标签与模型矩阵变化很快；文档本身要求从 NGC Catalog 选择最新兼容标签，正文不得把示例标签冒充永久最新版。

#### S15 — TensorRT-LLM for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/trt-llm/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/trt-llm/README.md
- 来源等级：A
- 支持主张：NGC TensorRT-LLM 容器验证、单机 quickstart、OpenAI API、多模态及两机 OpenMPI/tensor-parallel 工作流；持久 Hugging Face 缓存、`--ipc=host` 和 ulimit 前提。

#### S16 — Fine-tune with PyTorch on DGX Spark

- URL: https://build.nvidia.com/spark/pytorch-fine-tune/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/pytorch-fine-tune/README.md
- 来源等级：A
- 支持主张：PyTorch 容器、全量 SFT、LoRA、QLoRA 脚本；batch、序列长度、梯度累积/检查点、LoRA rank、输出目录等参数；两机 Docker Swarm/FSDP 示例。
- 使用边界：示例脚本是学习/验证配方，不等于任意数据、任意模型均经企业支持。

#### S17 — Fine-tune with NeMo on DGX Spark

- URL: https://build.nvidia.com/spark/nemo-fine-tune/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nemo-fine-tune/README.md
- 来源等级：A
- 支持主张：NeMo AutoModel 容器、ARM64 优化 recipe、LoRA/QLoRA、检查点验证、发布到 Hugging Face；ARM64 缺包时从源码构建的故障提示。

#### S18 — RAG Application in AI Workbench

- URL: https://build.nvidia.com/spark/rag-ai-workbench/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/rag-ai-workbench/README.md
- 来源等级：A
- 支持主张：在 Spark 上安装 AI Workbench、克隆可复现 RAG 项目、配置所需 API key、运行与清理；作为“托管项目环境”示例。

#### S19 — Multi-modal Inference

- URL: https://build.nvidia.com/spark/multi-modal-inference
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-modal-inference/README.md
- 来源等级：A
- 支持主张：TensorRT 容器中运行 FLUX.1 与 SDXL 的图像推理、输出校验、缓存清理；作为多模态/生成视觉工作流的官方配方。

#### S20 — llama.cpp on DGX Spark

- URL: https://build.nvidia.com/spark/llama-cpp/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/llama-cpp/README.md
- 来源等级：A
- 支持主张：以 `GGML_CUDA=ON`、`CMAKE_CUDA_ARCHITECTURES=121a-real` 为 GB10 编译 llama.cpp；GGUF、全 GPU offload、OpenAI 兼容服务器、健康检查、MTP 示例和清理。

#### S21 — Ollama on DGX Spark

- URL: https://build.nvidia.com/spark/ollama
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/ollama/README.md
- 来源等级：A
- 支持主张：在 Spark 检查/安装 Ollama、拉取模型、通过 NVIDIA Sync 的 SSH 隧道访问 API、验证与回滚。

#### S22 — Open WebUI with Ollama

- URL: https://build.nvidia.com/spark/open-webui
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/open-webui/README.md
- 来源等级：A
- 支持主张：远程 Spark 与桌面 Spark 的 Open WebUI 容器、持久卷、NVIDIA Sync 自定义应用/隧道、管理员初始化与清理。

#### S23 — NIM on Spark

- URL: https://build.nvidia.com/spark/nim-llm
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nim-llm/README.md
- 来源等级：A
- 支持主张：NGC 鉴权、选择带 Spark profile 的 NIM、模型缓存、启动容器、OpenAI 风格端点验证；生产需对应 NVIDIA AI Enterprise 权利与支持生命周期。

#### S24 — NCCL for Multiple Sparks

- URL: https://build.nvidia.com/spark/nccl
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nccl/README.md
- 来源等级：A
- 支持主张：两、三、四台 Spark 构建指定 NCCL 与 nccl-tests，绑定管理网和 CX-7 数据网，运行 all_gather 并诊断接口/SSH/库问题；三节点 ring 配方。

#### S25 — Optimized JAX on DGX Spark

- URL: https://build.nvidia.com/spark/jax
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/jax/README.md
- 来源等级：A
- 支持主张：ARM64/GPU 前提检查、基于容器构建 JAX 环境、marimo 示例与性能验证。

#### S26 — SGLang for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/sglang
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/sglang/README.md
- 来源等级：A
- 支持主张：CUDA 13 兼容容器、服务启动、curl/Python 客户端、日志与清理；模型须按支持矩阵选配。

#### S27 — NVIDIA/dgx-spark-playbooks

- URL: https://github.com/NVIDIA/dgx-spark-playbooks
- 本次审阅提交：`1fb66f059ee427c5a3678b3117ef73aab042b458`（2026-07-29，`chore: Regenerate all playbooks`）
- 来源等级：A
- 支持主张：NVIDIA 维护的 Spark 操作配方集合；涵盖框架、推理、微调、RAG、网络、可视化、机器人与代理等。
- 使用边界：仓库是持续变化的示例集合，固定提交用于可复现引用，实际部署仍应看默认分支最新修订。

#### S28 — NVIDIA DGX Spark Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/index.html
- 来源等级：A
- 支持主张：ARM64、UMA、构建系统、指令集、CUDA 与优化的权威迁移索引。

#### S29 — Dependencies & Tools — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/dependencies.html
- 来源等级：A
- 支持主张：Spark 支持矩阵与最低版本；截至页面标注日期 CUDA Toolkit 13.0、Container Toolkit 1.17.7、cuDNN 9.11、TensorRT 10.14.1、TensorRT-LLM 1.2、NCCL 2.28.9-1 等为支持项；cuCIM、CV-CUDA、HPC SDK、DOCA 等在该表中标为不支持。
- 使用边界：必须以访问时在线表为准；“No”不能推导为永远不可能，只表示该矩阵当前不支持。

#### S30 — DGX Spark Software Stack — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/software-requirements.html
- 来源等级：A
- 支持主张：Ubuntu 24.04 基础、桌面/无头模式、驱动、Docker/容器、CUDA/NCCL/TensorRT、开发工具、数据科学栈、UEFI/固件与安全组件的整体结构。
- 使用边界：页面部分描述是发布/移植规格，具体运行版本应让位于 Release Notes。

#### S31 — Setup and Build Systems — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/compilation.html
- 来源等级：A
- 支持主张：本机 CMake 可自动发现预装 CUDA；DGX Spark CUDA 架构目标 `121-real`；x86_64 到 arm64 SBSA 的容器化交叉编译流程和 `file` 验证。

#### S32 — Optimization for DGX Spark — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/optimization.html
- 来源等级：A
- 支持主张：先 profile 后优化、建立可复现微基准、关注混合 P/E 核调度与缓存局部性；ARMv9.2、`-march=native` 与新编译器 `-mcpu=gb10`；UMA 内存报告不能只看 `cudaMemGetInfo`。

#### S33 — ARM CPU Architecture — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/cpu.html
- 来源等级：A
- 支持主张：从 x86_64 迁移时需处理 ARM 指令集、弱内存序及原子/并发代码问题；正确同步的程序应保持语义，依赖 x86 偶然强序的缺陷可能暴露。

#### S34 — Enterprise Lifecycle Integration

- URL: https://docs.nvidia.com/dgx/dgx-spark/enterprise-fleet-lifecycle.html
- 来源等级：A
- 支持主张：资产、硬件、固件、驱动与软件 inventory；结构化 JSON；fleet 生命周期；cloud-init 初始供应；企业平台 wrapper 的责任边界。

#### S35 — Custom Installation with cloud-init

- URL: https://docs.nvidia.com/dgx/dgx-spark/enterprise-custom-install.html
- 来源等级：A
- 支持主张：BaseOS/FastOS 定制、OEMDATA、USB/PXE、本地 APT 与固件镜像、隔离网供应；首次启动时介质必须持续可用且不能断电。

#### S36 — PXE Boot Setup

- URL: https://docs.nvidia.com/dgx/dgx-spark/pxe.html
- 来源等级：A
- 支持主张：AArch64 PXE 启动器、TFTP/HTTP/DHCP 要件、`grubnetaa64.efi.signed`、安装器参数、Secure Boot 的处理；文档是参考而非完整企业 DHCP/TFTP 教程。

#### S37 — UEFI Settings / Secure Boot

- URL: https://docs.nvidia.com/dgx/dgx-spark/uefi-settings.html
- 补充：https://docs.nvidia.com/dgx/dgx-spark-uefi/security-tab.html
- 来源等级：A
- 支持主张：Secure Boot 默认开启及其生效条件；Wi-Fi/蓝牙禁用；USB/PXE；若保留 Secure Boot，PXE bootloader 需正确注册。

#### S38 — NVIDIA Nsight on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/nsight.html
- 来源等级：A
- 支持主张：Nsight Systems 做整机时间线，Nsight Compute 做 CUDA kernel 级分析；工具版本与平台支持须从对应开发者页面取得。

#### S39 — Get the Right Support / Field Diagnostics

- URL: https://docs.nvidia.com/dgx/dgx-spark/support.html
- 来源等级：A
- 支持主张：硬件支持、AI Enterprise—DGX Spark 权利边界；Field Diagnostic 的 ARM64 软件包、安装、运行、Secure Boot 前提、约 30 分钟时长和日志/RMA 用途。

### 2. NVIDIA 平台与上游项目一手资料（B级）

#### S40 — NVIDIA AI Workbench Overview

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/overview/introduction.html
- 来源等级：B+（NVIDIA 官方工具文档，但不是 Spark 专属支持矩阵）
- 支持主张：项目由 Git、容器与 `.project/spec.yaml` 描述；本地/远端 location；CLI `nvwb`；JupyterLab、VS Code 等应用；环境可复现与隔离模型。

#### S41 — AI Workbench Project Containers

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/concepts/single-container-concept.html
- 来源等级：B+
- 支持主张：项目容器、构建上下文、运行时目录、配置更改触发重建；build context 不能任意读取整个仓库或运行时环境变量的限制。

#### S42 — AI Workbench Runtime Settings

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/environment/mounts.html
- 来源等级：B+
- 支持主张：普通变量、敏感变量、host mount、volume mount；敏感值不写入项目仓库，但每个 host 必须单独配置。

#### S43 — AI Workbench Security and Operations FAQ

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/reference/security-privacy/security-ops-faq.html
- 来源等级：B+
- 支持主张：远程 location 使用 SSH；第三方凭据由系统 keyring 管理；项目 secret 值会以未加密形式存在 context 主机运行时目录；安全 SDLC 仍由用户负责。

#### S44 — NVIDIA Container Toolkit Install Guide

- URL: https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html
- 来源等级：B+（NVIDIA 官方通用文档）
- 支持主张：Container Toolkit 与 Docker/Containerd 配置；用于非出厂镜像或修复场景。
- 使用边界：DGX Spark 正常出厂系统已预装，不应无故按通用指南重装。

#### S45 — CUDA Compatibility

- URL: https://docs.nvidia.com/deploy/cuda-compatibility/
- 来源等级：B+
- 支持主张：驱动与 CUDA runtime/toolkit 的兼容模型；容器仍依赖主机内核驱动，不能用容器“带一个任意新驱动”。

#### S46 — vLLM Documentation: Distributed Serving

- URL: https://docs.vllm.ai/en/stable/serving/parallelism_scaling/
- 来源等级：B（上游官方）
- 支持主张：tensor parallel、pipeline parallel、多节点 Ray/Multiprocessing 的通用机制；用于解释 NVIDIA Spark playbook 背后的原理。

#### S47 — TensorRT-LLM Documentation

- URL: https://nvidia.github.io/TensorRT-LLM/
- 来源等级：B+（NVIDIA 开源项目官方文档）
- 支持主张：模型定义、量化、build/runtime、LLM API、并行与服务架构；具体 Spark 可用性仍以 S15/S29 为准。

#### S48 — PyTorch Distributed / FSDP

- URL: https://docs.pytorch.org/docs/stable/distributed.html
- 补充：https://docs.pytorch.org/docs/stable/fsdp.html
- 来源等级：B（PyTorch 上游官方）
- 支持主张：process group、rank/world size、collective 与 FSDP 分片的通用语义；用于解释两机训练，不替代 Spark 配方。

#### S49 — Hugging Face Hub Download Guide

- URL: https://huggingface.co/docs/huggingface_hub/guides/download
- 补充：https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables
- 来源等级：B（上游官方）
- 支持主张：`hf download`、cache、token 环境变量和离线行为；用于模型缓存与迁移策略。

#### S50 — llama.cpp

- URL: https://github.com/ggml-org/llama.cpp
- 来源等级：B（上游官方仓库）
- 支持主张：GGUF、CUDA backend、`llama-server` 与 OpenAI 兼容接口的上游实现；Spark 特有编译参数以 S20 为准。

#### S51 — Ollama Linux Documentation

- URL: https://docs.ollama.com/linux
- 补充：https://docs.ollama.com/api
- 来源等级：B（上游官方）
- 支持主张：Linux 服务、模型管理和 HTTP API；Spark GPU 路径以 S21/S22 为准。

#### S52 — Jupyter Server Security

- URL: https://jupyter-server.readthedocs.io/en/latest/operators/security.html
- 来源等级：B（上游官方）
- 支持主张：token/password、TLS、反向代理与不应裸露公网的安全原则。

#### S53 — Docker Post-installation Steps for Linux

- URL: https://docs.docker.com/engine/install/linux-postinstall/
- 来源等级：B（Docker 官方）
- 支持主张：`docker` group 具有 root 等价权限风险；rootless 模式及 daemon 启动的通用说明。

#### S54 — restic Documentation

- URL: https://restic.readthedocs.io/en/stable/
- 来源等级：B（项目官方）
- 支持主张：加密、去重、快照、检查、恢复的通用备份工具用法。
- 使用边界：NVIDIA 未把 restic 列为 DGX Spark 内置/支持组件，正文将其标为“社区可行的参考实现”。

#### S55 — Ubuntu Server OpenSSH

- URL: https://documentation.ubuntu.com/server/how-to/security/openssh-server/
- 来源等级：B（Ubuntu 官方）
- 支持主张：SSH key、配置片段、服务验证与安全运维的一般方法。

#### S56 — Ubuntu Security Updates

- URL: https://documentation.ubuntu.com/server/how-to/software/automatic-updates/
- 来源等级：B（Ubuntu 官方）
- 支持主张：unattended upgrades 的一般机制。
- 使用边界：Spark 系统/固件升级仍应优先使用 DGX Dashboard；不能用 Ubuntu 通用建议覆盖 NVIDIA 的整栈验证流程。

#### S57 — NVIDIA NGC Catalog

- URL: https://catalog.ngc.nvidia.com/
- 来源等级：B+（NVIDIA 官方动态目录）
- 支持主张：容器 tag、架构、模型/NIM profile、软件版本的部署时核对入口。

#### S58 — NVIDIA NIM for LLMs Support Matrix

- URL: https://docs.nvidia.com/nim/large-language-models/latest/support-matrix.html
- 来源等级：B+
- 支持主张：模型、精度、GPU/平台 profile 与容器支持矩阵；不是所有 NIM 都适用于 Spark。

#### S59 — NVIDIA Product Security

- URL: https://www.nvidia.com/en-us/security/
- 来源等级：B+
- 支持主张：NVIDIA PSIRT 安全公告与漏洞响应入口；资产所有者应订阅并把适用性核对纳入补丁流程。

### 3. 推导、建议与验证状态（D级）

#### S60 — 本章运维设计与命令护栏

- URL：本地文档 `research/software.md`
- 来源等级：D（基于 S01–S59 的原创综合、风险推导和操作模板）
- 支持主张：目录布局、备份分层、准入检查、容量预算、服务暴露、安全基线、故障树、变更记录、验收清单。
- 使用边界：不是 NVIDIA 产品承诺；凡标记“建议”“社区可行”“实验性”的步骤均需在非生产环境、目标型号、目标 DGX OS 版本上验证。

### 4. 证据使用规则

1. “官方支持”必须同时满足：NVIDIA Spark 用户指南、Spark porting support matrix、Spark playbook 或 NGC/NIM 对应 profile 至少一个明确肯定，且不存在更新版本的反向声明。
2. “官方配方”表示 NVIDIA 发布了操作示例，不自动等于 7×24 企业 SLA。企业支持还取决于 NVIDIA AI Enterprise—DGX Spark entitlement、模型许可、容器 tag 和生命周期。
3. “社区可行”表示上游项目支持 Linux/ARM64/CUDA 或有公开实现，但 NVIDIA Spark 支持矩阵未作产品承诺。应保留构建日志、固定提交和回滚方式。
4. “实验性”用于极限模型、非标准集群编排、未列入支持矩阵的库、源码补丁、低内存余量或通过 swap 勉强运行的工作负载。成功启动不等于稳定、正确或有吞吐价值。
5. 命令中的 `<...>`、`${...}`、接口名、容器 tag、模型 handle 和 IP 都是必须替换/核验的参数。任何删除、恢复、重分区、清缓存或改网络命令，执行前必须先确认目标和回滚路径。


## DGX Spark 参考工作流与工程实现深潜：扩展来源台账

> 访问日期：2026-08-04（Asia/Shanghai）。本分册复用 `research/sources-software.md` 的 `[S01]`–`[S60]`，新增证据使用 `[SXxx]`。A级为 NVIDIA 官方 DGX Spark 文档/开发门户/官方仓库；B级为相关项目的一手资料；D级为基于一手证据形成、需要目标设备验证的工程设计。固定仓库链接统一指向本次审阅的 NVIDIA 官方 playbooks 提交 `1fb66f059ee427c5a3678b3117ef73aab042b458`（2026-07-29）。

### NVIDIA DGX Spark 官方工作流（A级）

#### SX01 — Unsloth on DGX Spark

- URL：https://build.nvidia.com/spark/unsloth
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/unsloth/README.md
- 来源等级：A
- 支持主张：使用 NVIDIA PyTorch 容器、安装 Unsloth 依赖、运行小型训练验证，并替换模型、数据与训练参数；用于低门槛参数高效微调参考。

#### SX02 — LLaMA Factory on DGX Spark

- URL：https://build.nvidia.com/spark/llama-factory
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/llama-factory/README.md
- 来源等级：A
- 支持主张：ARM64 虚拟环境、CUDA 13 PyTorch、源码仓库、训练配置、微调、推理与模型导出的完整配方。

#### SX03 — NVFP4 Quantization

- URL：https://build.nvidia.com/spark/nvfp4-quantization
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nvfp4-quantization/README.md
- 来源等级：A
- 支持主张：以 TensorRT Model Optimizer recipe 将支持模型量化为 NVFP4、验证文件并由 vLLM 服务；容器版本、磁盘、模型许可和回滚要求。

#### SX04 — Speculative Decoding

- URL：https://build.nvidia.com/spark/speculative-decoding
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/speculative-decoding/README.md
- 来源等级：A
- 支持主张：TensorRT-LLM 的 EAGLE-3 与 draft-target；单机和双机、OpenMPI、API 验证；大型模型为何需要两台 Spark。

#### SX05 — ComfyUI on DGX Spark

- URL：https://build.nvidia.com/spark/comfy-ui
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/comfy-ui/README.md
- 来源等级：A
- 支持主张：ARM64 Python 环境、CUDA PyTorch、ComfyUI 源码、模型下载、Web 服务、模板 workflow 与清理。

#### SX06 — FLUX.1 DreamBooth LoRA Fine-tuning

- URL：https://build.nvidia.com/spark/flux-finetuning
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/flux-finetuning/README.md
- 来源等级：A
- 支持主张：FLUX.1-dev 多概念 DreamBooth LoRA、数据准备、训练、基础/微调后 ComfyUI 推理对照。

#### SX07 — Video Search and Summarization Agent

- URL：https://build.nvidia.com/spark/vss
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vss/README.md
- 来源等级：A
- 支持主张：VSS AI Blueprint、NGC 鉴权、标准/告警/实时场景、视频处理与 UI 验证；页面含激进 cache cleaner，分册据此强调隔离验证和风险门。

#### SX08 — Live VLM WebUI

- URL：https://build.nvidia.com/spark/live-vlm-webui
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/live-vlm-webui/README.md
- 来源等级：A
- 支持主张：Ollama VLM 后端、Live VLM WebUI、HTTPS、摄像头权限、实时模型切换与性能观测。

#### SX09 — Single-cell RNA Sequencing

- URL：https://build.nvidia.com/spark/single-cell
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/single-cell/README.md
- 来源等级：A
- 支持主张：单细胞 RNA 测序 notebook 的环境验证、安装、运行、结果导出和清理；作为科学计算/生物信息项目模板。

#### SX10 — CUDA-X Data Science

- URL：https://build.nvidia.com/spark/cuda-x-data-science
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cuda-x-data-science/README.md
- 来源等级：A
- 支持主张：数据科学库环境、conda、官方 notebook；用于 cuDF/cuML 类数据项目参考。

#### SX11 — cuTile Kernels

- URL：https://build.nvidia.com/spark/cutile-kernels
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cutile-kernels/README.md
- 来源等级：A
- 支持主张：CUDA 13 容器、TileGym、FMHA/GEMM/RMSNorm/RoPE/SwiGLU 基准、端到端推理、monkey patch、目标平台参数与正确性/性能对比。

#### SX12 — Isaac Sim and Isaac Lab on DGX Spark

- URL：https://build.nvidia.com/spark/isaac
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/isaac/README.md
- 来源等级：A
- 支持主张：源码构建 Isaac Sim、安装 Isaac Lab、符号链接与 humanoid 强化学习验证；用于仿真/机器人项目。

#### SX13 — Spark & Reachy Photo Booth

- URL：https://build.nvidia.com/spark/reachy-photo-booth
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/reachy-photo-booth/README.md
- 来源等级：A
- 支持主张：Reachy 硬件与 Spark 应用栈、UI、MinIO/二维码分享、服务配置、扩展和清理；涉及第三方条款与局域网暴露。

#### SX14 — Multi-Agent Chatbot

- URL：https://build.nvidia.com/spark/multi-agent-chatbot
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-agent-chatbot/README.md
- 来源等级：A
- 支持主张：模型下载、Docker 多服务栈、前端、多代理示例提示、清理与故障排查。

#### SX15 — Nemotron Model Family on DGX Spark

- URL：https://build.nvidia.com/spark/nemotron
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nemotron/README.md
- 来源等级：A
- 支持主张：Nemotron Nano/Super、vLLM 与 TensorRT-LLM、NVFP4、reasoning parser、内存调节和 API 验证。

#### SX16 — LM Studio on DGX Spark

- URL：https://build.nvidia.com/spark/lm-studio
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/lm-studio/README.md
- 来源等级：A
- 支持主张：Spark 上 llmster/API server、可选 LM Link、模型下载/加载，以及笔记本端 JavaScript/Python/Bash 客户端。

#### SX17 — Tailscale on DGX Spark

- URL：https://build.nvidia.com/spark/tailscale
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/tailscale/README.md
- 来源等级：A
- 支持主张：安装 Tailscale、设备认证、tailnet、SSH key、连通验证与卸载；属于第三方网络叠加方案。

#### SX18 — VS Code on DGX Spark

- URL：https://build.nvidia.com/spark/vscode
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vscode/README.md
- 来源等级：A
- 支持主张：ARM64 VS Code 本地安装、NVIDIA Sync 远程模式、项目验证和卸载。

#### SX19 — CLI Coding Agent

- URL：https://build.nvidia.com/spark/cli-coding-agent
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cli-coding-agent/README.md
- 来源等级：A
- 支持主张：Ollama/Qwen 本地模型与 Claude Code、OpenCode、Codex CLI 的连接、验证和回滚；证明官方提供本地代码代理配方，不代表第三方代理获得 NVIDIA 支持。

#### SX20 — Text to Knowledge Graph

- URL：https://build.nvidia.com/spark/txt2kg
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/txt2kg/README.md
- 来源等级：A
- 支持主张：多服务启动、可选 Ollama、文档上传、知识图谱生成/可视化/查询与 volume 清理。

#### SX21 — Portfolio Optimization

- URL：https://build.nvidia.com/spark/portfolio-optimization
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/portfolio-optimization/README.md
- 来源等级：A
- 支持主张：CUDA-X 数据科学环境中的投资组合优化 notebook、结果导出和清理；只证明技术示例，不构成金融建议。

#### SX22 — Fine-tune with PyTorch Assets

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/tree/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/pytorch-fine-tune/assets
- 来源等级：A
- 支持主张：具体的 3B 全量、8B/70B LoRA、70B QLoRA 脚本，多机 entrypoint 与 compose；用于对命令参数和检查点行为进行实现级核对。

#### SX23 — Connect Two Sparks Performance Benchmarking Guide

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- 来源等级：A
- 支持主张：双 Spark 性能基准与网络/工作负载验证的补充材料。

#### SX24 — JAX Assets / ARM64 Container Build

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/tree/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/jax/assets
- 来源等级：A
- 支持主张：JAX Dockerfile、NumPy/JAX 自组织映射示例与 marimo 应用；用于容器构建和基准实现核对。

### 上游一手资料与工程规范（B级）

#### SX25 — Python Packaging Platform Compatibility Tags

- URL：https://packaging.python.org/en/latest/specifications/platform-compatibility-tags/
- 来源等级：B
- 支持主张：wheel 的 Python、ABI、platform tag 语义；用于解释 `manylinux_*_aarch64` 与不兼容 wheel。

#### SX26 — CMake CUDA Architectures

- URL：https://cmake.org/cmake/help/latest/prop_tgt/CUDA_ARCHITECTURES.html
- 来源等级：B
- 支持主张：`CUDA_ARCHITECTURES` target property 与 real/virtual code 生成；Spark 的具体 121/121a 数值仍以 NVIDIA S20/S31/SX11 为准。

#### SX27 — PyPA Auditwheel

- URL：https://github.com/pypa/auditwheel
- 来源等级：B
- 支持主张：Linux wheel 外部共享库检查和 manylinux 修复工具；不能把 CUDA/驱动库盲目打入 wheel。

#### SX28 — NVIDIA Nsight Systems User Guide

- URL：https://docs.nvidia.com/nsight-systems/UserGuide/index.html
- 来源等级：B+
- 支持主张：系统时间线采集、CUDA/NVTX/OS runtime 分析与报告；用于 profile 工作流。

#### SX29 — NVIDIA Nsight Compute Documentation

- URL：https://docs.nvidia.com/nsight-compute/
- 来源等级：B+
- 支持主张：CUDA kernel 指标、规则、CLI/GUI 与报告；用于 kernel 级诊断。

#### SX30 — GitHub Actions Self-hosted Runner Security

- URL：https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/about-self-hosted-runners
- 来源等级：B
- 支持主张：自托管 runner 不具备 GitHub 托管 runner 的每作业干净隔离，需要用户自行维护、清理与安全控制。

#### SX31 — pytest Documentation

- URL：https://docs.pytest.org/en/stable/
- 来源等级：B
- 支持主张：测试标记、参数化、fixture 与失败报告；用于 ARM64/GPU 分层测试设计。

#### SX32 — OpenTelemetry Documentation

- URL：https://opentelemetry.io/docs/
- 来源等级：B
- 支持主张：trace、metric、log 的通用可观测标准；具体 Python/C++ SDK 版本需按项目固定。

#### SX33 — Prometheus Instrumentation Practices

- URL：https://prometheus.io/docs/practices/instrumentation/
- 来源等级：B
- 支持主张：在线服务、离线作业、batch、失败计数和指标命名的一般实践。

#### SX34 — CycloneDX SBOM Specification

- URL：https://cyclonedx.org/specification/overview/
- 来源等级：B
- 支持主张：软件物料清单结构；用于容器、Python、模型转换工具的供应链记录。

### 本分册原创工程框架（D级）

#### SX35 — 二十类项目的九维验收模板

- URL：本地文件 `research/software-reference-workflows.md`
- 来源等级：D
- 支持主张：统一以“前提、架构、容量、版本、命令原理、验证、性能、故障/安全、迁移/退出”审查项目；风险门、退出条件和交付物是基于 A/B 级来源的原创综合。
- 使用边界：参数阈值和容量预算需在目标设备、目标 DGX OS、目标模型/数据上实测；不替代 NVIDIA 支持承诺。

### 引用与支持规则

1. `[SXxx]` 证明该具体工作流或工程方法的一手依据；它不改变 `[S01]`–`[S60]` 中定义的支持层级。
2. NVIDIA 官方 playbook 是指定版本的官方参考实现；若依赖第三方模型、UI、网络或代理，第三方本身不自动获得 NVIDIA 产品支持。
3. “命令骨架”只包含官方文档明确出现或 POSIX/Linux/Docker 的标准检查动作；模型 tag、接口、IP、token、路径均要求部署者核对。
4. Station 专属 playbook 不用作 Spark 可执行证据；涉及更大设备的迁移只描述退出条件，不把 Station 命令移植到 Spark。
5. 动态容器、模型、支持矩阵和外部软件必须在部署日再次核对；固定提交用于审计，不表示应永远运行旧版本。


## NVIDIA DGX Spark 生态、市场、竞品与场景：来源台账

> 检索与复核日期：2026-08-04（Asia/Shanghai）。本台账服务于 `research/ecosystem.md`。价格、库存、促销、软件版本和认证名单都是动态信息；文中所有此类信息均应连同“查询日期、地区、税费口径、配置”阅读。优先级按：厂商产品/文档/公告（P1）＞合作方官方材料（P2）＞开发者论坛与可复现测试（P3）＞媒体评测（P4）。P3、P4 只用于发现风险或补充体验，不用于证明市场份额、销量和未披露财务结论。

### A. NVIDIA 产品、价格、认证与发布

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E01 | P1 | [NVIDIA DGX Spark 产品页](https://www.nvidia.com/en-us/products/workstations/dgx-spark/) | 动态页，2026-08-04 复核 | 1 PFLOP FP4（稀疏理论值）、128GB 一致性统一内存、单机 200B、双机 405B、ConnectX、AI 软件栈、当前面向本地 autonomous agents 的定位 | “可运行某参数规模”不是速度、质量或生产 SLA；不同精度和上下文会改变占用 |
| E02 | P1 | [DGX Spark Hardware Overview](https://docs.nvidia.com/dgx/dgx-spark/hardware.html) | 2026-07 前后更新 | 20 核 Arm、6144 CUDA cores、273GB/s、1/4TB SSD、10GbE、ConnectX-7、Wi-Fi 7、240W 电源、140W SoC TDP、尺寸重量 | 1 PFLOP 使用 FP4 与稀疏；不能与 FP16/FP32 峰值直接横比 |
| E03 | P1 | [DGX Spark User Guide](https://docs.nvidia.com/dgx/dgx-spark/index.html) | 动态文档 | 安装、恢复、软件、企业管理、已知问题的权威入口 | Founders Edition 与 OEM 的固件节奏可能不同 |
| E04 | P1 | [NVIDIA DGX Spark Arrives for World’s AI Developers](https://nvidianews.nvidia.com/news/nvidia-dgx-spark-arrives-for-worlds-ai-developers) | 2025-10-13 | 2025-10-15 开始订购/出货；OEM 与早期 ISV/用户名单；单机推理 200B、微调最高 70B 的发布口径 | 新闻稿含前瞻性陈述；场景示例不等于普遍性能保证 |
| E05 | P1 | [NVIDIA Announces DGX Spark and DGX Station](https://nvidianews.nvidia.com/news/nvidia-announces-dgx-spark-and-dgx-station-personal-ai-computers) | 2025-03-18 | Project DIGITS 更名 DGX Spark、个人 AI 计算产品线、桌面—云—数据中心路径 | 发布时的预期上市状态已由 E04 替代 |
| E06 | P1 | [NVIDIA-Certified Systems](https://docs.nvidia.com/certification-programs/latest/nvidia-certified-systems.html) | 2026-07 前后更新 | 当前认证 GB10 系统：Acer Veriton GN100、ASUS Ascent GX10、Dell Pro Max with GB10、GIGABYTE ATAGB10-9000、HP ZGX Nano AI Station、Lenovo ThinkStation PGX、MSI EdgeXpert | 认证证明通过 NVIDIA 对应验证，不代表各 SKU、各地区均有货 |
| E07 | P1 | [NVIDIA 美国 Personal AI Supercomputers 商城](https://marketplace.nvidia.com/en-us/enterprise/personal-ai-supercomputers/) | 动态页，2026-08-04 复核 | FE 4TB $4,699、双机套装 $9,449；页面库存状态；ASUS 与 MSI SKU 展示；AI Enterprise 90 天试用入口 | 美国、美元、未计地方销售税；促销与库存随时变化 |
| E08 | P1 | [NVIDIA 2026-02 价格调整公告](https://forums.developer.nvidia.com/t/2-23-2026-price-change-announcement/361713) | 2026-02-25 | FE MSRP 因内存供应约束从 $3,999 调至 $4,699，硬件配置不变，全球 MSRP 调整，OEM 自行定价 | NVIDIA 官方论坛公告；渠道旧库存价格可能滞后 |
| E09 | P1 | [DGX Spark Bundle 美国页](https://marketplace.nvidia.com/en-us/enterprise/personal-ai-supercomputers/dgx-spark-bundle/) | 动态页 | 两台 FE、互连线、$9,449 展示价 | 地区与税费限制同 E07 |
| E10 | P1 | [NVIDIA DGX Spark 支持页](https://www.nvidia.com/en-gb/support/dgx-spark/) | 动态页 | FE 完整规格与硬件支持入口 | 英国页面；价格不引用 |

### B. DGX OS、开发工具、企业支持与社区

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E11 | P1 | [DGX Spark Software](https://docs.nvidia.com/dgx/dgx-spark/software.html) | 2026-07 前后更新 | DGX Dashboard、Sync、DGX OS、Nsight、Docker runtime、NGC、AI Enterprise 的组成 | 功能可随 OTA 更新 |
| E12 | P1 | [DGX Spark Release Notes](https://docs.nvidia.com/dgx/dgx-spark/release-notes.html) | 2026-07-14 | FE 当前 DGX OS 7.5.0、Driver 580.159.03、CUDA 13.0.2、kernel 6.17；2026 年内存处理、NemoClaw、集群助手、隔离网部署等变化；伙伴系统更新不同步提示 | 版本仅是复核时快照，文章不把它写成永久规格 |
| E13 | P1 | [NGC on DGX Spark](https://docs.nvidia.com/dgx/dgx-spark/ngc.html) | 2026-07 前后更新 | ARM64 NGC CLI、容器/模型/NIM、个人 API key、并非每个 NIM 都有 Spark 变体 | “在 NGC”不等于“兼容 GB10”；必须查 support matrix/profile |
| E14 | P1 | [NVIDIA Container Runtime for Docker](https://docs.nvidia.com/dgx/dgx-spark/nvidia-container-runtime-for-docker.html) | 2026-07 前后更新 | Container Toolkit 预装、OCI hooks、Docker GPU 访问 | 容器镜像仍需 ARM64 或多架构支持 |
| E15 | P1 | [DGX Dashboard](https://docs.nvidia.com/dgx/dgx-spark/dgx-dashboard.html) | 2026-07 前后更新 | 监控、更新、设置和集成 JupyterLab | 不替代企业监控/审计平台 |
| E16 | P1 | [DGX Spark Porting Guide](https://docs.nvidia.com/dgx/dgx-spark-porting-guide/index.html) | 2026-05-24 | ARM64、SIMD、构建系统、CUDA、UMA 移植指南 | 证明存在移植工作，而非证明所有 x86 软件可直接运行 |
| E17 | P1 | [Porting Guide: System Overview](https://docs.nvidia.com/dgx/dgx-spark-porting-guide/overview.html) | 2026-05 前后 | Arm SoC、动态统一内存、x86+dGPU 差异、DGX OS 基于 Ubuntu 24.04 LTS | 厂商对自身架构的说明，比较时需保持同工作负载 |
| E18 | P1 | [Enterprise Manageability](https://docs.nvidia.com/dgx/dgx-spark/enterprise-manageability.html) | 2026-07 前后 | cloud-init、PXE/镜像、隔离网、自建镜像/仓库、生命周期集成 | 示例脚本需企业自行适配，不能推断为受支持的完整 MDM |
| E19 | P1 | [Enterprise Lifecycle Integration](https://docs.nvidia.com/dgx/dgx-spark/enterprise-fleet-lifecycle.html) | 2026-07 前后 | agentless SSH/JSON、资产、更新、远程运维、审计留存、职责边界 | 文档明确示例不自动意味着 NVIDIA 验证或支持 |
| E20 | P1 | [Get the Right Support](https://docs.nvidia.com/dgx/dgx-spark/support.html) | 2026-07 前后 | FE 硬件支持、论坛、Field Diagnostic；AI Enterprise—DGX Spark 需要对应 entitlement | OEM 硬件售后应按 OEM 合同核实 |
| E21 | P1 | [DGX Spark Playbooks](https://build.nvidia.com/spark) | 动态页，2026-08-04 复核 | NemoClaw、Hermes、TRT-LLM、vLLM/SGLang、ComfyUI、RAG、scRNA-seq、组合优化、多机拓扑等 | 教程更新快；示例成功不等于生产认证 |
| E22 | P1 | [NVIDIA/dgx-spark-playbooks](https://github.com/NVIDIA/dgx-spark-playbooks) | 动态仓库 | 官方开源 playbook、问题与 PR、Apache-2.0 许可入口 | star/fork 是社区活跃度信号，不是销量或质量结论 |
| E23 | P1/P3 | [NVIDIA DGX Spark / GB10 User Forum](https://forums.developer.nvidia.com/c/accelerated-computing/dgx-spark-gb10/719) | 动态论坛 | 项目分享、故障、公告、性能与兼容性讨论 | 用户帖为个案；本文不将浏览量或单帖体验外推为故障率 |
| E24 | P1 | [Scaling Autonomous AI Agents and Workloads with DGX Spark](https://developer.nvidia.com/blog/scaling-autonomous-ai-agents-and-workloads-with-nvidia-dgx-spark/) | 2026-03-16 | 官方扩展口径：1/2/3/4 节点拓扑、4 节点 700B 级模型、RoCE、agent workloads | 官方技术营销博客；性能应按模型/精度/上下文复测 |
| E25 | P1 | [New Software and Model Optimizations Supercharge DGX Spark](https://developer.nvidia.com/blog/new-software-and-model-optimizations-supercharge-nvidia-dgx-spark/) | 2026-01 前后 | Nemotron、VLM、Isaac、SGLang/vLLM、金融、基因组学 playbooks | 说明覆盖面，不等同全部第三方应用支持 |
| E26 | P1 | [DGX Spark for AI Developers](https://developer.nvidia.com/topics/ai/dgx-spark) | 动态页 | 文档、恢复镜像、Sync、AI Workbench、论坛入口 | 导航型来源 |

### C. OEM 与渠道产品

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E27 | P2 | [ASUS Ascent GX10 美国页](https://www.asus.com/us/networking-iot-servers/desktop-ai-supercomputer/ultra-small-ai-supercomputers/asus-ascent-gx10/) | 动态页 | GB10、128GB、双机、SKU 与渠道；美国商店曾显示 $3,999 起 | 价格以 2026-08-04 查询为准，不与不同 SSD SKU混比 |
| E28 | P2 | [Dell Pro Max with GB10 美国页](https://www.dell.com/en-us/shop/desktop-computers/dell-pro-max-with-gb10/spd/dell-pro-max-fcm1253-micro/xcto_fcm1253_usx) | 动态页，2026-08-04 复核 | Model FCM1253、DGX OS 7、128GB、4TB 配置、页面价 $6,332.18 | 动态配置价，未计税；支持服务选择会改变总价 |
| E29 | P2 | [HP ZGX Nano G1n 规格](https://support.hp.com/au-en/document/ish_13212147-13212192-16) | 2025/2026 | DGX OS 7 Ubuntu 24.04、不支持 Windows、128GB、接口、TPM、AI Workbench | 澳大利亚支持页，具体 SKU 随地区不同 |
| E30 | P2 | [日本 HP ZGX Nano 产品页](https://jp.ext.hp.com/workstations/zgx_nano_ai_station/) | 动态页，2026-08-04 复核 | 日本促销/常规价格与 4TB SKU、接口、保修；展示促销价 ¥998,800 | 日本含税、限量促销，不能换汇后视为全球统一价 |
| E31 | P2 | [Lenovo ThinkStation PGX Product Guide](https://lenovopress.lenovo.com/lp2321-thinkstation-pgx) | 2025-10-31 | DGX OS/Ubuntu Pro、128GB、1/4TB、双机、TPM/安全、服务与定位 | Lenovo 文档包含个别模板化注释，核心规格与 PSREF/NVIDIA 交叉核验 |
| E32 | P2 | [Lenovo ThinkStation PGX PSREF](https://psref.lenovo.com/syspool/Sys/PDF/ThinkStation/ThinkStation_PGX/ThinkStation_PGX_Spec.pdf) | 2025-10-21 | 产品规格权威参考 | 价格不在 PSREF 中 |
| E33 | P2 | [Lenovo 美国 PGX 产品页](https://www.lenovo.com/us/en/p/workstations/thinkstation-p-series/lenovo-thinkstation-pgx-sff/len102s0023) | 动态页 | 购买状态、企业/教育叙事、双机、预装栈 | 动态折扣需逐 SKU 记录 |
| E34 | P2 | [Acer Veriton GN100 发布](https://news.acer.com/acer-unveils-the-veriton-gn100-ai-mini-workstation-built-on-the-nvidia-gb10-superchip) | 2025 | 北美 $3,999 起、EMEA €3,999 起、澳大利亚 AUD 6,499 起；最高 4TB | “起价”；地区税制不同；后续实时价可能变化 |
| E35 | P2 | [Acer 日本 GN100 上市公告](https://www.acer.com/jp-ja/about/news/20260521) | 2026-05-21 | 日本 2026-05-21 面向企业与官方商店开售、4TB 配置 | 仅证明日本状态 |
| E36 | P2 | [GIGABYTE AI TOP ATOM](https://www.gigabyte.com/AI-TOP-PC/GIGABYTE-AI-TOP-ATOM?lan=en) | 动态页 | ATAGB10-9000、GB10/128GB/最高4TB、AI TOP 工具/生态 | 各地区价格与规格可能不同 |
| E37 | P2 | [MSI EdgeXpert 发布](https://www.msi.com/news/detail/MSI-Unveils-EdgeXpert-MS-C931--Desktop-AI-Supercomputer-Built-on-NVIDIA-DGX-Spark-146241) | 2025 | MS-C931、GB10、128GB、I/O | 发布页不代表当前库存 |
| E38 | P2 | [MSI EdgeXpert 2025-10-15 可售公告](https://www.msi.com/news/detail/MSI-Unveils-Next-Gen-Systems-Based-on-NVIDIA-MGX-and-Desktop-NVIDIA-DGX-AI-Platforms-at-Supercomputing-2025-147449) | 2025-11 | 2025-10-15 起官网与授权分销可售 | 地区库存仍需单独查 |
| E39 | P2 | [PNY NVIDIA DGX Spark](https://www.pny.com/en-eu/professional-solutions/nvidia-dgx-spark-en-in) | 动态页 | PNY 作为 FE 渠道伙伴、EU/UK part number 与保修 | PNY 主要是渠道/解决方案角色，不新增一种 GB10 主机架构 |

### D. ISV、模型与开发者工作流

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E40 | P2 | [LM Studio: NVIDIA DGX Spark](https://lmstudio.ai/blog/dgx-spark) | 2025-10-14 | Linux ARM64 AppImage、CUDA 13 llama.cpp engine、本地 GUI/API server、OpenAI-compatible API | 支持状况以 LM Studio 当前版本为准 |
| E41 | P2 | [Ollama: NVIDIA DGX Spark](https://ollama.com/blog/nvidia-spark) | 2025-10-13 | NVIDIA 合作优化；Qwen、DeepSeek、Llama、Mistral、Gemma、gpt-oss 等模型库 | “可运行”不意味着所有量化、上下文均同速 |
| E42 | P2 | [Ollama: DGX Spark performance](https://ollama.com/blog/nvidia-spark-performance) | 2025-10-23 | 可复现方法、固件/Ollama 版本、gpt-oss/Llama/Gemma 等实测 | 历史版本快照，不把结果外推至所有版本和并发 |
| E43 | P2 | [Docker Model Runner on DGX Spark](https://www.docker.com/blog/new-nvidia-dgx-spark-docker-model-runner/) | 2025-10-13 | ARM/CUDA 容器、本地模型、OpenAI-compatible endpoint、将 Spark 作远程 AI 协处理器 | Docker 官方合作材料；安全仍取决于部署配置 |
| E44 | P2 | [Anaconda: Python on NVIDIA DGX Spark](https://www.anaconda.com/blog/python-nvidia-dgx-spark-first-impressions) | 2025-10 | Python/数据科学、Arm 生态意义、统一内存体验 | 第一印象，不作为规模化生产证明 |
| E45 | P2 | [Anaconda AI Catalyst + DGX Spark](https://www.anaconda.com/blog/anaconda-ai-catalyst-governing-ai-lifecycles-nvidia-dgx-spark-nemotron) | 2026-03 | 官方 DGX Spark 支持、预编译 CUDA binaries、治理/复现 | 商业产品功能与授权需另核合同 |
| E46 | P1/P2 | [NVIDIA 发货公告中的早期生态名单](https://nvidianews.nvidia.com/news/nvidia-dgx-spark-arrives-for-worlds-ai-developers) | 2025-10-13 | Anaconda、Cadence、ComfyUI、Docker、Google、Hugging Face、JetBrains、LM Studio、Meta、Microsoft、Ollama、Roboflow 正测试/验证/优化 | “早期接收/测试”不能表述为全部完成认证 |
| E47 | P1 | [NVIDIA 开放模型与优化更新](https://blogs.nvidia.com/blog/dgx-spark-and-station-open-source-frontier-models/) | 2026-01-05 | NVFP4、llama.cpp 合作、开放模型、AI Enterprise 支持方向 | 厂商宣称的平均提升必须保留测试条件 |

### E. 教育、科研、企业与行业场景

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E48 | P1 | [DGX Spark 发货与早期采用者实录](https://blogs.nvidia.com/blog/live-dgx-spark-delivery/) | 2025-10-13 后持续更新 | NYU、ASU、Zipline、Refik Anadol、Ollama、Roboflow、Serve Robotics 等案例线索 | NVIDIA 自有叙事；不是独立 ROI 研究 |
| E49 | P1 | [DGX Spark Powers Big Projects in Higher Education](https://blogs.nvidia.com/blog/dgx-spark-higher-education/) | 2026-02-12 | IceCube/南极、Harvard、ASU、Mississippi State、Delaware、Stanford、IST Austria 等用例 | 案例选择存在成功案例偏差；不推断普遍采用率 |
| E50 | P1 | [NVIDIA Physical AI three-computer model](https://blogs.nvidia.com/blog/three-computers-robotics/) | 2025-08 更新 | DGX 训练、Omniverse/RTX PRO 模拟、Jetson 边缘推理的链路 | Spark 只覆盖其中部分研发/原型任务 |
| E51 | P1 | [Physical AI / Metropolis expanded hardware support](https://blogs.nvidia.com/blog/physical-ai-partners-metropolis-updates-siggraph/) | 2025 | Metropolis 组件可覆盖 RTX PRO、DGX Spark、Jetson Thor | 具体组件/版本需按项目验证 |

### F. 公平竞品比较的一手来源

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E52 | P1 | [Apple Mac Studio 技术规格（中国大陆）](https://www.apple.com.cn/mac-studio/specs/) | 动态页，2026-08-04 复核 | M4 Max/M3 Ultra、统一内存、410/546/819GB/s、接口与可选 512GB | Apple GPU 与 CUDA GPU 的 TOPS/带宽不能直接决定应用性能 |
| E53 | P1 | [Apple Mac Studio 购买页（中国大陆）](https://www.apple.com.cn/shop/buy-mac/mac-studio) | 动态页，2026-08-04 复核 | 中国大陆起价与可购状态；M4 Max RMB 16,499 起、M3 Ultra RMB 32,999 起 | 含税人民币；定制内存/SSD 价格需现场配置 |
| E54 | P1 | [Apple 2025 Mac Studio 发布](https://www.apple.com.cn/newsroom/2025/03/apple-unveils-new-mac-studio/) | 2025-03 | 中国大陆 2025-03-12 发售、起价与教育价 | 发布价快照 |
| E55 | P1 | [AMD Ryzen AI Max+ PRO 395](https://www.amd.com/en/products/processors/laptop/ryzen-pro/ai-max-pro-300-series/amd-ryzen-ai-max-plus-pro-395.html) | 动态页 | x86-64、16C/32T、Radeon 8060S 40CU、最高128GB、45–120W、Windows/RHEL/Ubuntu | 芯片能力不等于所有整机可给 GPU 分配全部内存 |
| E56 | P2 | [Framework Desktop 产品页](https://frame.work/desktop?tab=machine-learning) | 动态页，2026-08-04 复核 | 128GB Ryzen AI Max+ 395 配置、Windows/Linux、LM Studio/Ollama/llama.cpp | 地区供货与内存涨价导致价格变化；DIY 配置不含同样服务 |
| E57 | P2 | [Framework Desktop 发布](https://community.frame.work/t/introducing-the-framework-desktop/65008) | 2025 | 128GB 顶配发布起价 $1,999 | 历史发布价，不代表 2026-08 实付价 |
| E58 | P2 | [HP Z2 Mini G1a 美国配置页](https://www.hp.com/us-en/shop/custom/hp-z2-mini-g1a-workstation-desktop-pc-customizable-amd-ryzen-ai-128gb-ram-512gb-ssd-A74X0AV_298403) | 动态页，2026-08-04 复核 | Ryzen AI Max+ PRO 395/128GB、Windows/Linux-ready、工作站服务、动态配置价 | HP 配置器价格波动大；仅作“服务型 x86 工作站”样本 |
| E59 | P1 | [Microsoft Foundry on Windows](https://developer.microsoft.com/en-us/windows/ai) | 动态页 | Foundry Local、Windows ML、Windows AI APIs 的本地 AI 栈 | 跨硬件后端能力不同，不能视为 CUDA 等价层 |
| E60 | P1 | [Foundry Local GA](https://devblogs.microsoft.com/foundry/foundry-local-ga/) | 2026-04-09 | 跨 Windows/macOS/Android 等本地运行、无云依赖、SDK | 模型/加速器支持矩阵应按版本核查 |
| E61 | P1 | [NVIDIA RTX PRO 6000 Blackwell Workstation Edition](https://www.nvidia.com/en-us/products/workstations/professional-desktop-gpus/rtx-pro-6000/) | 动态页 | 96GB ECC GDDR7、1792GB/s、4000 AI TOPS、600W、MIG、专业图形与 AI | 单卡价格不含工作站；96GB 容量低于 Spark 统一池但带宽/吞吐高得多 |
| E62 | P1 | [NVIDIA GeForce RTX 5090](https://www.nvidia.com/en-us/geforce/graphics-cards/50-series/rtx-5090/) | 动态页 | 32GB GDDR7、美国建议起价 $1,999、Blackwell/CUDA/创作游戏能力 | 需整机其余成本；32GB 是 VRAM，不与 128GB 统一内存简单等同 |

### G. 云 GPU、成本方法与动态价格

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E63 | P1 | [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) | 动态页 | 按秒/小时、无长期承诺、存储/网络等分项成本 | 精确 GPU 实例价格必须指定区域、OS、购买方式 |
| E64 | P1 | [AWS EC2 Capacity Blocks for ML Pricing](https://aws.amazon.com/ec2/capacityblocks/pricing/) | 动态页，2026-08-04 复核 | H100/B200 Capacity Blocks 的地区与每实例/每 GPU 展示价 | 容量块、按需、Spot 不能混用；仅作量级核验 |
| E65 | P1 | [Google Cloud Accelerator-optimized VM Pricing](https://cloud.google.com/products/compute/pricing/accelerator-optimized) | 动态页，2026-08-04 复核 | A2/A3/A4、按需/Spot/CUD/DWS 结构与具体地区表 | 价格动态且不总含存储、网络、税；文章不给全球统一“每小时”结论 |
| E66 | P1 | [Google Cloud GPU Pricing](https://cloud.google.com/products/compute/gpus-pricing) | 动态页 | GPU、虚拟工作站许可、区域、承诺折扣的计价逻辑 | 附加 GPU 与 accelerator-optimized VM 口径不同 |
| E67 | P2 | [Lambda GPU Cloud Instances](https://lambda.ai/instances) | 动态页 | H100/H200/B200 按需与集群产品、预装 CUDA/PyTorch | 实时价和容量需登录/区域核验 |
| E68 | P1 | [AWS single-GPU P5 announcement](https://aws.amazon.com/about-aws/whats-new/2025/08/amazon-p5-single-gpu-instances-now-available/) | 2025-08-12 | 单 H100 P5.4xlarge、可按需/Spot/Savings Plans 的地区 | 发布时地区后续可能扩展 |

### H. 风险与社区观察（只作线索）

| 编号 | 级别 | 来源与链接 | 时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E69 | P3 | [DGX Spark thermal throttling 讨论](https://forums.developer.nvidia.com/t/dgx-spark-thermal-throttling/349647) | 2025-10 起 | 有用户报告热降频，提醒采购前做持续负载验证 | 个案，不能推断普遍故障率 |
| E70 | P3 | [DGX Spark boot/recovery 讨论](https://forums.developer.nvidia.com/t/dgx-wont-boot-tried-all-documented-methods-from-public-documentation-and-this-forum/373187) | 2026-06 | 固件更新/无显示恢复体验线索 | 个案；最终处理需走官方支持 |
| E71 | P3 | [Best GB10 clone 讨论](https://forums.developer.nvidia.com/t/best-gb10-clone/362668) | 2026-03 | 社区认为同板性能差异可能小，重点比较散热、SSD、固件、服务 | 主观体验；不用于排行 |
| E72 | P3 | [NVIDIA official Known Issues 入口](https://docs.nvidia.com/dgx/dgx-spark/index.html) | 动态文档 | `nvidia-smi` 内存报告、CUDA、显示器唤醒等已知问题入口 | 应优先于论坛个案 |
| E73 | P1 | [DGX Spark Regulatory Compliance Information](https://docs.nvidia.com/dgx/dgx-spark/compliance.html) | 2026-07 前后更新 | 欧盟技术信息中的最大/空闲/关闭功率测试值、端口与环境/安全要求 | 特定法规测试条件，不等于每种工作负载的插座功耗 |

### 证据使用规则

1. **价格**：必须同时写明查询日、国家/地区、币种、税费与配置。发布价与当前价并列时明确二者不同。人民币换算只用于预算情景，必须写汇率假设，不把换算价当中国零售价。
2. **库存/上市**：`available`、`shipping`、`out of stock`、`preorder`、`announced` 分开记录。NVIDIA 认证不等于当地有货。
3. **性能**：FP4 稀疏峰值、TOPS、tokens/s、首 token 延迟、批量吞吐、能耗、模型质量分开。没有相同软件版本、模型、量化、上下文、并发、功耗条件，就不下“快几倍”结论。
4. **参数规模**：把“模型权重能装下”“能启动”“可交互”“达到 SLA”“可微调”“可从头训练”视为六件不同的事。
5. **生态状态**：`收到样机/测试`、`发布 Arm64 版本`、`厂商支持`、`NVIDIA 认证`、`企业支持合同`是不同层级，不互相替代。
6. **市场规模**：不引用无审计口径的“个人 AI 超算市场规模”；正文只给 bottom-up/TAM-SAM-SOM 方法、变量、数据源和敏感性分析，不伪造销量或份额。
7. **用户论坛**：用于形成验证清单和风险假设，不用于计算缺陷率、NPS、市场份额或销量。
8. **厂商案例**：用于证明“存在该场景”，不用于证明一般客户都能获得相同 ROI。


## NVIDIA DGX Spark 生态案例与区域决策手册：扩展来源台账

> 检索与复核日期：2026-08-04（Asia/Shanghai）。本台账只收录 `research/ecosystem-casebook.md` 相对 E01–E73 新增的来源；基础硬件、价格、OEM、软件、云与既有案例证据继续引用 `research/sources-ecosystem.md`。EX 编号不是质量排名。法规、监管指引、采购规则和价格都可能变化，项目组应让法务、隐私、安全、财务与采购负责人基于实际主体、地区、数据和用途复核，本文不构成法律、医疗或金融建议。

### 一、跨行业治理与区域制度

| 编号 | 证据级别 | 来源与链接 | 复核时可确认的内容 | 使用限制 |
|---|---|---|---|---|
| EX01 | P1 | [NIST AI Risk Management Framework](https://www.nist.gov/itl/ai-risk-management-framework) | AI RMF 以 Govern、Map、Measure、Manage 等结构支持全生命周期风险管理；2024 年发布生成式 AI Profile；2026 年框架仍在修订 | 自愿框架，不自动等于法规合规或产品认证；采用版本必须锁定 |
| EX02 | P1 | [European Commission：AI Act](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai) | 风险分级、禁止实践、GPAI、透明度与高风险系统要求及截至 2026-08-04 的适用时间线 | 欧盟页面与法律仍可能因实施文件变化；个案分类应由合资格法律顾问确认 |
| EX03 | P1 | [UK Cabinet Office：Procurement Act 2023 guidance](https://www.gov.uk/government/collections/procurement-act-2023-guidance-documents) | 2025-02-24 起新采购制度下的计划、定义、采购和合同管理指导入口 | 威尔士及权力下放机构存在单独指导；具体阈值和程序须查当期文件 |
| EX04 | P1 | [UK ICO：A guide to data security](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/security/a-guide-to-data-security/) | UK GDPR 的安全原则、风险相称措施、机密性/完整性/可用性、加密与恢复考虑 | 监管指导而非逐案法律意见；本地处理不消除控制者义务 |
| EX05 | P1 | [国家网信办：《生成式人工智能服务管理暂行办法》](https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm) | 面向中国境内公众提供生成式 AI 服务时的范围、内容、数据、投诉与备案等义务；科研自用和对公众服务要区分 | 企业内部原型、科研、面向公众服务的适用边界不同，应按实际产品判断 |
| EX06 | P1 | [中国人大网：《中华人民共和国个人信息保护法》](https://www.npc.gov.cn/npc/c2/c30834/202108/t20210820_313088.html) | 个人信息处理的告知、合法性基础、敏感信息、跨境、国家机关处理和处理者义务 | 法条需结合配套规则、行业监管和地方实践；硬件本地化不是合规结论 |
| EX07 | P1 | [中国政府网：《促进和规范数据跨境流动规定》](https://www.gov.cn/gongbao/2024/issue_11366/202405/content_6954192.html) | 数据出境安全评估、标准合同/认证的条件、豁免、数量门槛和影响评估义务 | 门槛要按累计人数、敏感性、重要数据、关基身份和自贸区规则逐项核对 |
| EX08 | P1 | [财政部：《政府采购需求管理办法》](https://www.mof.gov.cn/gkml/caizhengwengao/wg2021/wg202005/202109/t20210917_3753625.htm) | 采购需求调查、风险控制、绩效目标、验收方案与采购实施计划的制度基础 | 不能用品牌偏好替代功能和绩效需求；中央/地方、科研采购另有规则时从其规定 |
| EX09 | P1 | [Japan PPC：Laws and Policies under APPI](https://www.ppc.go.jp/en/legal/) | 日本个人信息保护法、命令、规则与指导的官方入口 | 英译仅供参考，日文法律文本有效；跨境、匿名加工和医疗数据需专项判断 |
| EX10 | P1 | [Singapore IMDA：Model AI Governance Framework for Agentic AI](https://www.imda.gov.sg/resources/press-releases-factsheets-and-speeches/press-releases/2026/new-model-ai-governance-framework-for-agentic-ai) | 2026 年 agentic AI 指导强调前置限权、重要人类检查点、白名单、生命周期控制与用户责任 | 治理框架并非对每个行业的强制合规清单；仍需叠加 PDPA 与行业规则 |
| EX11 | P1 | [Australian Signals Directorate：Guidelines for procurement and outsourcing](https://www.cyber.gov.au/business-government/asds-cyber-security-frameworks/ism/cyber-security-guidelines/guidelines-for-procurement-and-outsourcing) | 2026 ISM 采购/外包指导覆盖供应链、司法管辖、云位置、评估与退役风险 | 面向澳大利亚政府和关键组织；分级信息与机构风险授权决定最终控制 |
| EX12 | P1 | [Government of Canada：Directive on Automated Decision-Making scope](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/responsible-use-ai/guide-scope-directive-automated-decision-making.html) | 联邦行政决定中自动化系统的范围、影响评估、透明、公平、申诉和报告思路 | 只在适用联邦机构与行政决定范围内具有相应约束；其他用途仍有隐私安全要求 |

### 二、平台、竞品与 OEM 运维证据

| 编号 | 证据级别 | 来源与链接 | 复核时可确认的内容 | 使用限制 |
|---|---|---|---|---|
| EX13 | P2 | [ASUS Ascent GX10 support knowledge base](https://www.asus.com/us/supportonly/gx10/helpdesk_knowledge/) | GX10 已有两、三、四机连接、OS 更新、初始设置与易失性说明等支持文章入口 | 支持文章存在不等于多机性能线性，也不等于全球同一服务等级 |
| EX14 | P2 | [ASUS Ascent GX10 warranty policy](https://www.asus.com/us/networking-iot-servers/desktop-ai-supercomputer/ultra-small-ai-supercomputers/asus-ascent-gx10/helpdesk_warranty?model2Name=ASUS-Ascent-GX10) | 保修排除、送修前移除数据、跨国保修限制、可询问延保等条款 | 页面地区与具体 SKU/合同优先；不能把通用保修页视为已购现场支持 |
| EX15 | P1/P2 | [Apple MLX](https://github.com/ml-explore/mlx) | Apple silicon 的统一内存数组框架、Python/C++/C/Swift API、动态图、训练与推理示例 | 开源能力不证明 CUDA 应用无需迁移；仓库活跃度不等于企业支持 SLA |
| EX16 | P1 | [Microsoft：Windows AI / Foundry Local FAQ](https://learn.microsoft.com/en-us/windows/ai/faq) | Foundry Local 的本地推理、OpenAI-compatible API、硬件后端选择、离线行为与 SDK 稳定性提示 | 模型目录、执行提供程序和预发布 API 随版本变化；需锁定 Windows/驱动/包版本 |
| EX17 | P1 | [AMD ROCm compatibility matrix](https://rocm.docs.amd.com/en/latest/compatibility/compatibility-matrix.html) | ROCm 对 Ryzen AI Max 300 等硬件、操作系统、驱动和框架的当期支持矩阵入口 | “列入支持”不是所有算子和第三方项目同等成熟；预览版不得当作长期支持承诺 |
| EX18 | P2 | [ASUS USA：TAA-Compliant Product Lines, Q1 2026](https://www.asus.com/us/site/assets/data/TAA-flyer_Q1_2026_Final.pdf) | 文件列出特定 GX10 型号的 TAA 声明，可作为美国公共采购候选证据之一 | 必须核对采购时最新型号、产地、合同车辆及机构要求；宣传文件不是法律裁定 |

### 三、行业风险、审计与内容来源

| 编号 | 证据级别 | 来源与链接 | 复核时可确认的内容 | 使用限制 |
|---|---|---|---|---|
| EX19 | P1 | [HHS：Guidance on HIPAA risk analysis](https://www.hhs.gov/hipaa/for-professionals/security/guidance/guidance-risk-analysis/index.html) | ePHI 的机密性、完整性、可用性风险分析覆盖所有创建、接收、维护或传输介质 | 美国 HIPAA 适用性取决于实体与关系；本地处理不替代风险分析、政策和物理控制 |
| EX20 | P1 | [HHS：Guidance on HIPAA and cloud computing](https://www.hhs.gov/hipaa/for-professionals/special-topics/health-information-technology/cloud-computing/index.html) | 云处理 ePHI 时的 BAA、风险分析、SLA、备份与恢复责任 | 说明“可用云”但不为任何云或本地设备背书；合同和配置决定风险 |
| EX21 | P1 | [FDA：Good Machine Learning Practice](https://www.fda.gov/medical-devices/software-medical-device-samd/good-machine-learning-practice-medical-device-development-guiding-principles) | 医疗器械 AI/ML 的全生命周期、代表性数据、人机团队、独立测试和监测原则 | 研究原型与医疗器械用途的监管边界需依法确认；不能用本地设备绕过临床验证 |
| EX22 | P1 | [Federal Reserve：SR 26-2 Revised Guidance on Model Risk Management](https://www.federalreserve.gov/supervisionreg/srletters/SR2602.htm) | 2026-04-17 更新并替代 SR 11-7，强调按银行模型风险、规模和复杂度实施治理、验证和控制 | 适用对象与监管机构需确认；本文只借其可审计模型治理思想，不作金融合规结论 |
| EX23 | P1 | [NIST SP 800-82 Rev.3：Guide to OT Security](https://csrc.nist.gov/pubs/sp/800/82/r3/final) | 在制造、交通、楼宇和其他 OT 中兼顾性能、可靠性、安全与网络防护的指导 | 非产品认证；OT 变更需安全评估、分区和现场测试，不得直接从实验桌面连接生产控制网 |
| EX24 | P2/标准组织 | [C2PA Specifications](https://spec.c2pa.org/specifications/) | 内容来源与修改历史的可验证凭证、实现与安全指导入口 | C2PA 提供来源信号，不判断内容真假、版权归属或使用合法性；工具兼容性需测试 |
| EX25 | P1 | [U.S. Copyright Office：Copyright and Artificial Intelligence](https://www.copyright.gov/ai/) | 数字复制、AI 生成输出可版权性和训练议题的官方报告入口 | 适用于美国版权分析且政策仍在演进；项目素材许可和地区法律仍须逐项审查 |

### 四、扩展来源的审计规则

1. **制度不是标签。** 文中出现“GDPR”“HIPAA”“AI Act”“TAA”“政府采购”时，只表示该制度进入核查清单，不表示任何方案已经合规或认证。
2. **本地不是豁免。** 单机减少一类数据传输，却增加终端物理安全、补丁、密钥、备份、离职交接与失窃风险；合规结论必须覆盖完整处理活动。
3. **新版本优先。** 例如美国银行模型风险管理已由 SR 26-2 替代 SR 11-7；Windows、ROCm、DGX OS 和 OEM 固件均应记录采购/验收时版本。
4. **厂商材料只证明声明。** OEM 支持页、兼容列表和 TAA 清单可用于形成投标证据包，但合同中的 SKU、地区、保修、响应时间与替换件承诺才是可执行边界。
5. **竞品比较保持任务等价。** MLX、ROCm、Foundry Local 与 CUDA 不是抽象“生态分数”；必须用同一数据、模型、质量门槛、上下文、并发、能耗与工程时间做 POC。
6. **案例均为原创合成决策案例。** 它们基于公开事实构造，目的在于展示决策方法，不声称对应某个真实客户、真实成交或真实收益。


## DGX Spark 第三方基准与实测方法：来源审计台账

> 截止日期：2026-08-04。访问日期若无特别说明，均为 2026-08-04。
>
> 本台账只回答“这个来源能支持什么、还缺什么”，不把媒体榜单或厂商图表直接升级为普遍结论。正文引用采用 `Sxx` 编号。

### 评级规则

- **环境完整度 A**：能定位设备、模型精确制品或 revision、量化、运行时/镜像、核心命令、输入输出长度、并发、重复次数中的绝大部分；**B**：能复做主要路径，但仍缺一至两个会显著改变结果的字段；**C**：只有部分配置或图表，适合做方向性证据；**D**：主要是体验、转述或营销摘要。
- **可复现性 A**：公开原始输出/脚本且固定版本，第三方有较高概率得到同量级结果；**B**：方法清楚但存在可变镜像标签、未公开输入集、缺少原始日志等问题；**C**：只能复现测试类别，不能核验原数；**D**：无法独立复现。
- **来源属性**：官方事实只能证明规格、官方支持路径或厂商在给定配方下的结果；第三方测量不自动等于独立、无赞助或跨版本永恒有效；社区观察用于发现变量和失败模式；可复现推导必须公开公式与假设。

### 一、NVIDIA 官方规格、软件状态与官方配方

#### S01 — NVIDIA DGX Spark 产品页

- URL: https://www.nvidia.com/en-us/products/workstations/dgx-spark/
- 来源属性：厂商一手规格与营销表述。
- 环境完整度：B（硬件规格完整，性能宣称的工作负载定义不完整）。
- 可复现性：C（规格可核验；“最多 1 PFLOP”“可运行 200B”等不是可直接复做的应用基准）。
- 支持的主张：GB10；20 核 Arm CPU；128 GB LPDDR5x 统一内存；256-bit；273 GB/s；ConnectX-7 200 Gb/s；10 GbE；GB10 TDP 140 W；240 W 电源；Founders Edition 尺寸和重量；最高 1 PFLOP FP4；官方噪声声明中运行声功率/声压与空闲声功率/声压。
- 关键限定：页面脚注将峰值定位为带稀疏性的理论 FP4 运算；240 W 是随附电源额定能力而非每次推理的墙上功耗；200B 是容量/软件配方能力陈述，不是流畅度保证。
- 缺失字段：1 PFLOP 对应的具体矩阵形状、时钟、稀疏结构、可持续时间、数据搬运；“运行 200B”所用模型、量化、上下文、输出速率和内存余量；噪声测试的完整工况与测距需结合产品声明文件。

#### S02 — DGX Spark Hardware Overview

- URL: https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 来源属性：官方硬件文档。
- 环境完整度：A（规格），D（应用性能）。
- 可复现性：A（枚举硬件），D（不含性能实验）。
- 支持的主张：128 GB coherent unified system memory、273 GB/s；环境建议 5–30°C；单机官方定位到 200B、双机到 405B；接口与系统组成。
- 缺失字段：用户态真正可分配内存、不同 BIOS/显示预留、系统负载、模型制品和吞吐。

#### S03 — DGX Spark Known Issues

- URL: https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 来源属性：官方已知问题，页面 2026-08-03 更新。
- 环境完整度：A。
- 可复现性：A（问题和规避方式可检查）。
- 支持的主张：应使用随附电源适配器，其他适配器可能降性能、阻止启动或导致关机；iGPU 上 `nvidia-smi` 的显存使用量不受支持；统一内存由 CPU、GPU 和其他设备共享；`cudaMemGetInfo` 会受 swap/reclaim 影响，不能单独代表可分配容量；官方建议结合 `/proc/meminfo` 的 `MemAvailable` 与 `SwapFree`；最新优化通常先进入 NGC 容器。
- 缺失字段：不同工作负载下“安全余量”的统一数值；伙伴 OEM 的固件同步时间；回收、swap 对延迟尾部的定量影响。

#### S04 — DGX Spark Release Notes

- URL: https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 来源属性：官方版本台账。
- 环境完整度：A。
- 可复现性：A。
- 支持的主张：截至 2026 年 7 月的 DGX OS 7.5.0、580.159.03 驱动、CUDA 13.0.2、Linux 6.17、UEFI 1.110.13、EC 3.5.8 等版本组合；显示内存预留默认 2 GB、可设 4 GB；OOM 与 UMA 内存报告曾持续改进；OEM 发布节奏可能不同。
- 缺失字段：每项固件/驱动变化对指定模型吞吐、温度与空闲功耗的独立影响。

#### S05 — DGX Spark Porting Guide: Overview

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/overview.html
- 来源属性：官方移植文档。
- 环境完整度：A（架构），C（性能）。
- 可复现性：A（架构事实）。
- 支持的主张：CPU 与 iGPU 共享 128 GB 动态 UMA；缓存和内存系统概况；256-bit、273 GB/s。
- 缺失字段：应用可见有效带宽、不同访问模式、页迁移/分配器开销和持续功耗。

#### S06 — NVIDIA：DGX Spark 上的生成式 AI 性能

- URL: https://developer.nvidia.com/blog/?p=107650
- 来源属性：厂商性能博客。
- 环境完整度：B。
- 可复现性：B-（给出模型、精度、框架和 ISL/OSL/BS，但镜像 digest、完整命令和原始日志不足）。
- 支持的主张：在官方配方、输入 2048、输出 128、batch 1 下，Qwen3 14B NVFP4/TRT-LLM 为 5928.95 prompt tok/s 与 22.71 generation tok/s；GPT-OSS-20B MXFP4/llama.cpp 为 3670.42 与 82.74；GPT-OSS-120B MXFP4/llama.cpp 为 1725.47 与 55.37；Llama 3.1 8B NVFP4/TRT-LLM 为 10256.9 与 38.65；双机 Qwen3 235B NVFP4/TRT-LLM 为 23477.03 与 11.73。
- 不能支持：这些行不能用来给 TRT-LLM 与 llama.cpp 排名，因为模型、架构、精度和单/双机均不同；多模态一行的 token 口径也不能与纯文本直接等同。
- 缺失字段：精确模型 revision、请求文本、tokenizer revision、镜像 digest、warm-up、重复次数、尾延迟、功耗与质量。

#### S07 — NVIDIA 官方双机性能测试指南（开源 playbook）

- 页面 URL: https://github.com/NVIDIA/dgx-spark-playbooks/blob/main/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- Raw URL: https://raw.githubusercontent.com/NVIDIA/dgx-spark-playbooks/main/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- 来源属性：官方公开命令/运维配方。
- 环境完整度：A-。
- 可复现性：B+（命令充分，但 `latest`、release tag 而非镜像 digest/commit 会漂移）。
- 支持的主张：TRT-LLM `release:1.2.0rc6`、vLLM `25.12-py3`、SGLang `latest-cu130` 和 llama.cpp native build 的离线/在线命令；GPT-OSS-20B、ISL 128、OSL 128、单请求示例；在线路径包含 HTTP、scheduler 和 KV cache，不能与离线 harness 混算；llama.cpp 使用 `GGML_CUDA_CUB_3DOT2=on`、commit 标记 `121a`、`--mmap 0`；双链路 `ib_write_bw` 示例得到 92.57 与 97.28 Gb/s，合计约 189.85 Gb/s。
- 不能支持：189.85 Gb/s 只是指定消息尺寸、MTU、QP 的原始 RDMA 写带宽，不是 NCCL、TP all-reduce 或模型端到端带宽；SGLang 的 `latest` 无法固定历史结果。
- 缺失字段：所有容器 digest、完整原始输出、重复次数、温度、墙上功耗、相同制品在四个 runtime 的同口径结果。

#### S08 — NVIDIA：Scaling Autonomous AI Agents and Workloads with DGX Spark

- URL: https://developer.nvidia.com/blog/scaling-autonomous-ai-agents-and-workloads-with-nvidia-dgx-spark/
- 来源属性：厂商性能博客。
- 环境完整度：B。
- 可复现性：B-。
- 支持的主张：在 128K input/1K output、BS1 的官方配方中，Nemotron 3 Super 120B NVFP4/TRT-LLM 报告 99 s 端到端、44 s prefill、2855 prompt tok/s、18 generation tok/s；Qwen3.5 35B-A3B FP8/vLLM 为 73 s、41 s、3080、35.75；Qwen3 Coder Next 80B FP8/vLLM 为 89 s、54 s、2390、28.95。Qwen3 Coder Next、32K/1K 从并发 1 到 4 时总 output throughput 增长，但单请求响应恶化。Llama 3.3 70B NVFP4/TRT-LLM 从 1/2/4 台的 TTFT 为约 33.415/21.384/15.552 s，TPOT 为 269/133/72 ms。
- 支持的限定：官方也明确推理的细粒度跨节点通信不一定线性；相互独立的任务更容易近线性扩展。
- 缺失字段：模型 revision、量化产物 hash、网络拓扑细节、NCCL 指标、完整请求集、功耗与统计分布。

#### S09 — NVIDIA：NVFP4 格式说明

- URL: https://developer.nvidia.com/blog/introducing-nvfp4-for-efficient-and-accurate-low-precision-inference/
- 来源属性：厂商格式说明。
- 环境完整度：A（格式），C（具体模型质量）。
- 可复现性：A（格式定义），B（质量例子）。
- 支持的主张：NVFP4 使用 4-bit 数值，按 16 个值一组配 E4M3 scale，并有 tensor 级 FP32 scale；MXFP4 常按 32 值分组；实际存储、带宽与误差不能简单等于“参数数 × 0.5 byte”。
- 缺失字段：每个 Spark 模型导出管线的实际 metadata 开销、质量回归、kernel 覆盖与运行时兼容矩阵。

#### S10 — vLLM 官方博客：DGX Spark 配方

- URL: https://vllm.ai/blog/2026-06-01-vllm-dgx-spark
- 来源属性：运行时项目官方博客，而非 NVIDIA 独立硬件测试。
- 环境完整度：A-。
- 可复现性：B+（输入/输出、模型、镜像家族和重复方式清楚；使用 nightly，未固定 digest）。
- 支持的主张：需要面向 `sm_121` 的构建；统一内存由系统、权重、KV cache 和工作区共同占用，应留余量并限制 `max-num-seqs`；单机更适合本地、小批量；Nemotron 3 Super 120B-A12B NVFP4 在该配方中，约 1834/32 tokens 时 TTFT 1.12 s、prefill 1636 tok/s、decode 23.7 tok/s，7234/124 时 TTFT 3.84 s、prefill 1884、decode 22.9；数字是一次 warm-up 后三次中位数，usage token 计数而非 SSE chunk 数。
- 不能支持：不能将 nightly 上的配方数字视为 vLLM 或硬件永久上限；不能与不同模型/量化的 llama.cpp 数字直接排名。
- 缺失字段：镜像 digest、server 参数全量导出、功耗、温度、长时间尾延迟和跨版本回归。

#### S11 — RAPIDS on DGX Spark FAQ

- URL: https://docs.nvidia.com/spark-rapids/user-guide/26.04/faq.html
- 来源属性：NVIDIA 官方应用文档。
- 环境完整度：A（该应用）。
- 可复现性：A。
- 支持的主张：在 Spark RAPIDS 的统一内存场景中，文档建议约 0.4 的 GPU 分配比例，以免 CPU 被饿死，证明“全部内存都给 GPU”并非通用安全策略。
- 不能支持：0.4 不是 LLM 推理的普适最优值。
- 缺失字段：LLM runtime 的对应最优余量。

### 二、透明开源基准与原始日志

#### S12 — llama.cpp 官方 DGX Spark benchmark discussion

- URL: https://github.com/ggml-org/llama.cpp/discussions/16578
- 来源属性：上游开源项目维护者/社区基准讨论。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：公开 Spark 的 llama.cpp 构建、命令、模型文件、上下文深度、batch/ubatch、flash attention 与 `--mmap 0`；结果会随 2025-10 到 2026-02 的 build 显著变化；同机同制品下可拆分 `pp` 与 `tg`。
- 缺失字段：墙上功耗、温度、模型下载 hash、每次原始采样和误差条；社区机器个体状态。

#### S13 — llama.cpp 仓库中的当前 DGX Spark 原始表

- 页面 URL: https://github.com/ggml-org/llama.cpp/blob/master/benches/dgx-spark/dgx-spark.md
- Raw URL: https://raw.githubusercontent.com/ggml-org/llama.cpp/master/benches/dgx-spark/dgx-spark.md
- 来源属性：上游仓库基准记录。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：Ubuntu kernel 6.11.0-1016、driver 580.95.05、CUDA 13.0、llama.cpp commit `11fb327bf`/build 7941；`-fa 1 -ub 2048 -ngl 99 --mmap 0` 等命令；GPT-OSS-20B MXFP4、GPT-OSS-120B MXFP4、Qwen3-Coder-30B-A3B Q8_0、Qwen2.5-Coder-7B Q8_0、Gemma 3 4B Q4 等的 pp/tg 与深上下文表；batched benchmark 的 aggregate throughput。
- 不能支持：batched 表中的 262 tok/s 等不是每个用户的速率；只代表 llama.cpp/GGUF/MXFP4 等指定路径；不能推出 TRT-LLM/vLLM 排名。
- 缺失字段：功耗、质量、长时间稳态、在线调度尾延迟和 HTTP 开销。

#### S14 — DandinPower/llama.cpp_bench

- URL: https://github.com/DandinPower/llama.cpp_bench
- 来源属性：社区公开脚本与报告。
- 环境完整度：A。
- 可复现性：A-。
- 支持的主张：精确列出 Qwen/Ministral GGUF Q4_K_M 文件、测试脚本、`ngl=99`、flash attention、`--mmap 0`、batch/ubatch、深度 512/2048、重复次数；Qwen3-32B dense 约 762 pp512 tok/s、10.7 decode tok/s，而 Qwen3-30B-A3B MoE 为约 2541 与 89.3；由约 18 GB 权重和 10.7 tok/s 可作约 193 GB/s 的一阶隐含读带宽推导。
- 不能支持：273/18 的理想 roofline 不是保证；MoE 不能用全文件体积除带宽估算单 token；量化 scales、KV、激活、缓存命中会改变流量。
- 缺失字段：机器固件/驱动完整清单、功耗、温度、质量、文件 cryptographic hash。

#### S15 — Djangodevreng DGX Spark Benchmarks 数据集

- Hugging Face: https://huggingface.co/datasets/Djangodevreng/dgx-spark-benchmarks
- GitHub: https://github.com/djangodevreng/dgx-spark-benchmarks
- 来源属性：社区可下载结构化结果与日志。
- 环境完整度：A-。
- 可复现性：A-。
- 支持的主张：截至 2026-06-23，约 161 rows、17 models；原始 stdout/config；固定 seed 42、三次运行取均值，声称 run-to-run 约 2%；示例 Gemma 4 26B-A4B NVFP4 使用 vLLM `v0.23.0-aarch64-cu129-ubuntu2404`、KV FP8、prefix cache off、async on、GPU util 0.85；固定并发的 4K/8K/16K/25K 上下文，以及 Poisson open-loop Office workload 可检查 TTFT/TPOT/E2E 尾部。
- 不能支持：161 行不代表所有组合；没有能耗/环境温度；容器使用 tag 而非 digest；`bench-spark` runner 当时尚未完全公开，不能给 A+。
- 缺失字段：所有模型文件 hash、server 启动命令统一快照、墙功耗、失败重试语义、独立复核。

#### S16 — llama-benchy 通用 benchmark harness

- GitHub: https://github.com/eugr/llama-benchy
- NVIDIA 论坛说明: https://forums.developer.nvidia.com/t/new-tool-llama-benchy-llama-bench-style-benchmarking-for-any-llm-backend-vllm-sglang-llama-cpp-etc/356698
- 来源属性：开源测试工具与作者说明。
- 环境完整度：A（工具），B（论坛样例）。
- 可复现性：A-。
- 支持的主张：同一 harness 可对 OpenAI-compatible runtime 记录 pp、tg、上下文深度、并发和 JSON；适合降低客户端口径差异。
- 不能支持：同一客户端不自动消除服务器量化、KV dtype、tokenizer、scheduler、attention backend 与 chat template 差异。
- 缺失字段：每个后端都需要额外的 server manifest 和版本锁定。

#### S17 — Framework 社区：同一 GPT-OSS-120B GGUF 比较 Spark 与 Strix Halo

- URL: https://community.frame.work/t/dgx-spark-vs-strix-halo-initial-impressions/77055
- 来源属性：社区实测，命令和表格公开。
- 环境完整度：A-。
- 可复现性：B+。
- 支持的主张：同一个 59.02 GiB GPT-OSS-120B MXFP4 GGUF 与相近 llama.cpp harness 下，Spark 初始 CUDA 配置、加入 `--mmap 0` 后，以及 Strix ROCm/Vulkan 后端的 pp/tg 可比较；仅一个 mmap 参数就可改变加载与 steady result；Spark 后续上游 build 又继续提升，软件版本会改变早期“胜负”。
- 不能支持：不是纯芯片比较，因为 OS、后端和构建不同；冷加载还混入 SSD/page cache；不代表 vLLM/MLX/TRT-LLM。
- 缺失字段：完整驱动与固件、功耗、温度、重复统计和文件 hash。

### 三、媒体实测、OEM 与跨平台资料

#### S18 — ServeTheHome DGX Spark Review（四页）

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

#### S19 — ServeTheHome ASUS Ascent GX10 Review

- URL: https://www.servethehome.com/asus-ascent-gx10-review-a-new-nvidia-gb10-solution/
- 来源属性：第三方媒体，2026-01-04。
- 环境完整度：B（硬件），D（性能）。
- 可复现性：C。
- 支持的主张：ASUS 与 DGX Spark 同属 GB10/128 GB 平台；机壳、开孔、气流路径与电源适配器存在 OEM 差别，说明“同芯片”等于“同整机”的假设不成立。
- 不能支持：页面没有同口径性能与稳态热数据，不能据外观/风道直接推断更快或更凉。
- 缺失字段：热浸泡、噪声、墙功耗、同版本同模型吞吐。

#### S20 — StorageReview NVIDIA DGX Spark Review

- URL: https://www.storagereview.com/review/nvidia-dgx-spark-review-the-ai-appliance-bringing-datacenter-capabilities-to-desktops
- 来源属性：第三方媒体实测。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：vLLM online serving 的并发曲线；Qwen3-Coder-30B-A3B BF16 从 c1 27.8 output tok/s 到 c64 aggregate 166.2，FP8 从 46.5 到 482.6；Llama 3.1 8B BF16/FP8/FP4 在 c1 为 13.6/23.2/34.1，c128 aggregate 为 408.6/752.8/924.1；GPT-OSS-20B NVFP4 c1 39.7、c128 611.7；GPT-OSS-120B NVFP4 c1 31.4、c64 162.7。文章明确多并发是跨请求 aggregate output throughput。
- 不能支持：c128 的 924.1 不是单会话 924.1；不同模型、量化不能横排；文章正文不足以复做精确服务端配置。
- 缺失字段：vLLM image/commit、model revision/hash、ISL/OSL、请求数据、arrival model、warm-up、失败率、尾延迟、功耗。

#### S21 — StorageReview Dell Pro Max with GB10 Review

- URL: https://www.storagereview.com/review/dell-pro-max-with-gb10-review
- 来源属性：第三方媒体 OEM 横向与热测试，2026-03-03。
- 环境完整度：B。
- 可复现性：C+。
- 支持的主张：约一小时 Equal/Prefill-heavy/Decode-heavy 阶段；Dell CPU prefill 峰值约 87.7°C、持续 decode 约 80–83°C，GPU 峰值约 80°C、decode 约 68–71°C，NVMe 峰值约 63–64°C，NIC 在 70°C 左右；GPU telemetry 峰值约 70 W，Founders Edition ceiling 约 74 W；文中称没有明显 throttling；Acer/Gigabyte/Dell/FE/ASUS 在 AI 吞吐上大体接近，但热曲线有差别；Dell 配 280 W 适配器并使用不同 SSD。
- 不能支持：GPU telemetry 不是墙功耗、不是 GB10 140 W TDP、也不是 PSU 额定值；单轮样机不能给 OEM 永久排名；吞吐差距可能落在桌面系统运行波动内。
- 缺失字段：声压、环境温度/湿度、热电偶校准、完整 runtime 版本、模型 hash、所有原始时序、是否 vendor-provided。

#### S22 — StorageReview DGX Spark Cluster Review

- URL: https://www.storagereview.com/review/nvidia-dgx-spark-cluster-review-distributed-inference-on-dell-gigabyte-and-hp
- 来源属性：第三方媒体双机分布式实测，2026-05-11。
- 环境完整度：B+。
- 可复现性：B-。
- 支持的主张：直接 200 Gb fabric 上比较 TP=2 与 PP=2；GPT-OSS-120B 在 batch 128 Equal 中 TP 252.01、PP 554.69 aggregate tok/s，在 BS1 则 TP 39.55、PP 28.79；prefill-heavy BS128 PP 310.63、TP 164.99；Llama 3.1 8B BF16 的 crossover 随 batch/workload 变化；TP 每层多次 all-reduce，PP 每 token 主要传 activation 但有 pipeline bubble；OEM pair 间差别小于并行策略差别。
- 不能支持：PP 永远优于 TP 或反之；BS128 aggregate 不是每用户；原始 RDMA 带宽不能直接预测这些值。
- 缺失字段：精确 runtime/image、模型 revision、输入输出长度、请求数据、NCCL 拓扑 dump、功耗、重复误差。

#### S23 — The Register：Strix Halo vs DGX Spark 深度测试

- URL: https://www.theregister.com/on-prem/2025/12/25/tested-amds-strix-halo-vs-nvidias-dgx-spark/2098514
- 来源属性：第三方媒体技术测试。
- 环境完整度：B。
- 可复现性：C+。
- 支持的主张：正确区分官方 1 PFLOP sparse FP4 与推导的 dense FP4/FP8/BF16；MAMF 得到约 207 TFLOP/s FP8、101 TFLOP/s BF16，并按理论 dense 250/125 计算约 83%/81%；llama.cpp 单 batch 中 Spark 的 prefill 优势通常大于 decode，Strix 某些 Vulkan decode 可领先；vLLM BF16 Qwen3-30B-A3B 的结果与 llama.cpp 结论可不同，说明 runtime 也是测试对象。
- 不能支持：MAMF 缺 commit/完整命令，不能当成最终微基准；图表未在正文逐项给出原数；系统 OS/后端不同，不能只归因于芯片。
- 缺失字段：原始 CSV、每次运行、功耗积分、驱动/固件全量、MAMF build、模型 hashes。

#### S24 — Tom's Hardware：Apple Silicon、GB10 与 Strix Halo 的本地 AI

- URLs:
  - https://www.tomshardware.com/desktops/exploring-apple-silicons-local-ai-performance-with-the-mac-studio-and-m4-max-m4-max-beats-gb10-and-strix-halo-in-decode-throughput-but-memory-bandwidth-isnt-everything/2
  - https://www.tomshardware.com/desktops/exploring-apple-silicons-local-ai-performance-with-the-mac-studio-and-m4-max-m4-max-beats-gb10-and-strix-halo-in-decode-throughput-but-memory-bandwidth-isnt-everything/3
- 来源属性：第三方媒体跨平台测试，2026。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：用 llama.cpp/llama-benchy 比较 Qwen3.6-35B-A3B、Gemma 4 12B、GPT-OSS-120B 时，M4 Max 在部分 decode 领先 GB10，而 GB10 在 prefill、尤其长上下文可领先；能效实验采用 GPT-OSS-120B、约 pp2048 at context 32768 + output 1024，以任务 Wh 而非仅 W 比较；噪声记录给出 32.6 dBA noise floor、18 inch 测距。
- 不能支持：正文缺少所有 chart 原数、精确 GGUF hash/build/命令；方向性结论不能变成每个模型的永久排名；文章将 Metal 与 MLX 概念混写时不能用来证明二者相同。
- 缺失字段：原始 CSV、墙功耗仪表与采样、环境温度、风扇模式、完整 artifact 与重复误差。

#### S25 — Tom's Hardware：更新后空闲功耗

- URL: https://www.tomshardware.com/tech-industry/artificial-intelligence/nvidia-dgx-spark-update-cuts-idle-power-by-32-percent-or-more-hot-plug-detection-on-connectx-nic-makes-for-a-more-efficient-ai-workstation
- 来源属性：第三方媒体版本前后测量。
- 环境完整度：B-。
- 可复现性：C。
- 支持的主张：Founders Edition 在一次更新前后，连接显示器的墙上 idle 约从 37 W 降到 25 W，headless 约 22 W；文章将节省与 ConnectX hot-plug detection 联系；Dell 样机在其条件下仍约 35–37 W。说明空闲功耗强依赖固件、NIC 状态、显示和 OEM。
- 不能支持：不能把 22 W 当所有 Spark 的固定空闲值，也不能仅凭媒体因果归因拆分每项固件收益。
- 缺失字段：完整 BIOS/EC/OS/driver before-after 清单、仪表校准、稳定时间、统计误差。

#### S26 — Tom's Hardware：用户质疑 DGX Spark 性能

- URL: https://www.tomshardware.com/tech-industry/semiconductors/users-question-dgx-spark-performance
- 来源属性：二手报道，汇集社区言论。
- 环境完整度：D。
- 可复现性：D。
- 支持的主张：记录 John Carmack 等人的质疑，包括约 100 W、性能不及预期、热/重启等说法，证明市场存在“1 PFLOP 与实际应用落差”的争议。
- 不能支持：没有公开 workload、计量位置、软件版本和日志，不能据此认定 Spark 统一为“半速”“100 W 上限”或存在普遍硬件故障。
- 缺失字段：几乎全部实验字段；只可作为待验证问题来源。

### 四、跨 runtime、kernel 成熟度与集群社区证据

#### S27 — NVIDIA Forum：两台 Spark 上 vLLM/SGLang/TRT-LLM 设置与结果

- URL: https://forums.developer.nvidia.com/t/setting-up-vllm-sglang-or-tensorrt-on-two-dgx-sparks/353338
- 来源属性：社区工程讨论，含脚本/结果与后续修正。
- 环境完整度：B。
- 可复现性：B-。
- 支持的主张：同一讨论中的 GPT-OSS-120B、100 个 ShareGPT prompts、concurrency 32，早期 SGLang output 约 242.76、TRT-LLM 62.13、vLLM 292.46 aggregate tok/s；启用 CUDA Graph 后 SGLang 约 292.70，再调 batch/memory 后约 323.21。该过程直接证明一个缺失优化或 kernel bug 足以改写“框架排名”。
- 不能支持：结果存在双机/具体命令上下文歧义，TRT-LLM 配方可能未调优，不能宣布 SGLang/vLLM 永久优于 TRT-LLM；论坛中的单请求数字也不可跨帖拼接。
- 缺失字段：每次 server manifest、镜像 digest、统一模型 hash、网络/NCCL dump、失败请求与完整日志。

#### S28 — NVIDIA Forum：SM121 上 NVFP4/Marlin 路径

- URL: https://forums.developer.nvidia.com/t/marlin-fix-nvfp4-actually-works-on-sm121-dgx-spark/365119
- 来源属性：社区 kernel 调试观察。
- 环境完整度：B-。
- 可复现性：C+。
- 支持的主张：社区报告 Spark `sm_121` 与数据中心 Blackwell 的 kernel 能力/dispatch 不能简单互换；某些自动 FlashInfer/CUTLASS 路径曾慢或失败，强制 Marlin 后有人观察到约 16% 提升和约 7 GB 内存减少。用于证明“量化名相同”不代表 kernel 路径相同。
- 不能支持：缺少统一基准表和独立重复，不能把 16% 外推到所有 NVFP4 模型与版本。
- 缺失字段：精确模型、完整命令、commit/digest、原始日志、质量和功耗。

#### S29 — NVIDIA Forum + dgxarley：4 台 ASUS GX10 集群矩阵

- Forum: https://forums.developer.nvidia.com/t/multi-node-dgx-spark-cluster-4x-k3s-sglang-vllm-connectx-7-sr-iov-full-benchmark-matrix/365555
- Repo: https://github.com/vroomfondel/dgxarley
- 来源属性：社区多机部署、日志和自动化仓库。
- 环境完整度：A-。
- 可复现性：B+。
- 支持的主张：4× ASUS GX10、100 GbE mesh、MTU 9000、SGLang 0.5.9dev2/0.5.10rc0、vLLM 0.17、NCCL socket 等环境；MiniMax-M2.5-NVFP4 的 3-node PP3 与 4-node TP4/EP4 在 c1/c8 并非节点越多越快；曾出现 illegal instruction、EP crash 等 backend 成熟度问题；公开 Ansible 与日志有助复核。
- 不能支持：一套社区拓扑不能代表官方 200 Gb/s 双机；失败版本不能永久代表后续框架；网络是 100 GbE/socket 路径，不可与 RDMA 189.85 Gb/s 直接比较。
- 缺失字段：墙功耗、交换/直连时延、全部模型 hash、所有成功/失败矩阵的独立复核。

### 五、跨平台运行时定义与辅助资料

#### S30 — Apple MLX 与 MLX-LM 官方仓库

- URLs:
  - https://github.com/ml-explore/mlx
  - https://github.com/ml-explore/mlx-lm
- 来源属性：Apple Silicon 运行时一手文档。
- 环境完整度：A（支持范围）。
- 可复现性：A（安装/版本可固定）。
- 支持的主张：MLX 是面向 Apple Silicon 的独立 array framework，MLX-LM 是其语言模型工具；统一内存、lazy evaluation 等是其软件栈属性；MLX 不是 llama.cpp 的 Metal backend。
- 不能支持：MLX 不能在 DGX Spark 上作为同 runtime 对照；用 Mac+MLX 对 Spark+CUDA 比较的是平台最佳软件栈，而非纯内存或纯 silicon。
- 缺失字段：与 Spark 同模型字节、同 tokenizer、同 harness 的官方对照。

#### S31 — llama.cpp upstream repository

- URL: https://github.com/ggml-org/llama.cpp
- 来源属性：一手开源 runtime。
- 环境完整度：A。
- 可复现性：A（固定 commit 时）。
- 支持的主张：`llama-bench`/`llama-batched-bench` 工具、CUDA/Metal/Vulkan/ROCm 等后端；commit 和 build flags 必须记录。
- 不能支持：跨后端同源代码不保证 kernel、量化算子和调度完全等价。
- 缺失字段：每个测试必须另附 build 命令和硬件 manifest。

#### S32 — NVIDIA DGX Spark Quick Start Guide

- URL: https://www.nvidia.com/content/dam/en-zz/Solutions/dgx-spark/DGX-Spark-Quick-Start-Guide.pdf
- 来源属性：官方产品声明 PDF。
- 环境完整度：B+。
- 可复现性：B（IEC/声明条件可查，但不是用户实际 workload）。
- 支持的主张：官方产品合规/能耗声明可用于区分 idle、off、maximum 与 240 W PSU；PDF 版本中的声明数字应按其规定方法引用，而不能与媒体随手测量混算。
- 缺失字段：LLM 推理任务级 Wh、每个 OEM 对应文件、软件版本。

### 六、引用排除、冲突与使用边界

#### 1. 明确不进入“可排名”数据集的材料

- 只有截图、视频口播或社交媒体单句，没有 exact model、ISL/OSL、runtime version 的结果。
- 厂商/媒体写“up to”但未给命令、重复和 token 口径的数字。
- 把 240 W 电源、140 W SoC TDP、GPU telemetry 和 AC wall power 任意互换的表格。
- 把 `pp tok/s + tg tok/s` 相加成“总生成速度”的表格。
- 将多用户 aggregate tok/s 当成单用户 tok/s 的排行榜。
- 不同模型、不同 active parameters、不同量化、不同质量却按 tok/s 排名的图。
- 仅给 model name，未给 revision/制品 hash，且该名称存在 BF16、FP8、NVFP4、MXFP4、GGUF 等多个版本的记录。

#### 2. 已识别的主要冲突及解释

| 表面冲突 | 可审计解释 | 尚不能判定 |
|---|---|---|
| 1 PFLOP vs 约 101 TF BF16 | 前者是 sparse FP4 理论峰值，后者是第三方 dense BF16 微基准；精度和 sparsity 不同 | 未知实际 LLM kernel 在各形状下的完整 roofline |
| 240 W vs 60–90 W LLM | 240 W 是 PSU；STH 是特定 LLM 的墙功耗；另有 140 W GB10 TDP | 不知道任一未公开 workload 的实际功耗 |
| 双口 96 Gb/s vs RDMA 189.85 Gb/s | STH 早期 iperf3 与官方后期双 RDMA link、工具/协议/软件不同 | 不能据此给所有固件或 NCCL 应用吞吐 |
| FE 40–45 W idle vs 22–25 W | 软件/固件、ConnectX 热插拔、headless/显示与时间不同 | OEM 同版本并非都达到后一数字 |
| 某框架“第一”后又被追平 | CUDA Graph、attention backend、kernel bug、batch/memory 参数与版本改变 | 没有严格同制品同版本矩阵时不能排名 |
| Mac decode 领先、Spark prefill/任务能耗领先 | decode 更偏权重流，prefill 更偏矩阵计算；完成时间也影响总 Wh | 不能外推到任意模型、runtime 和上下文 |

#### 3. 来源覆盖统计

- 官方规格/文档/配方：S01–S11、S32，共 12 组。
- 公开脚本、仓库或结构化原始结果：S12–S17、S29–S31，共 9 组。
- 第三方媒体测量：S18–S26，共 9 组。
- 社区 runtime/kernel 观察：S27–S29，共 3 组（S29 同时属于公开仓库）。
- 核心论点均至少由“一手定义/规格”与“一项实测或公开日志”分开支撑；有争议但环境不全的项目在正文只标作方向性或不可推断。
