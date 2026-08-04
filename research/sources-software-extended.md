# DGX Spark 参考工作流与工程实现深潜：扩展来源台账

> 访问日期：2026-08-04（Asia/Shanghai）。本分册复用 `research/sources-software.md` 的 `[S01]`–`[S60]`，新增证据使用 `[SXxx]`。A级为 NVIDIA 官方 DGX Spark 文档/开发门户/官方仓库；B级为相关项目的一手资料；D级为基于一手证据形成、需要目标设备验证的工程设计。固定仓库链接统一指向本次审阅的 NVIDIA 官方 playbooks 提交 `1fb66f059ee427c5a3678b3117ef73aab042b458`（2026-07-29）。

## NVIDIA DGX Spark 官方工作流（A级）

### SX01 — Unsloth on DGX Spark

- URL：https://build.nvidia.com/spark/unsloth
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/unsloth/README.md
- 来源等级：A
- 支持主张：使用 NVIDIA PyTorch 容器、安装 Unsloth 依赖、运行小型训练验证，并替换模型、数据与训练参数；用于低门槛参数高效微调参考。

### SX02 — LLaMA Factory on DGX Spark

- URL：https://build.nvidia.com/spark/llama-factory
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/llama-factory/README.md
- 来源等级：A
- 支持主张：ARM64 虚拟环境、CUDA 13 PyTorch、源码仓库、训练配置、微调、推理与模型导出的完整配方。

### SX03 — NVFP4 Quantization

- URL：https://build.nvidia.com/spark/nvfp4-quantization
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nvfp4-quantization/README.md
- 来源等级：A
- 支持主张：以 TensorRT Model Optimizer recipe 将支持模型量化为 NVFP4、验证文件并由 vLLM 服务；容器版本、磁盘、模型许可和回滚要求。

### SX04 — Speculative Decoding

- URL：https://build.nvidia.com/spark/speculative-decoding
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/speculative-decoding/README.md
- 来源等级：A
- 支持主张：TensorRT-LLM 的 EAGLE-3 与 draft-target；单机和双机、OpenMPI、API 验证；大型模型为何需要两台 Spark。

### SX05 — ComfyUI on DGX Spark

- URL：https://build.nvidia.com/spark/comfy-ui
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/comfy-ui/README.md
- 来源等级：A
- 支持主张：ARM64 Python 环境、CUDA PyTorch、ComfyUI 源码、模型下载、Web 服务、模板 workflow 与清理。

### SX06 — FLUX.1 DreamBooth LoRA Fine-tuning

- URL：https://build.nvidia.com/spark/flux-finetuning
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/flux-finetuning/README.md
- 来源等级：A
- 支持主张：FLUX.1-dev 多概念 DreamBooth LoRA、数据准备、训练、基础/微调后 ComfyUI 推理对照。

### SX07 — Video Search and Summarization Agent

- URL：https://build.nvidia.com/spark/vss
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vss/README.md
- 来源等级：A
- 支持主张：VSS AI Blueprint、NGC 鉴权、标准/告警/实时场景、视频处理与 UI 验证；页面含激进 cache cleaner，分册据此强调隔离验证和风险门。

### SX08 — Live VLM WebUI

- URL：https://build.nvidia.com/spark/live-vlm-webui
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/live-vlm-webui/README.md
- 来源等级：A
- 支持主张：Ollama VLM 后端、Live VLM WebUI、HTTPS、摄像头权限、实时模型切换与性能观测。

### SX09 — Single-cell RNA Sequencing

- URL：https://build.nvidia.com/spark/single-cell
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/single-cell/README.md
- 来源等级：A
- 支持主张：单细胞 RNA 测序 notebook 的环境验证、安装、运行、结果导出和清理；作为科学计算/生物信息项目模板。

### SX10 — CUDA-X Data Science

- URL：https://build.nvidia.com/spark/cuda-x-data-science
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cuda-x-data-science/README.md
- 来源等级：A
- 支持主张：数据科学库环境、conda、官方 notebook；用于 cuDF/cuML 类数据项目参考。

### SX11 — cuTile Kernels

