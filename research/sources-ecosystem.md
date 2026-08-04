# NVIDIA DGX Spark 生态、市场、竞品与场景：来源台账

> 检索与复核日期：2026-08-04（Asia/Shanghai）。本台账服务于 `research/ecosystem.md`。价格、库存、促销、软件版本和认证名单都是动态信息；文中所有此类信息均应连同“查询日期、地区、税费口径、配置”阅读。优先级按：厂商产品/文档/公告（P1）＞合作方官方材料（P2）＞开发者论坛与可复现测试（P3）＞媒体评测（P4）。P3、P4 只用于发现风险或补充体验，不用于证明市场份额、销量和未披露财务结论。

## A. NVIDIA 产品、价格、认证与发布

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

## B. DGX OS、开发工具、企业支持与社区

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

## C. OEM 与渠道产品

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

## D. ISV、模型与开发者工作流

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

## E. 教育、科研、企业与行业场景

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E48 | P1 | [DGX Spark 发货与早期采用者实录](https://blogs.nvidia.com/blog/live-dgx-spark-delivery/) | 2025-10-13 后持续更新 | NYU、ASU、Zipline、Refik Anadol、Ollama、Roboflow、Serve Robotics 等案例线索 | NVIDIA 自有叙事；不是独立 ROI 研究 |
| E49 | P1 | [DGX Spark Powers Big Projects in Higher Education](https://blogs.nvidia.com/blog/dgx-spark-higher-education/) | 2026-02-12 | IceCube/南极、Harvard、ASU、Mississippi State、Delaware、Stanford、IST Austria 等用例 | 案例选择存在成功案例偏差；不推断普遍采用率 |
| E50 | P1 | [NVIDIA Physical AI three-computer model](https://blogs.nvidia.com/blog/three-computers-robotics/) | 2025-08 更新 | DGX 训练、Omniverse/RTX PRO 模拟、Jetson 边缘推理的链路 | Spark 只覆盖其中部分研发/原型任务 |
| E51 | P1 | [Physical AI / Metropolis expanded hardware support](https://blogs.nvidia.com/blog/physical-ai-partners-metropolis-updates-siggraph/) | 2025 | Metropolis 组件可覆盖 RTX PRO、DGX Spark、Jetson Thor | 具体组件/版本需按项目验证 |

## F. 公平竞品比较的一手来源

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

## G. 云 GPU、成本方法与动态价格

| 编号 | 级别 | 来源与链接 | 发布/更新时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E63 | P1 | [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) | 动态页 | 按秒/小时、无长期承诺、存储/网络等分项成本 | 精确 GPU 实例价格必须指定区域、OS、购买方式 |
| E64 | P1 | [AWS EC2 Capacity Blocks for ML Pricing](https://aws.amazon.com/ec2/capacityblocks/pricing/) | 动态页，2026-08-04 复核 | H100/B200 Capacity Blocks 的地区与每实例/每 GPU 展示价 | 容量块、按需、Spot 不能混用；仅作量级核验 |
| E65 | P1 | [Google Cloud Accelerator-optimized VM Pricing](https://cloud.google.com/products/compute/pricing/accelerator-optimized) | 动态页，2026-08-04 复核 | A2/A3/A4、按需/Spot/CUD/DWS 结构与具体地区表 | 价格动态且不总含存储、网络、税；文章不给全球统一“每小时”结论 |
| E66 | P1 | [Google Cloud GPU Pricing](https://cloud.google.com/products/compute/gpus-pricing) | 动态页 | GPU、虚拟工作站许可、区域、承诺折扣的计价逻辑 | 附加 GPU 与 accelerator-optimized VM 口径不同 |
| E67 | P2 | [Lambda GPU Cloud Instances](https://lambda.ai/instances) | 动态页 | H100/H200/B200 按需与集群产品、预装 CUDA/PyTorch | 实时价和容量需登录/区域核验 |
| E68 | P1 | [AWS single-GPU P5 announcement](https://aws.amazon.com/about-aws/whats-new/2025/08/amazon-p5-single-gpu-instances-now-available/) | 2025-08-12 | 单 H100 P5.4xlarge、可按需/Spot/Savings Plans 的地区 | 发布时地区后续可能扩展 |

## H. 风险与社区观察（只作线索）

| 编号 | 级别 | 来源与链接 | 时间 | 本文采用的信息 | 限制与备注 |
|---|---|---|---|---|---|
| E69 | P3 | [DGX Spark thermal throttling 讨论](https://forums.developer.nvidia.com/t/dgx-spark-thermal-throttling/349647) | 2025-10 起 | 有用户报告热降频，提醒采购前做持续负载验证 | 个案，不能推断普遍故障率 |
| E70 | P3 | [DGX Spark boot/recovery 讨论](https://forums.developer.nvidia.com/t/dgx-wont-boot-tried-all-documented-methods-from-public-documentation-and-this-forum/373187) | 2026-06 | 固件更新/无显示恢复体验线索 | 个案；最终处理需走官方支持 |
| E71 | P3 | [Best GB10 clone 讨论](https://forums.developer.nvidia.com/t/best-gb10-clone/362668) | 2026-03 | 社区认为同板性能差异可能小，重点比较散热、SSD、固件、服务 | 主观体验；不用于排行 |
| E72 | P3 | [NVIDIA official Known Issues 入口](https://docs.nvidia.com/dgx/dgx-spark/index.html) | 动态文档 | `nvidia-smi` 内存报告、CUDA、显示器唤醒等已知问题入口 | 应优先于论坛个案 |
| E73 | P1 | [DGX Spark Regulatory Compliance Information](https://docs.nvidia.com/dgx/dgx-spark/compliance.html) | 2026-07 前后更新 | 欧盟技术信息中的最大/空闲/关闭功率测试值、端口与环境/安全要求 | 特定法规测试条件，不等于每种工作负载的插座功耗 |

## 证据使用规则

1. **价格**：必须同时写明查询日、国家/地区、币种、税费与配置。发布价与当前价并列时明确二者不同。人民币换算只用于预算情景，必须写汇率假设，不把换算价当中国零售价。
2. **库存/上市**：`available`、`shipping`、`out of stock`、`preorder`、`announced` 分开记录。NVIDIA 认证不等于当地有货。
3. **性能**：FP4 稀疏峰值、TOPS、tokens/s、首 token 延迟、批量吞吐、能耗、模型质量分开。没有相同软件版本、模型、量化、上下文、并发、功耗条件，就不下“快几倍”结论。
4. **参数规模**：把“模型权重能装下”“能启动”“可交互”“达到 SLA”“可微调”“可从头训练”视为六件不同的事。
5. **生态状态**：`收到样机/测试`、`发布 Arm64 版本`、`厂商支持`、`NVIDIA 认证`、`企业支持合同`是不同层级，不互相替代。
6. **市场规模**：不引用无审计口径的“个人 AI 超算市场规模”；正文只给 bottom-up/TAM-SAM-SOM 方法、变量、数据源和敏感性分析，不伪造销量或份额。
7. **用户论坛**：用于形成验证清单和风险假设，不用于计算缺陷率、NPS、市场份额或销量。
8. **厂商案例**：用于证明“存在该场景”，不用于证明一般客户都能获得相同 ROI。
