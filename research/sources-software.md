# NVIDIA DGX Spark 软件栈、开发运维与工作流：来源台账

> 访问日期统一为 **2026-08-04（Asia/Shanghai）**。本文采用“主张—来源”编号：正文中的 `[Sxx]` 对应本表。除非另有说明，A 级为 NVIDIA 官方产品文档、官方开发门户或 NVIDIA 官方仓库；B 级为相关开源项目/发行版的一手文档；C 级为社区资料，只能证明“有人做过”，不能证明 NVIDIA 支持；D 级为作者推导、操作建议或待实机验证内容。动态页面、容器标签和支持矩阵可能变化，部署当天必须复核。

## 1. NVIDIA 官方产品与运维资料（A级）

### S01 — DGX Spark User Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark/index.html
- 来源等级：A（NVIDIA 官方产品手册）
- 支持主张：用户指南目录与产品软件入口；本地/远程使用方式；更新、恢复、软件和支持文档的权威索引。
- 使用边界：网页持续更新，不能把某次抓取到的版本号永久固化。

### S02 — DGX Spark Release Notes

- URL: https://docs.nvidia.com/dgx/dgx-spark/release-notes.html
- 来源等级：A
- 支持主张：截至访问日 Founders Edition 当前栈为 DGX OS 7.5.0、驱动 580.159.03、CUDA Toolkit 13.0.2、Canonical Kernel 6.17；2026 年各次 OTA 的新增与修复；合作伙伴 GB10 系统更新节奏可能不同。
- 使用边界：版本表仅明确适用于 Founders Edition；写作后的新版本应以在线表为准。

### S03 — Initial Setup - First Boot

- URL: https://docs.nvidia.com/dgx/dgx-spark/first-boot.html
- 来源等级：A
- 支持主张：本地显示器与网络 appliance 两种首次配置路径；初次安装需要稳定网络、可能多次重启、安装过程中不得断电；完成后可用 NVIDIA Sync、SSH、远程桌面或本地方式访问。

### S04 — DGX Dashboard

- URL: https://docs.nvidia.com/dgx/dgx-spark/dgx-dashboard.html
- 来源等级：A
- 支持主张：Dashboard 提供指标、更新、设置及集成 JupyterLab；JupyterLab 按工作目录创建虚拟环境；用户端口记录在 `/opt/nvidia/dgx-dashboard-service/jupyterlab_ports.yaml`；远程访问可用 NVIDIA Sync 或 SSH 隧道，Dashboard 默认本地端口 11000。

### S05 — DGX OS

- URL: https://docs.nvidia.com/dgx/dgx-spark/dgx-os.html
- 来源等级：A
- 支持主张：DGX OS 是 Ubuntu 基础上的 NVIDIA 测试/优化系统；提供驱动、平台配置、安全更新；Spark 的恢复流程不同于企业 DGX，不能使用 Enterprise Download Center 的通用 DGX OS ISO；发布节奏与支持说明。

### S06 — NVIDIA Container Runtime for Docker on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/nvidia-container-runtime-for-docker.html
- 来源等级：A
- 支持主张：NVIDIA Container Toolkit 与 Docker 集成预装；`--gpus all` 暴露 GPU；官方 CUDA 容器验证命令；runtime、权限及驱动/容器不匹配诊断。

### S07 — NGC on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/ngc.html
- 来源等级：A
- 支持主张：Spark 需要 ARM64 版 NGC CLI；NIM 使用 NGC Personal API Key 并以 `$oauthtoken` 登录；不是所有 NIM 都有 Spark profile；固定容器标签、外置数据卷、密钥保护等最佳实践。

### S08 — OS and Component Update Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark/os-and-component-update.html
- 来源等级：A
- 支持主张：首选 DGX Dashboard 更新；手工路径为 `apt update/dist-upgrade`、`fwupdmgr refresh/upgrade` 和重启；更新前稳定供电、保存工作、准备恢复方案并选择维护窗口；Founders Edition 限定。

### S09 — System Recovery