- URL：https://build.nvidia.com/spark/cutile-kernels
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cutile-kernels/README.md
- 来源等级：A
- 支持主张：CUDA 13 容器、TileGym、FMHA/GEMM/RMSNorm/RoPE/SwiGLU 基准、端到端推理、monkey patch、目标平台参数与正确性/性能对比。

### SX12 — Isaac Sim and Isaac Lab on DGX Spark

- URL：https://build.nvidia.com/spark/isaac
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/isaac/README.md
- 来源等级：A
- 支持主张：源码构建 Isaac Sim、安装 Isaac Lab、符号链接与 humanoid 强化学习验证；用于仿真/机器人项目。

### SX13 — Spark & Reachy Photo Booth

- URL：https://build.nvidia.com/spark/reachy-photo-booth
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/reachy-photo-booth/README.md
- 来源等级：A
- 支持主张：Reachy 硬件与 Spark 应用栈、UI、MinIO/二维码分享、服务配置、扩展和清理；涉及第三方条款与局域网暴露。

### SX14 — Multi-Agent Chatbot

- URL：https://build.nvidia.com/spark/multi-agent-chatbot
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/multi-agent-chatbot/README.md
- 来源等级：A
- 支持主张：模型下载、Docker 多服务栈、前端、多代理示例提示、清理与故障排查。

### SX15 — Nemotron Model Family on DGX Spark

- URL：https://build.nvidia.com/spark/nemotron
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/nemotron/README.md
- 来源等级：A
- 支持主张：Nemotron Nano/Super、vLLM 与 TensorRT-LLM、NVFP4、reasoning parser、内存调节和 API 验证。

### SX16 — LM Studio on DGX Spark

- URL：https://build.nvidia.com/spark/lm-studio
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/lm-studio/README.md
- 来源等级：A
- 支持主张：Spark 上 llmster/API server、可选 LM Link、模型下载/加载，以及笔记本端 JavaScript/Python/Bash 客户端。

### SX17 — Tailscale on DGX Spark

- URL：https://build.nvidia.com/spark/tailscale
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/tailscale/README.md
- 来源等级：A
- 支持主张：安装 Tailscale、设备认证、tailnet、SSH key、连通验证与卸载；属于第三方网络叠加方案。

### SX18 — VS Code on DGX Spark

- URL：https://build.nvidia.com/spark/vscode
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/vscode/README.md
- 来源等级：A
- 支持主张：ARM64 VS Code 本地安装、NVIDIA Sync 远程模式、项目验证和卸载。

### SX19 — CLI Coding Agent

- URL：https://build.nvidia.com/spark/cli-coding-agent
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/cli-coding-agent/README.md
- 来源等级：A
- 支持主张：Ollama/Qwen 本地模型与 Claude Code、OpenCode、Codex CLI 的连接、验证和回滚；证明官方提供本地代码代理配方，不代表第三方代理获得 NVIDIA 支持。

### SX20 — Text to Knowledge Graph

- URL：https://build.nvidia.com/spark/txt2kg
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/txt2kg/README.md
- 来源等级：A
- 支持主张：多服务启动、可选 Ollama、文档上传、知识图谱生成/可视化/查询与 volume 清理。

### SX21 — Portfolio Optimization

- URL：https://build.nvidia.com/spark/portfolio-optimization
- 固定版本：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/portfolio-optimization/README.md
- 来源等级：A
- 支持主张：CUDA-X 数据科学环境中的投资组合优化 notebook、结果导出和清理；只证明技术示例，不构成金融建议。

### SX22 — Fine-tune with PyTorch Assets

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/tree/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/pytorch-fine-tune/assets
- 来源等级：A
- 支持主张：具体的 3B 全量、8B/70B LoRA、70B QLoRA 脚本，多机 entrypoint 与 compose；用于对命令参数和检查点行为进行实现级核对。

### SX23 — Connect Two Sparks Performance Benchmarking Guide

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/blob/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/connect-two-sparks/assets/performance_benchmarking_guide.md
- 来源等级：A
- 支持主张：双 Spark 性能基准与网络/工作负载验证的补充材料。

### SX24 — JAX Assets / ARM64 Container Build

- URL：https://github.com/NVIDIA/dgx-spark-playbooks/tree/1fb66f059ee427c5a3678b3117ef73aab042b458/nvidia/jax/assets
- 来源等级：A
- 支持主张：JAX Dockerfile、NumPy/JAX 自组织映射示例与 marimo 应用；用于容器构建和基准实现核对。

