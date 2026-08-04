# NVIDIA GPU 平台专题来源台账

> 访问日期：2026-08-04（Asia/Shanghai）<br>
> 本账本服务于 GPU 架构、规格、内存、机柜、PCIe/NVLink、RDMA 与 NCCL 七篇专题。正文以 `[NPxx]` 引用。除 PCIe、CXL 等开放标准的规范组织外，产品参数和实现行为优先采用 NVIDIA 官方文档；新闻稿中的未来时间表与性能倍数只按厂商声明处理。

## 证据等级与使用规则

- **A1**：官方编程指南、架构白皮书、用户指南、数据表、规范组织资料；可支持明确机制和规格。
- **A2**：官方技术博客、参考架构、产品页；可解释设计与部署口径，营销性倍数不作为独立实测。
- **A3**：官方新闻稿与路线图；只支持“厂商在该日期披露了什么”，不证明尚未交付产品的最终规格。
- **A4**：NVIDIA 官方开源仓库；适合支持工具用法、测试指标和实现入口，具体发行版仍应对照 Release Notes。

## 架构与兼容性

### [NP01] CUDA Toolkit、驱动与 GPU 架构矩阵

- URL：https://docs.nvidia.com/datacenter/tesla/drivers/latest/cuda-toolkit-driver-and-architecture-matrix.html
- 等级：A1
- 支持：Fermi 至 Blackwell 的 Compute Capability、CUDA 工具链支持边界和驱动分支寿命。

### [NP02] CUDA Programming Guide：Compute Capabilities

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/05-appendices/compute-capabilities.html
- 等级：A1
- 支持：Compute Capability 的定义、架构/家族特定目标与后缀；CC 不等于 CUDA 版本。

### [NP03] NVIDIA Fermi Compute Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/about-us/documents/Fermi_Compute_Architecture_Whitepaper.pdf
- 等级：A1
- 支持：Fermi SM、统一 L2、ECC、GigaThread 与并发内核等代际特征。

### [NP04] NVIDIA Kepler GK110 Architecture Whitepaper

- URL：https://www.nvidia.com/content/PDF/kepler/NVIDIA-Kepler-GK110-Architecture-Whitepaper.pdf
- 等级：A1
- 支持：Kepler SMX、Hyper-Q、Dynamic Parallelism 与功耗效率方向。

### [NP05] NVIDIA Maxwell GM204 Architecture Whitepaper

- URL：https://international.download.nvidia.com/geforce-com/international/pdfs/GeForce_GTX_980_Whitepaper_FINAL.PDF
- 等级：A1
- 支持：Maxwell SMM 的分区、调度与能效变化；该白皮书是 GM204 图形产品口径。

### [NP06] NVIDIA Tesla P100 / Pascal GP100 Whitepaper

- URL：https://images.nvidia.com/content/pdf/tesla/whitepaper/pascal-architecture-whitepaper.pdf
- 等级：A1
- 支持：GP100、HBM2、第一代 NVLink、统一内存寻址与 FP16。

### [NP07] NVIDIA Tesla V100 / Volta Architecture Whitepaper

- URL：https://images.nvidia.com/content/volta-architecture/pdf/volta-architecture-whitepaper.pdf
- 等级：A1
- 支持：Volta Tensor Core、独立线程调度、HBM2 与第二代 NVLink。

### [NP08] NVIDIA Turing GPU Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/design-visualization/technologies/turing-architecture/NVIDIA-Turing-Architecture-Whitepaper.pdf
- 等级：A1
- 支持：Turing RT Core、Tensor Core、INT/FP 并发与缓存层级变化。

### [NP09] NVIDIA A100 Tensor Core GPU Architecture Whitepaper

- URL：https://images.nvidia.com/aem-dam/en-zz/Solutions/data-center/nvidia-ampere-architecture-whitepaper.pdf
- 等级：A1
- 支持：Ampere TF32、结构化稀疏、第三代 Tensor Core、MIG、HBM2e 与 NVLink 3。

### [NP10] NVIDIA H100 Tensor Core GPU Architecture Whitepaper

- URL：https://resources.nvidia.com/en-us-tensor-core/nvidia-h100-tensor-core-gpu-architecture
- 等级：A1
- 支持：Hopper Transformer Engine、FP8、DPX、TMA、Thread Block Cluster、MIG 与 NVLink 4。

### [NP11] NVIDIA Blackwell Architecture

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 等级：A2
- 支持：第二代 Transformer Engine、第五代 NVLink、RAS、机密计算和 Blackwell 家族级能力。

### [NP12] NVIDIA Rubin Platform Announcement

- URL：https://nvidianews.nvidia.com/news/rubin-platform-ai-supercomputer
- 等级：A3
- 支持：Vera CPU、Rubin GPU、NVLink 6、ConnectX-9、BlueField-4、Spectrum-6 的平台级披露与 NVIDIA 公布的时间表。