- URL: https://docs.nvidia.com/dgx/dgx-spark/system-recovery.html
- 来源等级：A
- 支持主张：Founders Edition 恢复介质为 NVIDIA 提供的 `tar.gz`，不是 ISO；需至少 16GB U 盘、本地显示器和有线键盘；恢复会彻底擦除内置 SSD；OEM 系统须使用厂商介质。

### S10 — DGX Spark Known Issues

- URL: https://docs.nvidia.com/dgx/dgx-spark/known-issues.html
- 来源等级：A
- 支持主张：iGPU 的 `nvidia-smi` 可能显示 `Memory-Usage: Not Supported`；UMA 中 `cudaMemGetInfo` 不包含可从 swap/页缓存回收的潜在内存；调试时可在停止工作负载后清页缓存；系统 CUDA 版本与硬件经该次系统更新验证，最新框架性能通常通过 NGC 容器提供。

### S11 — Spark Stacking / ConnectX-7 Networking

- URL: https://docs.nvidia.com/dgx/dgx-spark/spark-clustering.html
- 来源等级：A
- 支持主张：物理 QSFP/CX-7 连接注意事项；连接多台 Spark 的官方入口；可在验证后扩展至 Slurm、Kubernetes、Docker 或 Singularity 等编排。

### S12 — Connect Two Sparks Playbook

- URL: https://build.nvidia.com/spark/connect-two-sparks/stacked-sparks
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/connect-two-sparks/README.md
- 来源等级：A（NVIDIA 官方开发门户及官方仓库）
- 支持主张：相同用户名、QSFP 物理连接、`ibdev2netdev` 识别 Up 接口、netplan/临时 IP 配置、双向免密 SSH、验证和回滚步骤；200GbE 直连的工作流。
- 使用边界：接口名必须以本机输出为准，不能照抄示例；修改 netplan 前必须保留带外/管理网访问。

### S13 — Connect Multiple DGX Spark through a Switch

- URL: https://build.nvidia.com/spark/multi-sparks-through-switch
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-sparks-through-switch/README.md
- 来源等级：A
- 支持主张：四节点经支持的交换机连接、链路协商、DHCP/静态地址、SSH、NCCL 测试与回滚；用于说明两机之外的扩展路径。

### S14 — vLLM for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/vllm/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vllm/README.md
- 来源等级：A（具体框架由上游维护，但该配方是 NVIDIA 针对 Spark 发布）
- 支持主张：NGC vLLM 容器、单机 OpenAI 兼容服务、健康检查；两机使用 QSFP、Ray、NCCL 与 tensor parallel；405B 量化示例只适合实验且缺乏生产内存余量；多节点/交换机配方。
- 使用边界：容器标签与模型矩阵变化很快；文档本身要求从 NGC Catalog 选择最新兼容标签，正文不得把示例标签冒充永久最新版。

### S15 — TensorRT-LLM for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/trt-llm/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/trt-llm/README.md
- 来源等级：A
- 支持主张：NGC TensorRT-LLM 容器验证、单机 quickstart、OpenAI API、多模态及两机 OpenMPI/tensor-parallel 工作流；持久 Hugging Face 缓存、`--ipc=host` 和 ulimit 前提。

### S16 — Fine-tune with PyTorch on DGX Spark

- URL: https://build.nvidia.com/spark/pytorch-fine-tune/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/pytorch-fine-tune/README.md
- 来源等级：A
- 支持主张：PyTorch 容器、全量 SFT、LoRA、QLoRA 脚本；batch、序列长度、梯度累积/检查点、LoRA rank、输出目录等参数；两机 Docker Swarm/FSDP 示例。
- 使用边界：示例脚本是学习/验证配方，不等于任意数据、任意模型均经企业支持。

### S17 — Fine-tune with NeMo on DGX Spark

- URL: https://build.nvidia.com/spark/nemo-fine-tune/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nemo-fine-tune/README.md
- 来源等级：A
- 支持主张：NeMo AutoModel 容器、ARM64 优化 recipe、LoRA/QLoRA、检查点验证、发布到 Hugging Face；ARM64 缺包时从源码构建的故障提示。