## 上游一手资料与工程规范（B级）

### SX25 — Python Packaging Platform Compatibility Tags

- URL：https://packaging.python.org/en/latest/specifications/platform-compatibility-tags/
- 来源等级：B
- 支持主张：wheel 的 Python、ABI、platform tag 语义；用于解释 `manylinux_*_aarch64` 与不兼容 wheel。

### SX26 — CMake CUDA Architectures

- URL：https://cmake.org/cmake/help/latest/prop_tgt/CUDA_ARCHITECTURES.html
- 来源等级：B
- 支持主张：`CUDA_ARCHITECTURES` target property 与 real/virtual code 生成；Spark 的具体 121/121a 数值仍以 NVIDIA S20/S31/SX11 为准。

### SX27 — PyPA Auditwheel

- URL：https://github.com/pypa/auditwheel
- 来源等级：B
- 支持主张：Linux wheel 外部共享库检查和 manylinux 修复工具；不能把 CUDA/驱动库盲目打入 wheel。

### SX28 — NVIDIA Nsight Systems User Guide

- URL：https://docs.nvidia.com/nsight-systems/UserGuide/index.html
- 来源等级：B+
- 支持主张：系统时间线采集、CUDA/NVTX/OS runtime 分析与报告；用于 profile 工作流。

### SX29 — NVIDIA Nsight Compute Documentation

- URL：https://docs.nvidia.com/nsight-compute/
- 来源等级：B+
- 支持主张：CUDA kernel 指标、规则、CLI/GUI 与报告；用于 kernel 级诊断。

### SX30 — GitHub Actions Self-hosted Runner Security

- URL：https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/about-self-hosted-runners
- 来源等级：B
- 支持主张：自托管 runner 不具备 GitHub 托管 runner 的每作业干净隔离，需要用户自行维护、清理与安全控制。

### SX31 — pytest Documentation

- URL：https://docs.pytest.org/en/stable/
- 来源等级：B
- 支持主张：测试标记、参数化、fixture 与失败报告；用于 ARM64/GPU 分层测试设计。

### SX32 — OpenTelemetry Documentation

- URL：https://opentelemetry.io/docs/
- 来源等级：B
- 支持主张：trace、metric、log 的通用可观测标准；具体 Python/C++ SDK 版本需按项目固定。

### SX33 — Prometheus Instrumentation Practices

- URL：https://prometheus.io/docs/practices/instrumentation/
- 来源等级：B
- 支持主张：在线服务、离线作业、batch、失败计数和指标命名的一般实践。

### SX34 — CycloneDX SBOM Specification

- URL：https://cyclonedx.org/specification/overview/
- 来源等级：B
- 支持主张：软件物料清单结构；用于容器、Python、模型转换工具的供应链记录。

## 本分册原创工程框架（D级）

### SX35 — 二十类项目的九维验收模板

- URL：本地文件 `research/software-reference-workflows.md`
- 来源等级：D
- 支持主张：统一以“前提、架构、容量、版本、命令原理、验证、性能、故障/安全、迁移/退出”审查项目；风险门、退出条件和交付物是基于 A/B 级来源的原创综合。
- 使用边界：参数阈值和容量预算需在目标设备、目标 DGX OS、目标模型/数据上实测；不替代 NVIDIA 支持承诺。

## 引用与支持规则

1. `[SXxx]` 证明该具体工作流或工程方法的一手依据；它不改变 `[S01]`–`[S60]` 中定义的支持层级。
2. NVIDIA 官方 playbook 是指定版本的官方参考实现；若依赖第三方模型、UI、网络或代理，第三方本身不自动获得 NVIDIA 产品支持。
3. “命令骨架”只包含官方文档明确出现或 POSIX/Linux/Docker 的标准检查动作；模型 tag、接口、IP、token、路径均要求部署者核对。
4. Station 专属 playbook 不用作 Spark 可执行证据；涉及更大设备的迁移只描述退出条件，不把 Station 命令移植到 Spark。
5. 动态容器、模型、支持矩阵和外部软件必须在部署日再次核对；固定提交用于审计，不表示应永远运行旧版本。