### [NP13] CUDA Programming Guide：Introduction

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/01-introduction/introduction.html
- 等级：A1
- 支持：CUDA 于 2006 年推出及 CUDA 编程模型的基本定位。

## 代表产品规格

### [NP14] Tesla K40 GPU Accelerator Board Specification

- URL：https://www.nvidia.com/content/PDF/kepler/Tesla-K40-Active-Board-Spec-BD-06949-001_v03.pdf
- 等级：A1
- 支持：K40 板卡、显存、带宽、功耗与接口规格。

### [NP15] Tesla P100 Data Sheet

- URL：https://images.nvidia.com/content/tesla/pdf/nvidia-tesla-p100-datasheet.pdf
- 等级：A1
- 支持：P100 PCIe/SXM2 的显存、带宽、精度与互连规格差异。

### [NP16] Tesla V100 Data Sheet

- URL：https://images.nvidia.com/content/technologies/volta/pdf/tesla-v100-datasheet-letter-fnl-web.pdf
- 等级：A1
- 支持：V100 PCIe/SXM2 的 HBM2、Tensor 性能、NVLink 与功耗。

### [NP17] NVIDIA T4 Data Sheet

- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/Data-Center/tesla-t4/t4-tensor-core-product-brief.pdf
- 等级：A1
- 支持：T4 的 16GB GDDR6、70W、PCIe 与推理精度能力。

### [NP18] NVIDIA A100 Tensor Core GPU Data Sheet

- URL：https://www.nvidia.com/content/dam/en-zz/Solutions/Data-Center/a100/pdf/nvidia-a100-datasheet-nvidia-us-2188504-web.pdf
- 等级：A1
- 支持：A100 40GB/80GB、PCIe/SXM、HBM2e、MIG、NVLink 与功耗口径。

### [NP19] NVIDIA H100 Tensor Core GPU Data Sheet

- URL：https://resources.nvidia.com/en-us-tensor-core/nvidia-h100-datasheet
- 等级：A1
- 支持：H100 PCIe/SXM/NVL 的 HBM、带宽、功耗、NVLink 与精度规格。

### [NP20] NVIDIA H200 Tensor Core GPU

- URL：https://www.nvidia.com/en-us/data-center/h200/
- 等级：A1
- 支持：H200 141GB HBM3e、4.8TB/s 级带宽及 HGX/DGX 形态。

### [NP21] NVIDIA Blackwell GPU / B200

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-architecture/
- 等级：A2
- 支持：B200 家族能力、第五代 NVLink、Transformer Engine 与数据中心系统语境。

### [NP22] NVIDIA Blackwell Ultra / B300

- URL：https://www.nvidia.com/en-us/data-center/technologies/blackwell-ultra/
- 等级：A2
- 支持：B300/Blackwell Ultra 的公开显存与推理精度方向；动态产品规格需按访问日期理解。

### [NP23] NVIDIA DGX Spark Hardware Overview

- URL：https://docs.nvidia.com/dgx/dgx-spark/hardware.html
- 等级：A1
- 支持：GB10 的 CPU/GPU、128GB LPDDR5x 一致性统一内存、带宽、端口和功耗。

### [NP24] Data Center GPU Line Card

- URL：https://resources.nvidia.com/en-us-data-center-overview/data-center-gpu-line-card
- 等级：A1
- 支持：现售数据中心 GPU 的形态、容量与定位交叉核验。

## 内存、互连与数据路径

### [NP25] CUDA Programming Guide：Memory Spaces

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/03-advanced/memory-spaces.html
- 等级：A1
- 支持：寄存器、local、shared、global、constant、texture 等 CUDA 内存空间与作用域。

### [NP26] CUDA C++ Best Practices Guide：Memory Optimizations

- URL：https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html
- 等级：A1
- 支持：合并访问、共享内存、有效带宽、固定页内存与数据传输优化。

### [NP27] CUDA Programming Guide：Unified Memory

- URL：https://docs.nvidia.com/cuda/cuda-programming-guide/04-special-topics/unified-memory.html
- 等级：A1
- 支持：托管内存、页迁移、按需访问、预取与超额订阅的语义。

### [NP28] Grace Hopper Superchip Architecture In-Depth

- URL：https://developer.nvidia.com/blog/nvidia-grace-hopper-superchip-architecture-in-depth/
- 等级：A2
- 支持：NVLink-C2C、CPU/GPU 一致性内存、Hopper HBM 与 Grace LPDDR 的地址访问路径。

### [NP29] NVIDIA Multi-Instance GPU User Guide

- URL：https://docs.nvidia.com/datacenter/tesla/mig-user-guide/index.html
- 等级：A1
- 支持：MIG 对计算、显存、缓存和带宽资源的隔离与受支持产品边界。

