# NVIDIA GPU 与端到端平台专题扩展设计

## 目标

在现有 DGX Spark 深度报告中追加一组可独立阅读、又能串成完整数据路径的 NVIDIA 平台专题。内容从 GPU 微架构一直延伸到机柜、网络与集合通信，严格区分公开规格、理论峰值、软件能力和真实系统行为。

## 文档结构

新增七篇正文与一份共享来源账本：

1. `nvidia-gpu-architecture-evolution.md`：Tesla 至 Rubin 的代际演进，区分数据中心、专业图形和消费分支。
2. `nvidia-gpu-specifications-reference.md`：代表芯片与系统规格、精度口径、互连和功耗的可比表。
3. `nvidia-memory-systems.md`：寄存器、共享内存、缓存、GDDR/HBM、统一虚拟内存、Grace 一致性与显存池边界。
4. `nvidia-server-rack-systems.md`：PCIe GPU、HGX、DGX、SuperPOD、GB200/GB300 NVL72 与机柜级供电散热网络。
5. `nvidia-pcie-nvlink-cxl-data-path.md`：PCIe、BAR1、GPUDirect、NVLink、NVSwitch、CXL 的职责和端到端数据路径。
6. `nvidia-rdma-infiniband-roce.md`：RDMA verbs、InfiniBand、RoCE、ConnectX、BlueField、GPUDirect RDMA 与拥塞治理。
7. `nvidia-nccl-end-to-end.md`：NCCL 拓扑发现、collective 算法、传输选择、RAS、调优、性能测量和故障定位。
8. `sources-nvidia-platform.md`：统一使用 `NP01…` 编号，记录来源等级、访问日期、支持主张和边界。

## 内容边界

“规格”只选能代表代际或系统形态的产品，不试图穷举每个 SKU。架构趋势以 NVIDIA 白皮书、官方产品资料、CUDA/NCCL/Networking 文档和标准组织资料为主；未公开的晶体管、缓存、链路或未来产品细节标记为未公开。Rubin 等未来平台只写官方已确认的路线和系统级信息，不把路线图目标写成已交付实测。

## 集成与验收

README 增加专题入口；组装脚本在硬件分册之后插入七篇正文，并将共享来源账本并入总参考来源；引用审计加入新文件。完成后运行篇幅、引用、重复段落、Markdown、链接、秘密和 Git whitespace 检查。最终提交推送到现有公开仓库，并用远端 commit SHA 与主文档 blob SHA 核验。