### S18 — RAG Application in AI Workbench

- URL: https://build.nvidia.com/spark/rag-ai-workbench/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/rag-ai-workbench/README.md
- 来源等级：A
- 支持主张：在 Spark 上安装 AI Workbench、克隆可复现 RAG 项目、配置所需 API key、运行与清理；作为“托管项目环境”示例。

### S19 — Multi-modal Inference

- URL: https://build.nvidia.com/spark/multi-modal-inference
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-modal-inference/README.md
- 来源等级：A
- 支持主张：TensorRT 容器中运行 FLUX.1 与 SDXL 的图像推理、输出校验、缓存清理；作为多模态/生成视觉工作流的官方配方。

### S20 — llama.cpp on DGX Spark

- URL: https://build.nvidia.com/spark/llama-cpp/instructions
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/llama-cpp/README.md
- 来源等级：A
- 支持主张：以 `GGML_CUDA=ON`、`CMAKE_CUDA_ARCHITECTURES=121a-real` 为 GB10 编译 llama.cpp；GGUF、全 GPU offload、OpenAI 兼容服务器、健康检查、MTP 示例和清理。

### S21 — Ollama on DGX Spark

- URL: https://build.nvidia.com/spark/ollama
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/ollama/README.md
- 来源等级：A
- 支持主张：在 Spark 检查/安装 Ollama、拉取模型、通过 NVIDIA Sync 的 SSH 隧道访问 API、验证与回滚。

### S22 — Open WebUI with Ollama

- URL: https://build.nvidia.com/spark/open-webui
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/open-webui/README.md
- 来源等级：A
- 支持主张：远程 Spark 与桌面 Spark 的 Open WebUI 容器、持久卷、NVIDIA Sync 自定义应用/隧道、管理员初始化与清理。

### S23 — NIM on Spark

- URL: https://build.nvidia.com/spark/nim-llm
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nim-llm/README.md
- 来源等级：A
- 支持主张：NGC 鉴权、选择带 Spark profile 的 NIM、模型缓存、启动容器、OpenAI 风格端点验证；生产需对应 NVIDIA AI Enterprise 权利与支持生命周期。

### S24 — NCCL for Multiple Sparks

- URL: https://build.nvidia.com/spark/nccl
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nccl/README.md
- 来源等级：A
- 支持主张：两、三、四台 Spark 构建指定 NCCL 与 nccl-tests，绑定管理网和 CX-7 数据网，运行 all_gather 并诊断接口/SSH/库问题；三节点 ring 配方。

### S25 — Optimized JAX on DGX Spark

- URL: https://build.nvidia.com/spark/jax
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/jax/README.md
- 来源等级：A
- 支持主张：ARM64/GPU 前提检查、基于容器构建 JAX 环境、marimo 示例与性能验证。

### S26 — SGLang for Inference on DGX Spark

- URL: https://build.nvidia.com/spark/sglang
- 仓库固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/sglang/README.md
- 来源等级：A
- 支持主张：CUDA 13 兼容容器、服务启动、curl/Python 客户端、日志与清理；模型须按支持矩阵选配。

### S27 — NVIDIA/dgx-spark-playbooks

- URL: https://github.com/NVIDIA/dgx-spark-playbooks
- 本次审阅提交：`1fb66f059ee427c5a3678b3117ef73aab042b458`（2026-07-29，`chore: Regenerate all playbooks`）
- 来源等级：A
- 支持主张：NVIDIA 维护的 Spark 操作配方集合；涵盖框架、推理、微调、RAG、网络、可视化、机器人与代理等。
- 使用边界：仓库是持续变化的示例集合，固定提交用于可复现引用，实际部署仍应看默认分支最新修订。

### S28 — NVIDIA DGX Spark Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/index.html
- 来源等级：A
- 支持主张：ARM64、UMA、构建系统、指令集、CUDA 与优化的权威迁移索引。