### [NP30] NVIDIA NVLink

- URL：https://www.nvidia.com/en-us/data-center/nvlink/
- 等级：A2
- 支持：NVLink/NVSwitch 的代际定位、域规模和厂商带宽口径。

### [NP31] NVIDIA NVLink-C2C

- URL：https://www.nvidia.com/en-us/data-center/nvlink-c2c/
- 等级：A2
- 支持：芯粒间/CPU-GPU 一致性互连及与 PCIe 的功能边界。

### [NP32] CUDA for Tegra：I/O Coherency and Unified Memory

- URL：https://docs.nvidia.com/cuda/cuda-for-tegra-appnote/index.html
- 等级：A1
- 支持：集成 GPU/SoC 上的一致性、缓存与内存类型注意事项；不能无条件外推到离散 GPU。

### [NP33] PCI Express Base Specification Overview

- URL：https://pcisig.com/pci-express-6.0-specification
- 等级：A1
- 支持：PCIe 代际、链路与协议开销的规范组织口径。

### [NP34] Compute Express Link Specifications

- URL：https://computeexpresslink.org/cxl-specification/
- 等级：A1
- 支持：CXL.io、CXL.cache、CXL.mem 的标准角色；不证明任一 NVIDIA 产品实现了全部协议。

### [NP35] NVIDIA GPUDirect RDMA Documentation

- URL：https://docs.nvidia.com/cuda/gpudirect-rdma/index.html
- 等级：A1
- 支持：第三方 PCIe 设备直接访问 GPU 显存、内存注册、BAR、拓扑与同步语义。

### [NP36] NVIDIA GPUDirect Storage Overview Guide

- URL：https://docs.nvidia.com/gpudirect-storage/overview-guide/index.html
- 等级：A1
- 支持：存储到 GPU 的直接数据路径、cuFile、兼容路径与回退边界。

### [NP37] CUDA Runtime API：Peer Device Memory Access

- URL：https://docs.nvidia.com/cuda/cuda-runtime-api/group__CUDART__PEER.html
- 等级：A1
- 支持：CUDA P2P 能力查询、启用、限制与错误语义。

### [NP38] NVIDIA System Management Interface Documentation

- URL：https://docs.nvidia.com/deploy/nvidia-smi/index.html
- 等级：A1
- 支持：`nvidia-smi topo`、链路、设备状态与拓扑观测入口。

## 机柜与数据中心系统

### [NP39] NVIDIA DGX GB Rack Scale Systems User Guide：Hardware

- URL：https://docs.nvidia.com/dgx/dgxgb200-user-guide/hardware.html
- 等级：A1
- 支持：GB200/GB300 NVL72 的计算托盘、NVLink 交换托盘、背板、供电、液冷、管理与托盘网络组成。

### [NP40] NVIDIA DGX GB Rack Scale Systems User Guide

- URL：https://docs.nvidia.com/dgx/dgxgb200-user-guide/index.html
- 等级：A1
- 支持：单 NVL72 与八机柜 SuperPOD 的系统边界、运维和软件栈导航。

### [NP41] NVIDIA GB300 NVL72 Enterprise Reference Architecture：Components

- URL：https://docs.nvidia.com/enterprise-reference-architectures/nvl72-ai-factory/latest/components.html
- 等级：A2
- 支持：GB300 NVL72 的机柜功耗、显存、ConnectX-8、BlueField-3、NVSwitch 和网络角色。

### [NP42] NVIDIA GB300 NVL72 Enterprise Reference Architecture：Logical Network

- URL：https://docs.nvidia.com/enterprise-reference-architectures/nvl72-ai-factory/latest/network-logical-architecture.html
- 等级：A2
- 支持：东西向计算网、南北向客户/存储网、管理网与多平面设计。

### [NP43] NVIDIA DGX SuperPOD Reference Architecture

- URL：https://docs.nvidia.com/dgx-superpod/reference-architecture-scalable-infrastructure-h100/latest/index.html
- 等级：A2
- 支持：传统 DGX/HGX 节点、计算 fabric、存储 fabric、管理网络与扩展单元设计。

### [NP44] NVIDIA Mission Control Systems Administration Guide

- URL：https://docs.nvidia.com/mission-control/docs/systems-administration-guide/latest/overview.html
- 等级：A1
- 支持：DGX B200、GB200、GB300 的集群管理、控制平面与故障恢复范围。

### [NP45] NVIDIA Data Center GPU Manager Documentation

- URL：https://docs.nvidia.com/datacenter/dcgm/latest/index.html
- 等级：A1
- 支持：GPU 健康、诊断、遥测、策略与集群观测能力。

## RDMA、InfiniBand、RoCE 与网络适配器

### [NP46] NVIDIA GPUDirect RDMA Design Considerations

- URL：https://docs.nvidia.com/cuda/gpudirect-rdma/index.html#design-considerations
- 等级：A1
- 支持：PCIe 拓扑距离、IOMMU、内存钉住、同步和注册缓存等设计约束。

### [NP47] NVIDIA DOCA RDMA Programming Guide

- URL：https://docs.nvidia.com/doca/archive/3-1-0/doca-rdma/index.html
- 等级：A1
- 支持：RDMA 资源、内存映射、连接、任务与完成语义。

### [NP48] NVIDIA MLNX_OFED Documentation

- URL：https://docs.nvidia.com/networking/display/mlnxofedv24103250
- 等级：A1
- 支持：Verbs、RoCE、InfiniBand、驱动与用户态栈的官方实现入口。

### [NP49] NVIDIA RoCE Documentation

- URL：https://docs.nvidia.com/networking/display/mlnxofedv24103250/rdma+over+converged+ethernet+(roce)
- 等级：A1
- 支持：RoCE v1/v2、GID、优先级、ECN/PFC 与配置观测。

### [NP50] NVIDIA InfiniBand Architecture Overview

- URL：https://docs.nvidia.com/networking/display/ibdiagnetutilityv2250/infiniband+architecture+overview
- 等级：A1
- 支持：HCA、交换机、子网管理、LID/GID 与 InfiniBand fabric 基本角色。

### [NP51] NVIDIA ConnectX-7 SmartNIC

- URL：https://www.nvidia.com/en-us/networking/ethernet/connectx-7/
- 等级：A1
- 支持：ConnectX-7 的 Ethernet/InfiniBand、速率、RDMA、GPUDirect 与卸载能力。

### [NP52] NVIDIA ConnectX-8 SuperNIC

- URL：https://www.nvidia.com/en-us/networking/ethernet/connectx-8/
- 等级：A1
- 支持：ConnectX-8 的 800Gb/s 级网络、RoCE、GPUDirect、拥塞控制和遥测能力。

### [NP53] NVIDIA BlueField-3 DPU

- URL：https://www.nvidia.com/en-us/networking/products/data-processing-unit/
- 等级：A1
- 支持：BlueField-3 的 DPU、网络/存储/安全卸载定位；与纯计算 HCA 的职责区分。

### [NP54] NVIDIA SHARP In-Network Computing

- URL：https://docs.nvidia.com/networking/display/sharpv311
- 等级：A1
- 支持：聚合运算卸载、SHARP manager/daemon 与支持条件；不等同于任意 NCCL 作业自动启用。

## NCCL 与集合通信

### [NP55] NVIDIA NCCL Documentation

- URL：https://docs.nvidia.com/deeplearning/nccl/
- 等级：A1
- 支持：当前 NCCL 发行说明、安装指南和用户指南入口。

### [NP56] NCCL User Guide：Collective Operations

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/collectives.html
- 等级：A1
- 支持：AllReduce、Broadcast、Reduce、AllGather、ReduceScatter、AlltoAll、Gather、Scatter 等语义。

### [NP57] NCCL User Guide：Environment Variables

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/env.html
- 等级：A1
- 支持：网络、P2P、算法、协议、调试与 RAS 环境变量；版本适用性以当前文档为准。

### [NP58] NCCL User Guide：Troubleshooting

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting.html
- 等级：A1
- 支持：GPU Direct、ACS、ATS、共享内存、容器拓扑、网络选择与故障诊断。

### [NP59] NCCL User Guide：RAS

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting/ras.html
- 等级：A1
- 支持：NCCL 2.24 起的 RAS 健康查询、默认地址、状态与异常解释；2.29 起监控模式。

### [NP60] NVIDIA nccl-tests

- URL：https://github.com/NVIDIA/nccl-tests
- 等级：A4
- 支持：集合通信性能测试、`algbw`/`busbw` 输出和多进程启动方式。

### [NP61] NCCL User Guide：Communicator Creation and Error Handling

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/communicators.html
- 等级：A1
- 支持：communicator 生命周期、异步错误、abort/finalize 及多 communicator 注意事项。

### [NP62] NCCL User Guide：Quality of Service

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/usage/communicators.html#quality-of-service
- 等级：A1
- 支持：traffic class、QoS 与 communicator 配置边界。

### [NP63] NCCL User Guide：GPU Troubleshooting

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting/gpu_troubleshooting.html
- 等级：A1
- 支持：本机 P2P、GPUDirect RDMA、DMA-BUF、ACS/ATS 与 `/sys` 拓扑发现。

### [NP64] NCCL API Reference

- URL：https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/api.html
- 等级：A1
- 支持：NCCL API、数据类型、操作符、group semantics 和错误码。