### S29 — Dependencies & Tools — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/dependencies.html
- 来源等级：A
- 支持主张：Spark 支持矩阵与最低版本；截至页面标注日期 CUDA Toolkit 13.0、Container Toolkit 1.17.7、cuDNN 9.11、TensorRT 10.14.1、TensorRT-LLM 1.2、NCCL 2.28.9-1 等为支持项；cuCIM、CV-CUDA、HPC SDK、DOCA 等在该表中标为不支持。
- 使用边界：必须以访问时在线表为准；“No”不能推导为永远不可能，只表示该矩阵当前不支持。

### S30 — DGX Spark Software Stack — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/software-requirements.html
- 来源等级：A
- 支持主张：Ubuntu 24.04 基础、桌面/无头模式、驱动、Docker/容器、CUDA/NCCL/TensorRT、开发工具、数据科学栈、UEFI/固件与安全组件的整体结构。
- 使用边界：页面部分描述是发布/移植规格，具体运行版本应让位于 Release Notes。

### S31 — Setup and Build Systems — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/porting/compilation.html
- 来源等级：A
- 支持主张：本机 CMake 可自动发现预装 CUDA；DGX Spark CUDA 架构目标 `121-real`；x86_64 到 arm64 SBSA 的容器化交叉编译流程和 `file` 验证。

### S32 — Optimization for DGX Spark — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/optimization.html
- 来源等级：A
- 支持主张：先 profile 后优化、建立可复现微基准、关注混合 P/E 核调度与缓存局部性；ARMv9.2、`-march=native` 与新编译器 `-mcpu=gb10`；UMA 内存报告不能只看 `cudaMemGetInfo`。

### S33 — ARM CPU Architecture — Porting Guide

- URL: https://docs.nvidia.com/dgx/dgx-spark-porting-guide/cpu.html
- 来源等级：A
- 支持主张：从 x86_64 迁移时需处理 ARM 指令集、弱内存序及原子/并发代码问题；正确同步的程序应保持语义，依赖 x86 偶然强序的缺陷可能暴露。

### S34 — Enterprise Lifecycle Integration

- URL: https://docs.nvidia.com/dgx/dgx-spark/enterprise-fleet-lifecycle.html
- 来源等级：A
- 支持主张：资产、硬件、固件、驱动与软件 inventory；结构化 JSON；fleet 生命周期；cloud-init 初始供应；企业平台 wrapper 的责任边界。

### S35 — Custom Installation with cloud-init

- URL: https://docs.nvidia.com/dgx/dgx-spark/enterprise-custom-install.html
- 来源等级：A
- 支持主张：BaseOS/FastOS 定制、OEMDATA、USB/PXE、本地 APT 与固件镜像、隔离网供应；首次启动时介质必须持续可用且不能断电。

### S36 — PXE Boot Setup

- URL: https://docs.nvidia.com/dgx/dgx-spark/pxe.html
- 来源等级：A
- 支持主张：AArch64 PXE 启动器、TFTP/HTTP/DHCP 要件、`grubnetaa64.efi.signed`、安装器参数、Secure Boot 的处理；文档是参考而非完整企业 DHCP/TFTP 教程。

### S37 — UEFI Settings / Secure Boot

- URL: https://docs.nvidia.com/dgx/dgx-spark/uefi-settings.html
- 补充：https://docs.nvidia.com/dgx/dgx-spark-uefi/security-tab.html
- 来源等级：A
- 支持主张：Secure Boot 默认开启及其生效条件；Wi-Fi/蓝牙禁用；USB/PXE；若保留 Secure Boot，PXE bootloader 需正确注册。

### S38 — NVIDIA Nsight on DGX Spark

- URL: https://docs.nvidia.com/dgx/dgx-spark/nsight.html
- 来源等级：A
- 支持主张：Nsight Systems 做整机时间线，Nsight Compute 做 CUDA kernel 级分析；工具版本与平台支持须从对应开发者页面取得。

### S39 — Get the Right Support / Field Diagnostics

- URL: https://docs.nvidia.com/dgx/dgx-spark/support.html
- 来源等级：A
- 支持主张：硬件支持、AI Enterprise—DGX Spark 权利边界；Field Diagnostic 的 ARM64 软件包、安装、运行、Secure Boot 前提、约 30 分钟时长和日志/RMA 用途。

## 2. NVIDIA 平台与上游项目一手资料（B级）

### S40 — NVIDIA AI Workbench Overview

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/overview/introduction.html
- 来源等级：B+（NVIDIA 官方工具文档，但不是 Spark 专属支持矩阵）
- 支持主张：项目由 Git、容器与 `.project/spec.yaml` 描述；本地/远端 location；CLI `nvwb`；JupyterLab、VS Code 等应用；环境可复现与隔离模型。

### S41 — AI Workbench Project Containers

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/concepts/single-container-concept.html
- 来源等级：B+
- 支持主张：项目容器、构建上下文、运行时目录、配置更改触发重建；build context 不能任意读取整个仓库或运行时环境变量的限制。

### S42 — AI Workbench Runtime Settings

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/environment/mounts.html
- 来源等级：B+
- 支持主张：普通变量、敏感变量、host mount、volume mount；敏感值不写入项目仓库，但每个 host 必须单独配置。

### S43 — AI Workbench Security and Operations FAQ

- URL: https://docs.nvidia.com/ai-workbench/user-guide/latest/reference/security-privacy/security-ops-faq.html
- 来源等级：B+
- 支持主张：远程 location 使用 SSH；第三方凭据由系统 keyring 管理；项目 secret 值会以未加密形式存在 context 主机运行时目录；安全 SDLC 仍由用户负责。

### S44 — NVIDIA Container Toolkit Install Guide

- URL: https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html
- 来源等级：B+（NVIDIA 官方通用文档）
- 支持主张：Container Toolkit 与 Docker/Containerd 配置；用于非出厂镜像或修复场景。
- 使用边界：DGX Spark 正常出厂系统已预装，不应无故按通用指南重装。

### S45 — CUDA Compatibility

- URL: https://docs.nvidia.com/deploy/cuda-compatibility/
- 来源等级：B+
- 支持主张：驱动与 CUDA runtime/toolkit 的兼容模型；容器仍依赖主机内核驱动，不能用容器“带一个任意新驱动”。

### S46 — vLLM Documentation: Distributed Serving

- URL: https://docs.vllm.ai/en/stable/serving/parallelism_scaling/
- 来源等级：B（上游官方）
- 支持主张：tensor parallel、pipeline parallel、多节点 Ray/Multiprocessing 的通用机制；用于解释 NVIDIA Spark playbook 背后的原理。

### S47 — TensorRT-LLM Documentation

- URL: https://nvidia.github.io/TensorRT-LLM/
- 来源等级：B+（NVIDIA 开源项目官方文档）
- 支持主张：模型定义、量化、build/runtime、LLM API、并行与服务架构；具体 Spark 可用性仍以 S15/S29 为准。

### S48 — PyTorch Distributed / FSDP

- URL: https://docs.pytorch.org/docs/stable/distributed.html
- 补充：https://docs.pytorch.org/docs/stable/fsdp.html
- 来源等级：B（PyTorch 上游官方）
- 支持主张：process group、rank/world size、collective 与 FSDP 分片的通用语义；用于解释两机训练，不替代 Spark 配方。

### S49 — Hugging Face Hub Download Guide

- URL: https://huggingface.co/docs/huggingface_hub/guides/download
- 补充：https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables
- 来源等级：B（上游官方）
- 支持主张：`hf download`、cache、token 环境变量和离线行为；用于模型缓存与迁移策略。

### S50 — llama.cpp

- URL: https://github.com/ggml-org/llama.cpp
- 来源等级：B（上游官方仓库）
- 支持主张：GGUF、CUDA backend、`llama-server` 与 OpenAI 兼容接口的上游实现；Spark 特有编译参数以 S20 为准。

### S51 — Ollama Linux Documentation

- URL: https://docs.ollama.com/linux
- 补充：https://docs.ollama.com/api
- 来源等级：B（上游官方）
- 支持主张：Linux 服务、模型管理和 HTTP API；Spark GPU 路径以 S21/S22 为准。

### S52 — Jupyter Server Security

- URL: https://jupyter-server.readthedocs.io/en/latest/operators/security.html
- 来源等级：B（上游官方）
- 支持主张：token/password、TLS、反向代理与不应裸露公网的安全原则。

### S53 — Docker Post-installation Steps for Linux

- URL: https://docs.docker.com/engine/install/linux-postinstall/
- 来源等级：B（Docker 官方）
- 支持主张：`docker` group 具有 root 等价权限风险；rootless 模式及 daemon 启动的通用说明。

### S54 — restic Documentation

- URL: https://restic.readthedocs.io/en/stable/
- 来源等级：B（项目官方）
- 支持主张：加密、去重、快照、检查、恢复的通用备份工具用法。
- 使用边界：NVIDIA 未把 restic 列为 DGX Spark 内置/支持组件，正文将其标为“社区可行的参考实现”。

### S55 — Ubuntu Server OpenSSH

- URL: https://documentation.ubuntu.com/server/how-to/security/openssh-server/
- 来源等级：B（Ubuntu 官方）
- 支持主张：SSH key、配置片段、服务验证与安全运维的一般方法。

### S56 — Ubuntu Security Updates

- URL: https://documentation.ubuntu.com/server/how-to/software/automatic-updates/
- 来源等级：B（Ubuntu 官方）
- 支持主张：unattended upgrades 的一般机制。
- 使用边界：Spark 系统/固件升级仍应优先使用 DGX Dashboard；不能用 Ubuntu 通用建议覆盖 NVIDIA 的整栈验证流程。

### S57 — NVIDIA NGC Catalog

- URL: https://catalog.ngc.nvidia.com/
- 来源等级：B+（NVIDIA 官方动态目录）
- 支持主张：容器 tag、架构、模型/NIM profile、软件版本的部署时核对入口。

### S58 — NVIDIA NIM for LLMs Support Matrix

- URL: https://docs.nvidia.com/nim/large-language-models/latest/support-matrix.html
- 来源等级：B+
- 支持主张：模型、精度、GPU/平台 profile 与容器支持矩阵；不是所有 NIM 都适用于 Spark。

### S59 — NVIDIA Product Security

- URL: https://www.nvidia.com/en-us/security/
- 来源等级：B+
- 支持主张：NVIDIA PSIRT 安全公告与漏洞响应入口；资产所有者应订阅并把适用性核对纳入补丁流程。

## 3. 推导、建议与验证状态（D级）

### S60 — 本章运维设计与命令护栏

- URL：本地文档 `research/software.md`
- 来源等级：D（基于 S01–S59 的原创综合、风险推导和操作模板）
- 支持主张：目录布局、备份分层、准入检查、容量预算、服务暴露、安全基线、故障树、变更记录、验收清单。
- 使用边界：不是 NVIDIA 产品承诺；凡标记“建议”“社区可行”“实验性”的步骤均需在非生产环境、目标型号、目标 DGX OS 版本上验证。

## 4. 证据使用规则

1. “官方支持”必须同时满足：NVIDIA Spark 用户指南、Spark porting support matrix、Spark playbook 或 NGC/NIM 对应 profile 至少一个明确肯定，且不存在更新版本的反向声明。
2. “官方配方”表示 NVIDIA 发布了操作示例，不自动等于 7×24 企业 SLA。企业支持还取决于 NVIDIA AI Enterprise—DGX Spark entitlement、模型许可、容器 tag 和生命周期。
3. “社区可行”表示上游项目支持 Linux/ARM64/CUDA 或有公开实现，但 NVIDIA Spark 支持矩阵未作产品承诺。应保留构建日志、固定提交和回滚方式。
4. “实验性”用于极限模型、非标准集群编排、未列入支持矩阵的库、源码补丁、低内存余量或通过 swap 勉强运行的工作负载。成功启动不等于稳定、正确或有吞吐价值。
5. 命令中的 `<...>`、`${...}`、接口名、容器 tag、模型 handle 和 IP 都是必须替换/核验的参数。任何删除、恢复、重分区、清缓存或改网络命令，执行前必须先确认目标和回滚路径。
