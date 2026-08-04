# NVIDIA DGX Spark 软件栈、开发运维与工作流深度指南

> 文档状态：完整交付版，基于 2026-08-04 可访问资料；动态版本在部署当日复核。<br>
> 适用对象：DGX Spark Founders Edition 使用者、GB10 合作伙伴设备使用者、AI 开发者、平台工程师与企业 IT。<br>
> 证据索引：文中的 `[Sxx]` 对应 `sources-software.md`。<br>
> 重要边界：Founders Edition 与 OEM/合作伙伴 GB10 系统的固件、恢复镜像和 OTA 节奏可能不同；执行任何系统级命令前，必须以设备厂商、在线 Release Notes 与 NGC Catalog 当天信息为准。[S02][S08][S09]

## 0. 阅读方法：先识别“支持层级”，再复制命令

DGX Spark 最容易产生的误解，是把“能在 Ubuntu 上跑”“项目上游支持 ARM64”“NVIDIA 发布过示例”和“在当前 Spark 软件版本上获得企业支持”混为一谈。本章使用四级标签，后续每个工作流都按这个边界判断：

- **官方产品支持**：DGX Spark 用户指南、porting support matrix、当前 NGC/NIM support matrix 或 NVIDIA AI Enterprise—DGX Spark 明确列出。它仍然受型号、版本、容器标签、模型许可与支持权利限制。
- **NVIDIA 官方配方**：`build.nvidia.com/spark` 或 `NVIDIA/dgx-spark-playbooks` 提供了可复现教程。这说明 NVIDIA 在指定上下文中做过针对性适配，但不自动承诺任意模型、任意参数和 7×24 服务等级。[S27]
- **社区可行**：上游项目提供 Linux ARM64/aarch64 包、源码构建或 CUDA backend，技术上可部署；如果 Spark support matrix 没有列出，就不能对外说成 NVIDIA 支持。
- **实验性**：需要源码补丁、未固定依赖、极低内存余量、swap 才能启动、跨节点组件临时拼接，或使用 support matrix 明确标为 No 的库。实验成功只证明某次组合能运行，不证明结果正确、性能可接受或升级后仍能运行。

所有命令都带有适用前提。尖括号 `<MODEL>`、`<IP>`、`<TAG>` 是占位符，必须替换；`$VARIABLE` 是当前 shell 变量，运行前用 `printf '%s\n' "$VARIABLE"` 检查。涉及网络、系统更新、恢复、删除缓存和 Docker 权限的命令不是“无脑复制区”。如果你只想快速开始，可依次阅读第 3、4、6、10、15 和 22 节；如果你负责生产化，必须把第 17–24 节纳入设计。

## 1. 先建立正确的软件心智模型

### 1.1 它不是“迷你 x86 工作站加一张独显”

DGX Spark 的主机是 ARM64，CPU 与集成 Blackwell GPU 共享 128 GB LPDDR5x 统一内存。它没有传统意义上彼此隔离的“系统 RAM”和“显卡 VRAM”。同一池内存同时容纳操作系统、桌面、页缓存、Python 进程、模型权重、激活、KV cache、CUDA 上下文、通信 buffer 与可能的 swap 回迁页面。[S28][S30][S32]

这个结构带来两种相反效果：

1. CPU 与 GPU 交换大对象时，不再必然经历离散 GPU 常见的 PCIe 主机—显存完整拷贝；大型权重可在统一地址/物理内存体系下使用。
2. 容量规划更复杂。模型“权重大小小于 128 GB”远远不是可运行条件。运行时还需要 KV cache、临时工作区、通信 buffer、tokenizer/数据集、内核页缓存和系统余量。显示器保留内存、后台浏览器或另一个容器都可能成为最后一根稻草。

因此，下面三种说法都不严谨：

- “`nvidia-smi` 说显存 N/A，所以 GPU 没工作。”Spark 是 iGPU，官方已把 `Memory-Usage: Not Supported` 列为预期现象。[S10]
- “`cudaMemGetInfo` 只剩 20 GB，所以绝对不能再分配。”它不计入可由操作系统从页缓存或 swap 回收的潜在容量；这是估算下界的一部分，不是完整容量模型。[S10][S32]
- “模型文件 90 GB，128 GB 机器一定能服务。”文件格式可能是压缩/量化后的权重，加载后还会产生 scale、workspace、图捕获、KV cache 和并发批处理开销。

容量预算应写成：

```text
可用统一内存
  = 物理内存
  - OS/桌面/守护进程常驻
  - 页缓存与文件映射的不可立即回收部分
  - 其他容器与开发工具
  - 模型加载后权重
  - KV cache（上下文长度 × 并发 × 层/头/精度相关）
  - 引擎 workspace / CUDA graph / 通信 buffer
  - 事故余量
```

实际准入不能靠公式一次判定，而要做低并发冷启动、代表性上下文、逐级加压和 OOM 恢复测试。对于长期服务，建议至少保留一段明确的系统余量，不把 `--gpu-memory-utilization` 推到 1.0。多少余量合适取决于引擎、模型和桌面/无头模式，不能给出一个对所有场景都正确的百分比。

### 1.2 软件分为六层，故障也要按层定位

从下往上，Spark 软件可以看成六层：

| 层 | 典型组件 | 主要职责 | 常见故障 |
|---|---|---|---|
| 固件与启动 | UEFI、EC、SoC firmware、TPM、Secure Boot | 上电、设备枚举、可信启动、固件生命周期 | 外设/显示异常、PXE/USB 无法启动、固件更新中断 |
| 主机系统 | DGX OS、Ubuntu 24.04、kernel、systemd、网络、NVMe | 进程、文件、网络、账户、包管理 | apt 冲突、磁盘满、SSH 失败、kernel/driver 不匹配 |
| GPU 基础 | NVIDIA driver、CUDA、cuDNN、NCCL、TensorRT、Nsight | 计算、通信、内核库、分析 | GPU 不可见、CUDA 错误、collective hang、性能回退 |
| 容器供应 | Docker、NVIDIA Container Toolkit、NGC | 隔离用户态依赖并暴露 GPU | 架构不匹配、runtime 配置、权限、镜像/tag 漂移 |
| 框架与引擎 | PyTorch、NeMo、vLLM、TensorRT-LLM、llama.cpp、Ollama | 训练、微调、推理与服务 | 缺 ARM64 wheel、模型不支持、OOM、算子 fallback |
| 应用与数据 | JupyterLab、AI Workbench、RAG、Open WebUI、API、数据集 | 人机交互、业务逻辑、检索、评测 | 密钥泄露、端口暴露、索引/模型版本不一致、数据丢失 |

排障原则是先证明下层正常，再归因上层。例如一个 vLLM 服务起不来，依次确认主机启动、磁盘与网络、`nvidia-smi`、最小 CUDA 容器、目标镜像架构、模型下载完整、引擎日志与参数。直接“重装 CUDA”通常会破坏原本经 DGX OS 验证的组合，也抹掉有价值的证据。[S06][S10]

### 1.3 主机与容器的责任边界

容器可以携带 PyTorch、CUDA 用户态库、Python 包和模型引擎，但不能替换正在运行的主机内核驱动。`--gpus all` 通过 NVIDIA Container Toolkit/OCI hook 把设备和必要驱动接口暴露给容器；容器的 CUDA 用户态必须与主机驱动满足兼容规则。[S06][S44][S45]

这带来一个稳妥策略：

- 主机保持接近 NVIDIA 支持的 DGX OS 基线，系统/固件优先通过 Dashboard 更新。
- 快速变化的框架放在 NGC 或经过验证的 ARM64 容器中，固定镜像 tag，最好同时记录 digest。
- 项目代码、数据、模型缓存、检查点和日志通过明确的 volume/host mount 持久化，不依赖容器 writable layer。
- 不在主机全局 Python 里交叉升级 torch、CUDA、cuDNN 与推理引擎来“试到能跑”。

这不是说裸机 Python 永远不允许，而是容器更适合需要同时维护多套 CUDA/框架依赖的设备。一个稳定的 Spark 主机可以同时承载固定版本的训练容器、推理容器和开发容器，而不要求它们共享同一套 Python site-packages。

## 2. 当前官方软件基线与版本解释

### 2.1 截至 2026-08-04 的 Founders Edition 基线

官方 Release Notes 当前列出：DGX OS 7.5.0、GPU Driver 580.159.03、CUDA Toolkit 13.0.2、Canonical Kernel 6.17、UEFI 1.110.13、EC 3.5.8、USB PD 0.5.22、TPM 7.516.1、SoC 2.155.11。[S02]

这些数字有三个使用规则：

1. 它们是“文档访问时的 Founders Edition 当前值”，不是本章硬编码的最低要求。
2. 合作伙伴 GB10 设备不一定同步取得相同 OTA；OEM 固件、恢复镜像和支持渠道要看 OEM。
3. NGC 容器版本不是主机版本。一个 26.05 的 vLLM 容器标签、1.3.0rc 的 TensorRT-LLM 示例和 DGX OS 7.5.0 可以同时出现，它们各自属于不同发布流。

建议把每次实验的基线写进运行记录：

```bash
# 适用前提：只读采集；在 DGX Spark 主机 shell 执行。
date --iso-8601=seconds
uname -a
cat /etc/os-release
uname -m
nvidia-smi
nvcc --version
docker version
nvidia-ctk --version
fwupdmgr get-devices
```

`uname -m` 应体现 aarch64/ARM64。不要因为 `nvidia-smi` 的显存字段 N/A 就判定失败；要看设备、驱动、CUDA 版本、进程和错误信息的整体输出。[S10]

为了可追溯，还应记录容器不可变标识：

```bash
# 适用前提：目标镜像已经 pull；不会修改镜像。
docker image inspect <IMAGE:TAG> \
  --format 'id={{.Id}} digests={{json .RepoDigests}} arch={{.Architecture}} os={{.Os}}'
```

如果 `arch` 不是 `arm64`，要停下来。QEMU 模拟一个 amd64 用户态容器或许能执行部分 CPU 工具，但不等于能正确、高效地接入 GB10 CUDA。对于 GPU 工作负载，应选明确的 ARM64/multi-arch 镜像或按官方配方源码构建。

### 2.2 “预装 CUDA”不等于“永远直接 pip install 最新框架”

DGX OS 提供经过整机验证的驱动、CUDA 工具链和系统设置。官方已明确，最新 PyTorch、vLLM、TensorRT-LLM 特性和性能通常通过 NGC 容器交付。[S06][S10] 这是为何本章把“主机稳定、容器滚动”作为默认模型。

`pip install torch` 是否成功取决于 PyPI 当时是否有目标 Python 版本、aarch64、目标 CUDA ABI 对应 wheel。即使安装成功，也可能不是 NVIDIA 针对 GB10 优化或验证的构建。判断顺序应是：

1. Spark 官方 playbook 是否给出 NGC 容器；
2. NGC Catalog 该 tag 是否包含 arm64，以及 release notes 是否提到目标 GPU/框架；
3. porting support matrix 是否把库列为 Yes；
4. 上游是否有 aarch64 wheel/容器；
5. 最后才考虑从源码构建，并把它标成社区可行或实验性。

### 2.3 支持矩阵比“安装成功”更重要

Porting Guide 的依赖表是很有用的反例清单。访问时它把 CUDA Toolkit、Container Toolkit、cuDNN、NCCL、TensorRT、TensorRT-LLM、RAPIDS、DeepStream 等列为支持，同时把 cuCIM、CV-CUDA、HPC SDK、DOCA 等列为 No。[S29] 这并不意味着 No 项从技术上绝无可能构建，而是你不能把偶然构建成功包装成官方能力，也不应把它作为无条件生产依赖。

对于一个新的库，建议建立以下准入记录：

```text
项目：
用途：
Spark 官方支持矩阵：Yes / No / 未列出（附访问日期）
官方 Spark playbook：有 / 无（提交 SHA）
上游 ARM64 支持：wheel / multi-arch image / source only
CUDA 架构：是否包含 sm_121 / 121a 目标
最小验证：import、单元测试、数值正确性、压力、重启恢复
回滚：镜像 tag/digest、旧服务定义、数据兼容性
责任人：
```

## 3. 从开箱到可开发：一条低风险基线路径

### 3.1 首次启动前

官方要求先连接需要的显示器、键盘、鼠标和网络，再接电；设备接电即启动。首次配置可以走本地显示器，也可以在同网段另一台电脑通过浏览器完成。网络应稳定，不建议 captive portal 或易断线热点。安装会下载完整软件映像、可能多次重启，界面显示重启后仍可能继续处理约数分钟；下载开始后不得主动断电或重启。[S03]

建议在开箱前准备：

- 一条可靠的有线管理网络；Wi-Fi 可用，但大量镜像/模型下载更适合有线。
- 设备序列、采购主体、OEM 型号和支持权利记录。
- 至少一只专用于恢复的 16GB 以上 U 盘；恢复镜像可在健康时提前下载并校验。
- 主机名、管理员账号、时区、NTP、SSH key 与数据目录规划。
- 对企业环境，提前决定是否加入目录服务、代理、证书、日志平台和本地软件镜像；多机时不要等每台手工配置后再补自动化。

### 3.2 初次登录后的只读验收

先采集，不急着升级或安装：

```bash
# 适用前提：首次设置已正常完成；以下均为只读。
hostnamectl
timedatectl status
ip -brief address
ip route
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS,MODEL
df -hT
free -h
swapon --show
systemctl --failed
journalctl -p err..alert -b --no-pager
nvidia-smi
docker info
```

验收要回答：时钟是否同步、主机名是否唯一、管理网是否稳定、默认路由和 DNS 是否正确、NVMe 容量与挂载是否符合订单、是否有 failed unit、当前启动是否出现硬件/驱动错误、Docker 与 GPU runtime 是否就绪。`journalctl` 里单条历史错误不等于故障，要结合时间、重复性和实际症状判断。

### 3.3 验证最小 GPU 容器

Container Toolkit 正常出厂已预装和配置。官方示例使用 CUDA 13.0.1 Ubuntu 24.04 开发镜像验证：[S06]

```bash
# 适用前提：网络可访问 nvcr.io；主机驱动正常；镜像标签部署当天仍存在。
docker run --rm --gpus all \
  nvcr.io/nvidia/cuda:13.0.1-devel-ubuntu24.04 \
  nvidia-smi
```

这条命令证明“Docker 能拉镜像、OCI hook 能暴露 GPU、容器用户态能与驱动握手”，但不证明 PyTorch、模型权重或网络服务正常。把它作为底层 smoke test，而不是最终验收。

如果权限被拒绝，可先用 `sudo docker ...` 验证。官方文档允许把用户加入 `docker` group：

```bash
# 适用前提：设备为个人/受信开发环境；你理解 docker group 近似 root 权限。
sudo usermod -aG docker "$USER"
newgrp docker
docker ps
```

Docker 官方明确提醒 docker group 赋予 root 级权限。[S53] 在共享实验室或企业环境，更稳妥的是保留 sudo、评估 rootless、把容器操作交给受控服务账号，不能为了少打六个字符就扩大权限边界。

### 3.4 配置远程访问

NVIDIA Sync 是官方推荐的易用路径，可发现 Spark、配置 SSH、打开 terminal、Dashboard/Jupyter 或自定义应用隧道。纯命令行用户可以手工 SSH；mDNS 被企业网络过滤时，用 DHCP reservation 或资产系统记录的 IP，而不是依赖 `<hostname>.local`。[S03][S12]

手工 SSH 基线：

```bash
# 适用前提：在客户端执行，Spark SSH 服务可达；替换主机名。
ssh-keygen -t ed25519 -a 64 -f ~/.ssh/dgx_spark_ed25519
ssh-copy-id -i ~/.ssh/dgx_spark_ed25519.pub <user>@<spark-ip>
ssh -i ~/.ssh/dgx_spark_ed25519 <user>@<spark-ip>
```

生产环境不要在未验证新会话可登录前关闭密码认证，也不要直接修改 `/etc/ssh/sshd_config` 后重启。Ubuntu 推荐使用配置片段并先做语法检查：[S55]

```bash
# 适用前提：已有一个保持连接的管理会话和可用公钥；配置内容由组织安全基线决定。
sudo sshd -t
sudo systemctl reload ssh
```

### 3.5 Dashboard 与 JupyterLab

Dashboard 可看系统指标、安装更新、改部分设置并启动集成 JupyterLab。本地可从 Ubuntu 应用入口打开；远程经 NVIDIA Sync，或在客户端建立 SSH 隧道：[S04]

```bash
# 适用前提：在客户端执行；Spark 上 Dashboard 已运行；不要把 11000 裸露到公网。
ssh -L 11000:localhost:11000 <user>@<spark-ip>
# 然后在客户端浏览器打开 http://localhost:11000
```

集成 JupyterLab 会按指定工作目录创建虚拟环境；换工作目录可能得到一套新环境。各用户端口由 `/opt/nvidia/dgx-dashboard-service/jupyterlab_ports.yaml` 记录。远程时也需要隧道。不要假设所有用户共享同一 Python 环境，更不要在 notebook 中把密钥写进可提交的 cell 输出。

Jupyter 服务若自行部署，应默认仅绑定 localhost，通过 SSH/VPN/受控反向代理访问；设置 token/password、TLS 与访问控制。把 `--ip=0.0.0.0 --ServerApp.token=''` 之类组合直接放到办公网或公网，等价于把可执行 shell 暴露出去。[S52]

## 4. NGC、容器和可复现环境

### 4.1 NGC 鉴权不是设备序列号解锁

DGX Spark 与 GB10 OEM 设备拉取 NIM，不依赖序列号注册解锁。研究/开发可加入 NVIDIA Developer Program，生成至少包含 NGC Catalog 服务的 Personal API Key；Docker 登录用户名是字面量 `$oauthtoken`。生产、企业支持和支持生命周期要取得 NVIDIA AI Enterprise—DGX Spark 对应 entitlement。并非每个 NIM 都有 Spark 兼容 profile，拉取前必须看 DGX Spark Collection/NIM support matrix。[S07][S23][S58]

安全登录方式：

```bash
# 适用前提：已生成 Personal API Key；交互输入，避免把 token 写进 shell history。
docker login nvcr.io
# Username: $oauthtoken
# Password: 在提示中粘贴 Personal API Key
```

不建议 `docker login -p <KEY>`，因为命令可能进入 history 或进程列表。CI 中应使用 secret store，经 stdin 注入，并限制 secret 的服务范围和有效期。`~/.docker/config.json` 的凭据保存方式也要纳入主机备份/权限审计，但绝不能把它提交 Git。

### 4.2 镜像选择四步法

选择一个框架镜像时依次检查：

1. **架构**：manifest 是否含 `linux/arm64`；运行后 `uname -m` 是否为 aarch64。
2. **平台**：release notes/模型卡是否明确 GB10/Blackwell/Spark；不能只看到“CUDA 13”就默认兼容。
3. **主机驱动**：容器用户态 CUDA 与主机 driver 是否满足兼容规则。[S45]
4. **可复现性**：固定 tag，保存 digest、拉取时间、来源和 license；对关键服务不要长期使用 `latest`。

只读检查 manifest：

```bash
# 适用前提：Docker CLI 支持 buildx imagetools；不拉取镜像层。
docker buildx imagetools inspect <IMAGE:TAG>
```

拉取后验证：

```bash
# 适用前提：镜像有 shell；入口点允许覆盖。
docker run --rm --entrypoint /bin/sh <IMAGE:TAG> -c 'uname -m; cat /etc/os-release'
```

### 4.3 推荐的目录与挂载边界

个人机器也应把“代码、数据、缓存、产物、密钥”分开：

```text
/srv/dgx/
├── projects/       # Git 工作树，体积小、可审计
├── datasets/       # 原始/清洗数据，只读挂载优先
├── models/         # 已批准模型与转换产物
├── hf-cache/       # Hugging Face 可再下载缓存
├── ngc-cache/      # NIM/引擎缓存（按产品要求）
├── checkpoints/    # 训练检查点，必须备份
├── outputs/        # 推理/评测结果
└── logs/           # 服务与作业日志
```

这是本章建议，不是 DGX OS 强制路径。[S60] 它的价值在于可以定义不同备份、权限和生命周期：dataset 可只读；cache 可删除重建；checkpoint 需要高频增量备份；secret 不属于任何上述共享目录。

容器示例：

```bash
# 适用前提：目录已创建、属主/容量正确；替换 IMAGE。
docker run --rm -it --gpus all \
  --ipc=host \
  -v /srv/dgx/projects/demo:/workspace/project \
  -v /srv/dgx/datasets:/workspace/datasets:ro \
  -v /srv/dgx/hf-cache:/root/.cache/huggingface \
  -v /srv/dgx/checkpoints/demo:/workspace/checkpoints \
  -w /workspace/project \
  <IMAGE:TAG> bash
```

`--ipc=host` 常用于 PyTorch DataLoader/共享内存和部分推理配方，但它降低 IPC 隔离，只在框架需要且容器受信时使用。不要条件反射地加 `--privileged`、挂载 `/var/run/docker.sock` 或把整个 `/` 映射进容器。

### 4.4 容器版本账本

每个可复现实验至少记录：

```yaml
host:
  device: DGX Spark Founders Edition
  dgx_os: "7.5.0"
  driver: "580.159.03"
  kernel: "6.17"
container:
  reference: "nvcr.io/nvidia/<name>:<tag>"
  digest: "sha256:<digest>"
model:
  handle: "<org/model>"
  revision: "<commit-or-tag>"
  license_accepted: true
code:
  repository: "<url>"
  commit: "<sha>"
runtime:
  command_file: "run.sh"
  env_file_without_secrets: "runtime.env.example"
data:
  manifest_sha256: "<hash>"
```

仅保存 `requirements.txt` 不够：底层镜像、系统驱动、模型 revision、数据和命令参数都可能改变结果。也不要把真实 token 写进 YAML；只记录 secret 名称和获取方式。

## 5. ARM64 兼容性：从“能装”走到“能正确运行”

### 5.1 五类常见不兼容

1. **只有 amd64 镜像**：拉取时出现 no matching manifest，或通过模拟运行但 CUDA 不可用。
2. **Python 没有 aarch64 wheel**：pip 尝试本地编译，随后因 Rust/C++/系统库缺失失败。
3. **源码含 x86 intrinsic/汇编**：AVX/SSE 路径无法编译；需要 NEON/SVE/SIMDe/SSE2NEON 或通用实现。[S33]
4. **弱内存序暴露竞态**：依赖 x86 TSO 偶然正确的无锁代码，在 ARM 上出现间歇错误。修复必须使用正确原子与内存序，而不是加 sleep。
5. **CUDA 架构未包含 GB10**：二进制只带旧 GPU cubin，又没有合适 PTX JIT 回退；表现为 no kernel image、编译失败或性能异常。

快速检查：

```bash
# 适用前提：在 Spark 主机/目标容器中执行，均为只读。
uname -m
python3 - <<'PY'
import platform, sys
print(platform.machine())
print(sys.version)
PY
file <BINARY_OR_SO>
readelf -h <BINARY_OR_SO> | sed -n '1,25p'
```

### 5.2 本机编译 CUDA/CMake

Porting Guide 的本机 CMake 示例把 CUDA 架构设为 `121-real`，llama.cpp Spark 配方则使用 `121a-real`。两者语法来自不同项目/CMake 处理，不能随意互换。[S20][S31]

通用 CMake 验证示例：

```bash
# 适用前提：DGX OS 自带 CUDA SDK，已安装 git/cmake/build 工具；从 NVIDIA 示例仓库构建。
git clone https://github.com/NVIDIA/CUDALibrarySamples.git
cd CUDALibrarySamples/cuBLAS/Level-3/gemm
cmake -S . -B build -DCMAKE_CUDA_ARCHITECTURES="121-real"
cmake --build build -j"$(nproc)"
./build/cublas_gemm_example
```

若 CMake 找不到 nvcc，可显式加 `-DCMAKE_CUDA_COMPILER=/usr/local/cuda/bin/nvcc`。不要把这条处理推广成“任何项目都必须写死路径”；先看项目 toolchain 和容器内 CUDA 布局。

### 5.3 CPU 编译优化不是越激进越好

Spark 是 ARMv9.2-A 混合 P/E 核。Porting Guide 建议本机可用 `-march=native`，较新的 GCC 15/LLVM 21 可用 `-mcpu=gb10`；若产物要在更广泛 ARM64 主机运行，就应选择较保守目标并做多版本分发。[S32]

```bash
# 适用前提：仅为本机专用二进制；编译器支持相应选项。
cc -O3 -march=native -o app app.c
```

不要把本机优化产物上传后宣称“通用 aarch64”。发布时至少用 `file` 检查架构，在干净 ARM64 环境运行测试，并记录 glibc、libstdc++ 与动态链接依赖。含并发/无锁结构的代码还要在 ThreadSanitizer 可用环境或专门压力测试中验证，不把 ARM 上偶发错误归因于“硬件不稳定”。

### 5.4 x86_64 主机交叉编译

NVIDIA 提供了在 x86_64 Docker 环境安装 `gcc-aarch64-linux-gnu`、`g++-aarch64-linux-gnu` 与 `cuda-cross-sbsa` 的参考流程，要求 CUDA 13.0 起步。[S31] 交叉编译适合 CI，但要同时处理目标 sysroot、ARM64 三方库和运行时动态链接器；最后必须把产物放到真实 Spark 验证。

验收产物：

```bash
# 适用前提：在构建主机执行；只读。
file vectorAdd
readelf -h vectorAdd | grep -E 'Class|Machine'
```

期望 Machine 为 AArch64。只有 ELF 架构正确还不够；还要在 Spark 上运行、验证数值，并在 `ldd`/启动日志中确认没有误链 x86 或缺失的目标库。

### 5.5 依赖失败的处理阶梯

当 `pip install` 失败时，不要立刻 `sudo pip`：

1. 确认包名、版本、Python 版本和 `uname -m`。
2. 看官方 Spark playbook/NGC 是否已经带该依赖。
3. 看 PyPI wheel tags 或项目 release 是否有 `manylinux_*_aarch64`。
4. 若只有源码，读项目 ARM64 构建说明，固定源码 commit，在容器中安装编译依赖。
5. 运行上游测试与最小业务正确性测试。
6. 将构建封装成 Containerfile/Dockerfile，保存镜像 digest，禁止在生产主机临时手工 patch。
7. 如果 Porting Guide 明确标为 No，则最终状态仍是实验性，除非 NVIDIA 更新支持矩阵。

一个实际项目可设置 ARM64 CI 门：构建 wheel/镜像、运行 import、执行 CPU/GPU smoke、数值容差测试、冷启动服务、处理一个代表性请求、重启后重复。这样避免开发最后一天才发现某个深层依赖只有 x86 二进制。

## 6. 开发环境的三种模式：Jupyter、容器 shell 与 AI Workbench

### 6.1 集成 JupyterLab：最快验证，适合探索

Dashboard 的 JupyterLab 会在指定工作目录创建虚拟环境并安装推荐包。它适合查看数据、跑 notebook、验证 GPU 和复现实验，但不应成为唯一的环境定义。[S04] 推荐把 notebook 分成三类：

- `00-smoke.ipynb`：环境/设备检查，不下载大模型；
- `10-experiment.ipynb`：调用模块化 Python 代码，只保留可解释输出；
- `90-report.ipynb`：读取已生成结果，不直接执行昂贵训练。

把核心训练、索引或服务逻辑放进 `.py`/包，notebook 只做编排。否则 cell 执行顺序、隐藏状态和手工安装会让实验无法重现。提交前清除敏感输出、大型 tensor 和 token；用 `pip freeze` 只能辅助记录，不能替代容器/锁文件。

远程访问时通过 Sync/SSH 隧道，不开放 notebook 端口到公网。查看某用户分配的端口可读取官方端口文件，但不要编辑它冒充配置 API：

```bash
# 适用前提：只读查看；Dashboard/JupyterLab 已由官方组件管理。
sudo cat /opt/nvidia/dgx-dashboard-service/jupyterlab_ports.yaml
```

### 6.2 直接容器 shell：控制力最强，适合框架工程

对于 PyTorch、TensorRT-LLM、vLLM、JAX 等，直接使用固定 NGC 容器最透明。把启动命令放进 Git 管理的 `run-dev.sh`，但 secret 只从环境或 secret manager 注入。

```bash
#!/usr/bin/env bash
# 适用前提：示意模板；先把 IMAGE 替换为 NGC Catalog 当天确认支持 ARM64/GB10 的固定 tag。
set -euo pipefail
: "${IMAGE:?set IMAGE to a pinned NGC image}"
docker run --rm -it --gpus all \
  --ipc=host \
  --shm-size=16g \
  -v /srv/dgx/projects/demo:/workspace/project \
  -v /srv/dgx/datasets:/workspace/datasets:ro \
  -v /srv/dgx/hf-cache:/root/.cache/huggingface \
  -v /srv/dgx/checkpoints/demo:/workspace/checkpoints \
  -w /workspace/project \
  "$IMAGE" bash
```

`--shm-size` 和 `--ipc=host` 二选一或并用要服从框架配方；它们解决的是共享内存/IPC，不会增加 128 GB 物理内存。容器退出后 `--rm` 删除容器元数据，因此所有重要结果必须写在挂载目录。

### 6.3 AI Workbench：适合可移植项目与图形化团队协作

AI Workbench 把项目视为 Git 仓库，以 `.project/spec.yaml` 和包/构建配置描述容器；Desktop App 或 `nvwb` 可对本地/远端 location 进行同构管理。它能运行 JupyterLab、VS Code 等应用，并把环境变化纳入项目状态。[S40][S41]

Spark 官方 RAG playbook 给出的路径是：在 Spark 上打开 AI Workbench 完成安装，克隆 NVIDIA 的 RAG 项目，配置所需 API key，启动项目并验证。[S18] 这条路径的优势不是“RAG 算法不同”，而是项目环境、应用入口和 Git 状态更容易交接。

但 AI Workbench 不是绝对安全沙箱：

- 项目 secret 的名称会写入 spec，值不会提交仓库；值仍可能以未加密形式存在 context 主机运行时目录。[S42][S43]
- 项目容器可见哪些 host mount、GPU、网络和凭据，由用户配置决定。
- 构建上下文受到限制，build script 不能假设能读取整个项目或运行时变量。[S41]
- 远端 location 使用 SSH；网络边界和账户权限仍由管理员负责。

因此，WorkBench 项目应记录 base image digest、secret 名称、mount 目的、应用端口和数据许可；敏感数据不应因为“在容器里”就取消主机侧访问控制。

### 6.4 VS Code/远程 IDE

NVIDIA playbooks 也覆盖 VS Code、vibe coding 和本地代理。[S27] 安全上把 IDE 看成远程代码执行工具：扩展可执行代码，Remote SSH 具有用户权限，dev container 可能挂 Docker socket。企业环境应固定允许的扩展源、启用代码签名/审计、限制 agent secret，并避免把推理 API 与 IDE 隧道无鉴权地暴露到共享网段。

## 7. PyTorch 训练与微调：从 smoke test 到可恢复作业

### 7.1 先区分预训练、全量微调、LoRA 与 QLoRA

- **从头预训练**同时保存权重、优化器状态、梯度与激活，算力、数据和时间需求最大。Spark 更适合算法/小模型原型、数据管线验证或 NVFP4 等特定研究配方，而不是替代大规模训练集群。
- **全量 SFT**更新所有参数。官方 PyTorch playbook 提供 Llama 3.2 3B 全量示例，适合验证完整训练链。[S16]
- **LoRA**冻结主体权重，只训练低秩适配器，显著降低可训练参数和优化器状态；官方示例覆盖 8B 和 70B。
- **QLoRA**进一步把基础权重量化，用低精度权重加 LoRA 训练，内存更省，但数值、算子和量化库兼容性更复杂。

“支持最大 200B 参数微调”是平台能力表述，不等于任何 200B 模型都能用任意序列长度、batch 和优化器在单机稳定训练。参数数量之外还要看稠密/MoE、精度、激活、优化器、checkpoint 格式、数据加载与实现是否利用 UMA。[S01][S10]

### 7.2 训练前的最小验证

进入 NVIDIA 针对 Spark 的 PyTorch 容器后：

```bash
# 适用前提：在已经通过 Spark playbook/NGC Catalog 选择的 PyTorch ARM64 容器中执行。
python3 - <<'PY'
import platform, torch
print("arch:", platform.machine())
print("torch:", torch.__version__)
print("cuda build:", torch.version.cuda)
print("cuda available:", torch.cuda.is_available())
if torch.cuda.is_available():
    print("device:", torch.cuda.get_device_name(0))
    x = torch.randn(2048, 2048, device="cuda", dtype=torch.float16)
    y = x @ x
    torch.cuda.synchronize()
    print("checksum:", float(y[0, 0]))
PY
```

它验证 import、CUDA 可用、一次矩阵乘与同步。下一步再验证目标 dtype（BF16/FP16/FP8/NVFP4 路径）、数据集读取、单 batch forward/backward 和保存/恢复。不要一上来下载 70B 模型后才发现基础环境错误。

### 7.3 使用官方 PyTorch fine-tune 配方

官方仓库在 `nvidia/pytorch-fine-tune/assets` 提供 3B 全量、8B LoRA、70B LoRA 和 70B QLoRA 脚本，并暴露 `batch_size`、`seq_length`、`gradient_accumulation_steps`、`gradient_checkpointing`、`lora_rank`、`output_dir` 等参数。[S16]

最小学习性运行：

```bash
# 适用前提：已经按 S16 的当前容器步骤进入环境；已接受模型许可并完成 HF 鉴权；
# 代码固定到审阅过的 playbook commit；当前目录为 assets。
python Llama3_8B_LoRA_finetuning.py \
  --dataset_size 100 \
  --num_epochs 1 \
  --batch_size 2 \
  --output_dir /workspace/checkpoints/llama3-8b-lora-smoke
```

这里显式给 `output_dir`，因为 playbook 说明默认可能不保存模型。smoke test 的目标是证明端到端链路，而非产生有业务意义的 adapter。正式训练要另行验证数据许可、训练/验证切分、随机种子、超参数、评测与 checkpoint 恢复。

### 7.4 NeMo AutoModel 路径

NeMo playbook 使用 NGC `nemo-automodel` 容器和预配置 recipe，支持 LoRA/QLoRA 示例，并指导检查 checkpoint 的 `config.yaml`、model、optimizer、rng 和 scheduler 状态。[S17] 它更适合希望沿 NVIDIA 模型训练生态、recipe 与未来多节点扩展的人。

关键原则是“复制 recipe，再改配置”，不要直接修改容器中 `/opt/Automodel` 的唯一副本：

```bash
# 适用前提：已按当前 NeMo Spark playbook 启动对应容器；目标文件实际存在。
cd /opt/Automodel
cp examples/llm_finetune/finetune.py /workspace/project/my_finetune.py
```

官方示例使用 Hugging Face gated model 时需要 `HF_TOKEN`，并要求先在模型页接受许可。不要把 token 写在 notebook、Dockerfile 或 shell script。若出现“ARM64 package not available”，playbook 建议从源码/ARM64 flags 构建；此时应把该依赖单独固定版本，状态至少降为“官方配方内的兼容修复”，而不是泛化为所有包均支持。

### 7.5 训练容量的调参顺序

OOM 时，建议按对任务语义影响由小到大处理：

1. 停止无关模型服务、浏览器重页面和重复 notebook kernel。
2. 确认没有遗留训练进程/容器与重复加载权重。
3. 减小 per-device batch，增加 gradient accumulation 维持有效 batch。
4. 开 gradient checkpointing，以额外计算换激活内存。
5. 减序列长度或采用 sequence packing；这会改变长上下文能力与数据分布，必须记录。
6. 从全量 SFT 改 LoRA/QLoRA；这已经改变训练方法，必须重新设计评测。
7. 调低 LoRA rank、优化器状态精度或使用分片。
8. 多机分片；只有单机稳定、NCCL 基线通过后再做。

清页缓存不是常规调参：

```bash
# 适用前提：仅在调试时；已停止目标工作负载并确认写入已同步；需要 sudo。
sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'
```

这是官方已记录的 UMA 调试 workaround。[S10] 它会丢掉有用页缓存、影响系统上其他作业，不能放进每个训练 epoch 或生产服务的自动脚本。频繁依赖它说明容量预算/生命周期有问题。

### 7.6 checkpoint 是训练系统的核心，不是附属文件

一个可恢复 checkpoint 至少要有：模型/adapter、优化器、scheduler、global step、随机数状态、数据采样位置、训练配置、代码 commit、容器 digest 和 tokenizer/model revision。只保存 adapter 权重可以做推理交付，但不能保证从中断点等价续训。

恢复演练必须在真正训练前做：运行几十步、保存、退出容器、重启主机或换新容器、从 checkpoint 恢复，再比较 global step、loss 趋势和输出结构。训练一天后才第一次测试恢复，是不可接受的运维风险。

### 7.7 数据加载与统一内存争用

传统 dGPU 优化常鼓励大量 pinned memory、预取 worker 和 OS page cache。Spark 的 CPU 与 GPU共享同一物理池，过大的 dataset cache、过多 DataLoader worker/prefetch 或无界 tokenizer cache 会直接挤压模型。调优要共同观察吞吐与内存，而不是单独把 GPU utilization 拉满。

建议从小 worker 数、有限 prefetch 和可测 batch 开始；比较数据加载等待、CPU 占用、系统内存和 tokens/s，再增加并发。数据集最好是适合顺序读取/分片的格式，避免成千上万小文件把元数据和随机 I/O 变成瓶颈。

## 8. 推理引擎选择：没有“永远最快”的答案

### 8.1 比较矩阵

| 路径 | 支持状态 | 主要优势 | 主要代价 | 适合 |
|---|---|---|---|---|
| NVIDIA NIM | 符合 Spark profile 时为官方产品路径 | 打包好的模型服务、标准 API、企业支持选项 | 并非所有模型有 profile；需 NGC/许可/entitlement | 快速、受支持的服务化 |
| TensorRT-LLM | 官方支持/官方配方 | Blackwell 优化、量化、引擎与多机并行能力 | 模型适配与版本组合严格，构建/调参更复杂 | 性能优先、固定模型 |
| vLLM | 官方 Spark 配方 | OpenAI API、PagedAttention、连续批处理、生态广 | 模型/量化/容器变化快，多机引入 Ray | 通用 LLM 服务与吞吐 |
| SGLang | 官方 Spark 配方 | 结构化生成、prefix/radix cache 与服务生态 | 支持矩阵与容器需逐模型核对 | 复杂提示/代理服务实验 [S26] |
| llama.cpp | 官方 Spark 配方 + 上游开源 | GGUF、依赖轻、源码可控、OpenAI API | 转换/量化质量与上游变动；功能依模型 | 本地、离线、量化模型 |
| Ollama | 官方 Spark 配方 | 模型管理和 API 简单，与 Open WebUI 结合快 | 抽象层较高、细粒度性能控制较少 | 个人助手、演示、桌面使用 |
| 原生 Transformers | NGC/PyTorch 内可行 | 研究代码透明、易改模型 | 服务吞吐/内存效率通常需自建 | 算法验证、离线推理 |

“哪个最快”必须限定模型、精度、输入/输出长度、并发、首 token 延迟、稳态 tokens/s、能耗与正确性。一个长上下文单用户工作负载的最佳引擎，不一定适合 32 并发短问答。量化改变精度、容量和 kernel 路径，不能只比模型名。

### 8.2 公平基准的最小协议

1. 固定同一模型 revision、tokenizer、chat template 与量化权重。
2. 固定容器 digest、DGX OS/driver、服务参数和电源/温度环境。
3. 先完成 warm-up；把模型加载时间与请求性能分开记录。
4. 同时报告 TTFT、inter-token latency、端到端 latency、output tokens/s、总 throughput、错误率与最大稳定并发。
5. 输入/输出 token 由同一 tokenizer 统计；不能按字符数比较。
6. 运行足够时间观察热稳态、OOM、内存回收与日志增长。
7. 记录质量回归：困惑度/任务集/工具调用 JSON 合法率/多模态结果，而不是只看速度。

## 9. vLLM：通用 OpenAI 兼容服务

### 9.1 单机官方路径

NVIDIA Spark playbook 要求从 NGC Catalog 查找最新兼容构建，把容器标签与 HF 模型 handle 放到变量中；其示例标签会随仓库更新。[S14][S57]

```bash
# 适用前提：部署当天确认 IMAGE_TAG 支持 linux/arm64、GB10 和目标模型；模型许可已接受。
export IMAGE_TAG='<verified-vllm-tag>'
export HF_MODEL_HANDLE='<org/model>'
export HF_TOKEN='<inject-from-secret-store>'

docker pull "nvcr.io/nvidia/vllm:${IMAGE_TAG}"
docker run -d --name vllm-server \
  --gpus all \
  -p 127.0.0.1:8000:8000 \
  -e HF_TOKEN \
  -v /srv/dgx/hf-cache:/root/.cache/huggingface \
  "nvcr.io/nvidia/vllm:${IMAGE_TAG}" \
  vllm serve "$HF_MODEL_HANDLE" \
    --gpu-memory-utilization 0.80
```

与官方教程中 `-p 8000:8000` 相比，这里故意绑定 `127.0.0.1`，这是本章的安全建议，不改变容器内部端口。外部客户端通过 SSH 隧道或受控网关访问：

```bash
# 适用前提：在客户端执行，SSH 可达。
ssh -L 8000:localhost:8000 <user>@<spark-ip>
```

健康检查与日志：

```bash
# 适用前提：容器名为 vllm-server。
timeout 900 bash -c \
  'until curl -sf http://127.0.0.1:8000/health >/dev/null; do sleep 10; done' \
  || { docker logs --tail 200 vllm-server; exit 1; }

curl -sS http://127.0.0.1:8000/v1/models
docker logs --tail 100 vllm-server
```

测试请求：

```bash
# 适用前提：服务 ready；model 字段必须与服务实际模型一致。
curl -sS http://127.0.0.1:8000/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "<org/model>",
    "messages": [{"role": "user", "content": "用一句话解释统一内存。"}],
    "max_tokens": 128,
    "temperature": 0.2
  }'
```

不要把真实 token 放进 `docker inspect` 可读的环境变量用于多租户主机；更严格环境可用只读 token 文件、短期凭据或支持的 secret 注入方式。模型下载完成后，若上游/容器支持离线模式，可在隔离测试中验证断网重启，不要未经验证就假设缓存完整。

### 9.2 vLLM 调参解释

- `--gpu-memory-utilization` 是引擎预算参数，不是物理 GPU 独占保证；在 UMA 上仍与 OS/其他进程争用。
- `--max-model-len` 对 KV cache 影响显著。模型卡标称最大上下文不代表你应默认分配最大值。
- `--max-num-seqs`/batch 控制并发与吞吐，也改变峰值内存和尾延迟。
- prefix caching 对重复前缀有利，但占缓存并改变测试条件。
- tool/reasoning parser 与 chat template 必须匹配模型；“能生成文本”不代表工具调用格式正确。
- quantization 必须匹配模型权重、引擎和 kernel。不要仅修改一个参数把 BF16 模型称为 FP4。

调参顺序：先单并发短上下文正确性；再目标上下文；再逐步加并发；最后调整缓存、批处理与编译优化。每一步保存参数和结果，出现 OOM 时回到最后稳定点。

### 9.3 服务持久化

开发时 `docker run -d` 足够，长期服务至少需要：固定 digest、restart policy、健康检查、资源/日志策略、只读数据挂载、非 root（若镜像支持）、模型缓存容量告警与入口鉴权。不要直接把 8000 暴露公网；OpenAI 兼容描述的是 API schema，不意味着自带生产鉴权、配额或 TLS。

## 10. TensorRT-LLM：性能优先的固定模型路径

### 10.1 为什么使用容器

TensorRT-LLM 与 CUDA、TensorRT、模型实现和插件版本耦合紧密。Spark 官方 playbook 用 NGC release 容器验证 import、quickstart、多模态与 API，是更稳妥入口。[S15][S47] 不建议在主机全局环境里混装不同 TensorRT wheel。

基础验证的形态：

```bash
# 适用前提：TAG 是当前 Spark playbook/NGC Catalog 验证标签；示例不能自动继承旧文档标签。
export TRTLLM_IMAGE="nvcr.io/nvidia/tensorrt-llm/release:<verified-tag>"
docker pull "$TRTLLM_IMAGE"
docker run --rm --gpus all "$TRTLLM_IMAGE" nvidia-smi
docker run --rm -it --gpus all "$TRTLLM_IMAGE" \
  python -c 'import tensorrt_llm; print(tensorrt_llm.__version__)'
```

模型工作流通常包含：下载/转换 checkpoint、选择 dtype/量化、生成/加载 engine 或用 LLM API 动态构建、配置 KV cache/并行、启动 OpenAI 兼容服务、正确性与性能验证。不同版本 API 变化明显，必须以容器内 examples 和同版本文档为准。

### 10.2 缓存与启动参数

官方配方把 Hugging Face cache 挂到主机，并常使用 `--ulimit memlock=-1 --ulimit stack=67108864 --gpus all --ipc=host --network host`。[S15] 这些参数有明确含义：锁页限制、栈、GPU、IPC 与 host network。生产化时要逐项评估；尤其 `--network host` 让服务直接进入主机网络命名空间，应配合绑定地址、防火墙和入口认证，不应作为“性能参数”无条件复制。

### 10.3 Engine 可移植性

TensorRT engine 通常与 TensorRT/CUDA、GPU 架构、构建参数和模型紧密绑定。把 engine 当成派生产物：保存原始模型 revision、构建容器 digest、builder 参数、目标架构、校准数据/量化配置和哈希。不能只备份 engine 而丢失重建证据，也不要假设一个 x86+其他 GPU 构建的 engine 可直接搬到 Spark。

## 11. llama.cpp：轻量、GGUF 与源码可控

### 11.1 官方 GB10 构建

Spark 官方 playbook 安装 git、clang、cmake、curl/SSL 开发库，克隆 `ggml-org/llama.cpp`，以 CUDA、RPC 和 `121a-real` 目标构建 `llama-server`。[S20]

```bash
# 适用前提：DGX OS 当前 CUDA 工具链可用；有约 40GB 以上空间（具体按模型）；
# 为可复现部署，应把 LLAMA_CPP_REV 替换为审阅过的提交，而不是长期漂移 main。
sudo apt update
sudo apt install -y git clang cmake libcurl4-openssl-dev libssl-dev
git clone https://github.com/ggml-org/llama.cpp.git ~/llama.cpp
cd ~/llama.cpp
git checkout <LLAMA_CPP_REV>
cmake -B build \
  -DGGML_NATIVE=ON \
  -DGGML_CUDA=ON \
  -DGGML_CURL=ON \
  -DGGML_RPC=ON \
  -DCMAKE_CUDA_ARCHITECTURES=121a-real
cmake --build build --config Release --target llama-server -j"$(nproc)"
```

构建完成后先看帮助与版本，不直接运行未知参数：

```bash
./build/bin/llama-server --version
./build/bin/llama-server --help | sed -n '1,120p'
```

### 11.2 启动 GGUF 服务

官方示例可以用 `-hf` 自动下载指定 GGUF，也可用本地 `--model`。长期服务更适合先下载、校验并固定文件；多模态模型还可能需要 mmproj。[S20][S50]

```bash
# 适用前提：GGUF 与模型许可证已核验；路径真实存在；参数以当前 --help 为准。
./build/bin/llama-server \
  --model /srv/dgx/models/example/model.gguf \
  --host 127.0.0.1 \
  --port 30000 \
  --ctx-size 32768
```

健康检查和请求：

```bash
# 适用前提：server 正在加载；最多等待 15 分钟。
timeout 900 bash -c \
  'until curl -sf http://127.0.0.1:30000/health >/dev/null; do sleep 5; done'

curl -sS http://127.0.0.1:30000/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{
    "model": "local-gguf",
    "messages": [{"role": "user", "content": "hello"}],
    "max_tokens": 64
  }'
```

GGUF 量化后更小不等于无损。要记录量化类型、量化工具 commit、源模型哈希和任务质量评测。`ctx-size`、并发 slots、GPU offload 和 KV cache 精度共同决定内存；默认尝试最大上下文可能造成不必要的预留，显式设业务需要值更可控。

### 11.3 MTP/推测解码

NVIDIA 的 llama.cpp 示例包含对兼容 Qwen MTP 模型的 speculative decoding 参数。[S20] 只有模型明确带 MTP/draft 能力、当前 llama.cpp commit 支持对应参数和 chat template 时才启用。推测解码的收益取决于 draft 接受率、额外计算、提示长度和并发；必须与不开启的基线对比，并验证输出语义/格式。

## 12. Ollama 与 Open WebUI：最短的本地聊天路径

### 12.1 定位与支持边界

Ollama 把模型下载、Modelfile 和 HTTP API 封装成易用体验；NVIDIA 提供 Spark 安装和通过 Sync 隧道访问的 playbook。[S21] Open WebUI 再提供浏览器界面、用户/会话和模型选择；官方 playbook可在远程或桌面 Spark 上以容器部署，并通过持久卷保存状态。[S22]

它们适合个人助手、演示和内网原型。生产使用仍要补齐：版本固定、管理员初始化、用户鉴权、HTTPS/网关、备份、模型许可、审计、资源隔离和更新策略。Web UI “可登录”不等于 API 全部受相同保护。

### 12.2 Ollama 最小验证

具体安装命令以当前 NVIDIA Spark playbook 为准；Ollama 的通用 Linux 服务与 HTTP API 语义可与上游文档交叉核对。[S51] 安装后可做：

```bash
# 适用前提：Ollama 已按 S21 安装并由服务管理；均为只读/普通 API 验证。
ollama --version
systemctl status ollama --no-pager
curl -sS http://127.0.0.1:11434/api/tags
```

从客户端隧道：

```bash
# 适用前提：Ollama 只在 Spark localhost 监听，SSH 可达。
ssh -L 11434:localhost:11434 <user>@<spark-ip>
curl -sS http://127.0.0.1:11434/api/tags
```

模型拉取命令要用 NVIDIA playbook/模型页当前列出的、确认在 Spark 使用 GPU 的模型；不要看到 Ollama library 有某模型就推断 GB10 性能和容量足够。

### 12.3 Open WebUI 数据持久化

容器部署时至少把 Open WebUI 数据卷持久化，升级前备份。管理员第一个注册流程应在受控网络完成；不要在端口对所有网段开放时等待“稍后再注册”。如果与 Ollama 同容器/同 compose 网络，确认 WebUI 连接的后端地址不是错误的 `localhost`（容器内 localhost 指容器自身）。

对团队使用，建议把 WebUI 视为应用层而不是模型层：模型服务独立绑定内网接口，WebUI 通过固定 API 访问；这样可以分别更新、限流和审计。个人演示可以采用官方一体化配方以减少复杂度。

## 13. NVIDIA NIM：打包的模型微服务

### 13.1 免费访问、企业 entitlement 与“支持”不是一回事

开发者计划可能允许拉取符合条件的 NIM 进行研究、开发和实验；企业生产支持、软件生命周期和 SLA 需要 NVIDIA AI Enterprise—DGX Spark entitlement。其他 NVIDIA AI Enterprise 权利不必然自动覆盖 Spark，需核对证书。[S07][S23][S39]

另一个常见误区是“NGC 里有这个 NIM，因此 Spark 能跑”。正确判断是：NIM support matrix/模型 profile 明确列出 Spark/GB10，再看模型许可、精度和容器 tag。[S58]

### 13.2 NIM 的标准工作流

1. 登录 NGC，并避免泄露 Personal API Key。
2. 在 NIM support matrix 选择 Spark 兼容模型/profile。
3. 拉取固定 tag，记录 digest 与 license。
4. 创建独立模型缓存目录，确认磁盘容量。
5. 按该 NIM 文档提供 `NGC_API_KEY`/cache/profile 环境与 GPU 参数。
6. 先绑定 localhost 或受控服务网，启动后检查 `/v1/health/ready`、`/v1/models` 或该版本文档规定的端点。
7. 做业务请求、重启、缓存离线、并发与故障恢复测试。

NIM 容器的具体环境变量和端点可能随模型/版本不同，本章不编造一条“适用于所有 NIM”的 `docker run`。以 S23 的 Spark playbook 和目标 NIM 页面为执行依据。把参数渲染后保存为不含 secret 的服务定义，部署时再注入密钥。

### 13.3 NIM 与自建 vLLM/TensorRT-LLM 的取舍

NIM 的价值在于 NVIDIA 预包装和 profile，减少用户自己组合引擎/模型的工作；自建 vLLM/TensorRT-LLM 提供更大参数自由度和上游功能速度。若目标是企业支持与快速集成，先看 NIM；若需要新模型/自定义 kernel/前沿参数，评估自建路径并承担验证责任。二者可同时存在：用 NIM 做稳定基线，用自建服务做 A/B，但必须隔离端口、缓存和容量。

## 14. RAG：Spark 上真正困难的是数据与评测，不是“连上向量库”

### 14.1 参考架构

一个本地 RAG 最少有六段：采集、解析/清洗、切分、embedding、向量/关键词索引、检索+重排+生成。每段都有版本：解析器可能改变文本；chunk 参数改变召回；embedding 模型改变向量空间；索引参数改变近似召回；生成模型/chat template 改变答案。

```text
原始文档（不可变、带许可与哈希）
  → 解析文本（记录解析器版本）
  → chunk（记录长度、重叠、元数据）
  → embedding（模型 revision、维度、归一化）
  → index（类型与参数）
  → query rewrite / hybrid retrieval / rerank
  → prompt assembly（引用与长度预算）
  → LLM answer（模型、模板、采样参数）
  → 评测与追踪
```

128 GB UMA 能让 embedding、向量索引和生成模型共享大容量，但它们也会竞争同一池。批量建索引与在线 LLM 服务不应无界并发；可分时运行，或把索引/数据库放到独立进程/另一台主机。

### 14.2 官方 AI Workbench RAG 配方

Spark playbook 用 AI Workbench 克隆一个可复现 agentic RAG 项目，要求准备对应 API key，再由 Workbench 管理应用。[S18] 适合初学与团队交接。使用时要把示例的外部 API 依赖、数据上传范围和 secret 存储重新审查：如果业务要求完全离线，任何云 embedding/LLM endpoint 都必须替换成本地服务，并实测没有 egress。

验证不能止于“UI 能回答”：

- 给一组文档内有明确答案的问题，测 recall@k/上下文是否包含证据。
- 给文档内没有答案的问题，检查是否拒答而非编造。
- 检查引用是否能定位到真实文档和页/段，而不是模型生成的假链接。
- 修改/删除文档后，确认增量索引不会保留陈旧 chunk。
- 处理恶意文档中的 prompt injection，确保检索文本被当成数据，不是高优先级指令。
- 评估中文、表格、扫描 PDF、代码和多语种解析质量。

### 14.3 完全本地 RAG 的服务分层

可以把生成引擎设为本地 vLLM/llama.cpp/Ollama/NIM，embedding 与 reranker 也使用本地 ARM64/CUDA 兼容模型。应用通过 OpenAI 风格接口连接生成服务，但 embedding API 是否同构要看引擎；不要假设所有 OpenAI compatible server 实现所有 endpoint。

一个稳妥的网络布局：

```text
浏览器
  └─ HTTPS/认证网关（管理网）
       └─ RAG 应用（仅内网）
            ├─ LLM API（localhost/容器网）
            ├─ Embedding/Rerank API（localhost/容器网）
            └─ Vector/metadata store（持久卷，不对用户网暴露）
```

数据目录只读输入，索引目录和应用数据库单独备份。不要把可再生成的 embedding cache 与不可丢失的原文、访问控制元数据混在一个无差别 volume。

### 14.4 RAG 容量规划

容量由三部分组成：模型常驻、索引常驻/映射、请求瞬态。若向量为 FP32，粗略原始向量体积是 `向量数 × 维度 × 4 bytes`，还要加索引结构、ID/metadata、数据库 WAL 与页缓存。百万级 chunk、高维 embedding 可能占数 GB 到更多；HNSW 等图索引还有边开销。不要只看索引文件大小，因为 mmap 与 page cache 也占 UMA。

先用代表性 1% 数据建立索引，测每文档 chunk 数、索引增量、查询延迟和召回，再外推并留余量。业务数据更新率高时，还要测试 compaction/rebuild 峰值空间，避免 NVMe 满导致整个主机和模型服务异常。

### 14.5 RAG 供应链和内容安全

文档可能携带恶意指令、链接和代码。RAG 系统要：

- 为来源、租户、权限和保留期做元数据过滤；检索后再过滤不够，必须在查询阶段强制 ACL。
- 对解析器、OCR、office/PDF 库做漏洞更新和沙箱隔离。
- 不让模型根据检索文本自动执行 shell、网络或工具；工具调用要策略校验和最小权限。
- 输出引用必须由应用依据检索结果生成/校验，不能完全信任模型口述。
- 将提示、检索 chunk ID、模型 revision 和回答保留为隐私合规的审计事件，敏感正文按政策脱敏。

## 15. 多模态、图像生成与视频工作流

### 15.1 官方配方覆盖范围

NVIDIA Spark playbooks 包含 TensorRT 环境里的 FLUX.1 Dev、FLUX.1 Schnell、SDXL 推理，以及 FLUX DreamBooth LoRA、VLM fine-tuning、视频搜索/摘要、ComfyUI 等。[S19][S27] 这证明 Spark 不只做 LLM，但每个配方的模型许可、磁盘、容器与 UI 暴露方式都不同。

多模态的共同资源特点：

- 图像模型可能同时加载文本编码器、DiT/UNet、VAE；权重之外有高分辨率 latent/workspace。
- 视频需要 NVDEC/CPU decode、帧缓存、预处理与可能的 embedding；帧率×分辨率×并发会快速扩大内存/存储。
- VLM 长视频训练同时涉及视频抽帧、语言序列和梯度；数据管线可能比 GPU kernel 更早成为瓶颈。
- ComfyUI 工作流中的第三方 custom node 是代码供应链，不能因为 UI 拖拽就跳过审计。

### 15.2 多模态推理的验证清单

1. 固定输入图/视频哈希、模型 revision、seed、分辨率、steps、guidance 与 dtype。
2. 验证输出文件真实存在、可解码、尺寸/帧数正确，不只看进程 exit 0。
3. 查看容器内 CUDA/TensorRT 版本与目标插件加载日志。
4. 监测主机统一内存、NVMe 写入、温度和长时间稳定性。
5. 对生成结果做安全/许可检查；训练人脸/品牌/隐私数据前取得授权。
6. Web UI 绑定 localhost，经隧道访问；上传目录限制体积和文件类型。

### 15.3 VLM 微调的内存策略

官方 VLM fine-tuning 配方使用 LoRA 和视频采样等方法。[S27] 调参时先降视频帧数/分辨率或序列长度，再评估任务性能；uniform sampling 可能漏掉稀有事件，需要按任务设计 event-aware sampling。训练结束应停止 Jupyter kernel/Streamlit/ComfyUI 等残留服务，避免它们继续占内存。

## 16. 两台 DGX Spark：先把网络当成产品，再谈分布式模型

### 16.1 双机能解决什么，不能解决什么

两机通过 ConnectX-7/QSFP 直连，可让 tensor parallel/FSDP 等把权重或状态分布到两个节点，并通过 NCCL/OpenMPI/Ray 交换数据。它增加总容量，但不是把两块统一内存变成零成本的单一 256 GB；每个同步点都有网络、collective、调度与故障成本。[S12][S14][S15][S24]

适合双机的情况：

- 单机装不下但两机有健康余量的模型；
- 训练需要 FSDP/参数分片；
- 已经证明单机正确，目标是扩大容量/吞吐；
- 有明确的 tensor parallel、pipeline parallel 或数据并行实现。

不适合直接上双机：

- 单机基础 GPU 容器都不稳定；
- 只是希望“两台就自动快两倍”；
- 管理网、时钟、SSH、用户名、容器版本和模型 cache 尚未统一；
- 405B 等极限模型只剩极小上下文/并发，官方也提示缺乏生产内存余量。[S14]

### 16.2 物理与账户前提

官方 Connect Two Sparks playbook要求两端相同用户名、支持的 QSFP/CX-7 线缆、正确方向插入，并用 `ibdev2netdev` 找到 Up 接口。每个物理口会对应逻辑接口，名称因系统/端口而变；示例 `enp1s0f1np1` 不能写死。[S12]

```bash
# 适用前提：两台设备物理连线完成；在两台上分别只读执行。
whoami
hostname
ibdev2netdev
ip -brief link
```

如果没有 Up，先检查线缆方向、端口、重启与固件/驱动，不要在未知接口上套 netplan。管理网和高速数据网应分开：SSH/控制可走 10GbE/Wi-Fi 管理 IP；collective 绑定 CX-7 接口。管理路径保留，可避免错误 netplan 后失联。

### 16.3 静态网络配置的护栏

官方 playbook提供自动脚本和 netplan/临时 IP 两种路径。[S12] 任何持久修改前：

```bash
# 适用前提：只读备份/检查；在每台执行。
sudo netplan get
ls -l /etc/netplan
ip -4 address
ip route
```

使用文档示例地址时必须确保与现有网络不冲突，并替换真实 Up 接口。应用前可用 `sudo netplan try`（若当前 netplan 版本支持）提供超时回滚，再 `netplan apply`。官方清理步骤会删除特定 `40-cx7.yaml`；只有确认文件就是本次 playbook 创建、且有管理访问时才删除，不能泛化成删除所有 netplan。

两端基本验证：

```bash
# 适用前提：替换两端 CX-7 IP；路由已配置。
ping -c 5 <peer-cx7-ip>
ssh <user>@<peer-management-ip> hostname
```

大 MTU、RoCE、交换机 PFC/ECN 等参数不要凭经验一次性开启。先按官方 Spark playbook得到基线；只有性能证据说明需要，并且端到端所有设备一致时再调整。

### 16.4 双向 SSH

分布式脚本常要求两节点相互免密。每台先确保目录权限：

```bash
# 适用前提：在两台各自用户下执行，不会覆盖已有 key。
mkdir -p ~/.ssh
chmod 700 ~/.ssh
```

使用 playbook 的 `discover-sparks` 或手工 `ssh-copy-id`。不要关闭 host key 检查来“解决”自动化；应预先扫描并核对指纹，或由资产系统分发可信 `known_hosts`。私钥不得通过共享目录复制到所有节点；每个身份/节点有独立 key 更易吊销。

### 16.5 NCCL 基线必须先通过

NVIDIA playbook提供指定 NCCL 与 nccl-tests 的两、三、四机流程，设置 socket/IB 接口并运行 `all_gather_perf`。[S24] 两机推理或训练前至少验证：

- 两节点看到本地 GPU；
- 两端 NCCL/测试版本一致；
- SSH 和管理 IP 正确；
- `NCCL_SOCKET_IFNAME`、数据接口和 GID/IB 参数来自实际设备；
- 小尺寸和较大尺寸 collective 都完成，无 hang/error；
- 日志显示走预期 CX-7，而非偷偷走 Wi-Fi/10GbE。

不要把一条峰值带宽数字当永久 SLA；记录 playbook commit、固件/DGX OS、线缆、接口、消息范围和环境变量。系统更新后重跑基线，尤其官方 Release Notes 曾记录多 Spark 性能回归与后续修复。[S02]

### 16.6 两机 vLLM：Ray + tensor parallel

官方 vLLM 配方先完成 Connect Two Sparks，然后在两端下载固定上游提交的 `run_cluster.sh`，用一致的 NGC vLLM 镜像启动 Ray head/worker，并把 UCX、NCCL、OpenMPI、Gloo 等接口绑定到高速网。head 上以 `--tensor-parallel-size 2 --distributed-executor-backend ray` 启动服务；上游分布式服务文档用于解释 tensor/pipeline parallel 与多节点执行器的一般机制。[S14][S46]

流程骨架（不是脱离官方页面可直接执行的完整脚本）：

```bash
# 适用前提：两机网络/NCCL基线通过；两端镜像 digest、用户、模型 cache 路径一致；
# RUN_CLUSTER_REV 和 IMAGE 必须来自当前 S14 配方并经审阅。
export MN_IF_NAME='<actual-up-cx7-interface>'
export VLLM_HOST_IP="$(ip -4 addr show "$MN_IF_NAME" | awk '/inet /{sub("/.*", "", $2); print $2; exit}')"
printf 'interface=%s ip=%s\n' "$MN_IF_NAME" "$VLLM_HOST_IP"
```

head/worker 进程应运行在 `tmux`/systemd/编排器下，因为官方脚本的 shell 退出可能触发容器清理。启动后在 head 容器运行 `ray status`，确认两节点 GPU 资源，再下载模型并启动 vLLM。不要在“Ray 看见两个节点”之前诊断模型并行。

对于官方示例 70B，先用小上下文/低并发验证，再增加。405B AWQ INT4 配方被官方明确标成生产余量不足，只可作为能力实验；它用极短上下文、单序列等约束，不能被宣传为实用 405B 在线服务。[S14]

### 16.7 两机 TensorRT-LLM：OpenMPI 与 TP

TensorRT-LLM Spark 配方配置两节点容器、OpenMPI hostfile、模型下载、配置生成和服务启动。[S15] hostfile 的地址必须是容器/SSH 实际可达地址；两端相同镜像、挂载路径和模型内容。启动前检查：

```bash
# 适用前提：在主节点容器中；hostfile 已按官方配方生成。
cat <HOSTFILE>
mpirun -np 2 --hostfile <HOSTFILE> hostname
```

只有 hostname 测试成功还不够；要运行 NCCL collective 和 TensorRT-LLM 自身 smoke。OpenMPI 以 root 运行的 flags、host key、网络接口都可能带安全风险，不要复制到共享生产网而不做隔离。

### 16.8 两机 PyTorch/FSDP

官方 PyTorch playbook 给出 Docker Swarm、GPU generic resources、compose stack 与多机 fine-tune 示例。[S16] 这是官方配方，但涉及修改 Docker daemon 配置与 Swarm state，风险高于单机容器。执行前备份 `/etc/docker/daemon.json`，记录原内容，验证 JSON，保留管理连接；不要把文档中的示例 GPU UUID 或接口名照抄。

FSDP 原理是把参数、梯度和优化器状态按 rank 分片，需要时 all-gather/reduce-scatter；它减少每节点状态常驻，但激活、临时 all-gather 和通信仍占内存。[S48] 训练命令必须统一 world size、rank、master address/port、模型与数据；一个 rank OOM/退出会导致其他 rank 等待或报 collective error。

双机训练的可恢复性比单机更严格：checkpoint 是每 rank 分片还是 full state dict？是否能在相同 world size 恢复？是否提供转换到单机推理格式？这些要在短作业中验证。

### 16.9 两机常见故障定位

| 症状 | 优先检查 | 不要先做 |
|---|---|---|
| ping 不通 | 物理 Up、IP/掩码、路由、接口名 | 重装 CUDA |
| SSH 一向/双向失败 | 用户名、key 权限、管理 IP、known_hosts | `StrictHostKeyChecking=no` 永久化 |
| NCCL hang | 两端版本、实际接口、日志、MTU、进程存活 | 无界增加 timeout 掩盖问题 |
| Ray 只有一个节点 | head IP、worker 命令、容器网络、端口 | 直接启动大模型 |
| 模型只在一端下载 | cache mount/路径、权限、两端哈希 | 在运行中临时拷贝不记录 |
| 一端 OOM | 每 rank 参数、上下文、其他进程、分片实际生效 | 只清另一端页缓存 |
| 更新后性能下降 | DGX OS/驱动/NCCL 版本与官方已知问题 | 先改十几个 NCCL 变量 |

## 17. 存储与数据生命周期

### 17.1 内置 NVMe 不是无限模型仓库

容器镜像、Hugging Face cache、NGC/NIM cache、多个量化版本、训练 checkpoint 和数据集会快速吃满 1TB/4TB NVMe。磁盘接近满时，不只是“不能再下载”：Docker 写 layer、数据库 WAL、Jupyter 保存、apt/OTA 和日志都可能失败。

建议设容量水位：正常告警、停止新下载、紧急清理三个级别；具体阈值按业务和恢复空间定义。每天至少检查：

```bash
# 适用前提：只读。
df -hT
df -ih
docker system df
du -xhd1 /srv/dgx 2>/dev/null | sort -h
journalctl --disk-usage
```

inode 用尽在大量小文件数据集上可能先于字节容量。`du` 对大目录会产生 I/O，生产高峰要谨慎。

### 17.2 什么能删，什么必须备份

| 类别 | 可再生成性 | 建议 |
|---|---|---|
| Docker image/layer | 通常可重拉 | 保存 tag/digest；空间不足可按明确目标删除 |
| HF/NGC 模型 cache | 取决于上游与许可 | 记录 revision/哈希；关键模型可镜像到受控仓库 |
| 原始数据 | 常不可再得 | 多副本、不可变/对象锁按合规需求 |
| 清洗/切分数据 | 可由原始数据+代码再生 | 保存 manifest、代码和参数；昂贵时也备份 |
| 向量索引 | 原则上可重建 | 备份 schema/config；大索引可做快照缩短恢复 |
| 训练 checkpoint | 高价值、部分不可重建 | 高频增量、远端副本、定期恢复演练 |
| 最终模型/adapter | 高价值 | 版本仓库/对象存储、哈希、模型卡与许可 |
| 日志/评测 | 审计价值 | 按保留策略压缩/外送；避免无界增长 |
| secret | 可轮换但高敏 | 专用 secret manager；不进入普通备份明文 |

### 17.3 模型 cache 的正确共享

Hugging Face Hub 支持固定 revision 与统一 cache 环境变量。[S49] 多容器可挂同一个只读/读写 cache，但并发下载、不同 UID 和 NFS 锁语义要验证。最稳妥的是由一个受控下载作业完成模型同步与哈希，服务容器只读使用已批准目录。

模型供应记录包括：repository、revision commit、文件列表、每文件 SHA256、下载账号/许可、转换/量化链和安全扫描。只记录人类友好的模型名不足以防上游 tag 漂移。

### 17.4 外置/NAS 存储

数据集可放 NAS，但模型权重/随机小文件/实时 checkpoint 的性能取决于协议、带宽、延迟和缓存。先用代表性 I/O 模式测试，不只跑顺序吞吐。网络存储短暂中断时，训练是否 hang、checkpoint 是否部分写入、数据库是否损坏，都要验证。

关键 checkpoint 推荐“写临时文件/目录→fsync/完成标记→原子重命名”的应用级协议，并保留多个 generations。直接覆盖唯一 `latest` 文件容易在断电或网络错误时同时失去旧、新版本。

## 18. 备份与恢复：恢复镜像不是数据备份

### 18.1 四层恢复目标

1. **系统恢复**：NVIDIA/OEM recovery media 重装 DGX OS/固件；会擦除内置 SSD。[S09]
2. **配置恢复**：账户、SSH、公钥、网络、systemd/compose、容器清单、证书与策略。
3. **数据恢复**：项目、原始数据、checkpoint、模型产物、索引和应用数据库。
4. **服务恢复**：用固定镜像/模型/配置在干净系统重建并通过验收。

只有 U 盘恢复镜像而没有数据副本，恢复后得到的是空白可用主机；只有 `/home` 备份而没有容器/模型清单，恢复后也未必能重建服务。

### 18.2 备份分层建议

- 代码：Git 远端 + 本地工作树；未提交实验也应纳入临时备份。
- 小配置：加密配置仓库，但排除私钥/token；记录系统 package/firmware inventory。
- checkpoint/模型：对象存储/NAS 上的版本化目录，传输后校验。
- 数据集：按许可和隐私要求多副本；不可变原始层与可再生处理层分开。
- 应用数据库：使用数据库一致性快照/导出，不在运行中盲拷贝文件。
- 密钥：secret manager 自身的灾备机制；不要与普通项目 tar 打包。

### 18.3 社区可行的 restic 示例

DGX OS 没有把 restic 定义为 Spark 官方备份组件。以下是基于上游文档的社区参考实现，必须在隔离环境测试并由组织批准。[S54]

```bash
# 适用前提：已从可信源安装 ARM64 restic；远端仓库和凭据由 secret manager 提供；
# RESTIC_PASSWORD_FILE 权限严格，不写入 Git。
export RESTIC_REPOSITORY='<approved-repository>'
export RESTIC_PASSWORD_FILE='<protected-password-file>'

restic backup \
  /srv/dgx/projects \
  /srv/dgx/checkpoints \
  /srv/dgx/outputs \
  --exclude-caches \
  --tag dgx-spark

restic snapshots
restic check
```

恢复演练到新的空目录，绝不覆盖生产路径：

```bash
# 适用前提：目标目录为空且空间足够；SNAPSHOT_ID 已核对。
mkdir -p /srv/dgx/restore-test
restic restore <SNAPSHOT_ID> --target /srv/dgx/restore-test
```

然后验证文件哈希、权限、checkpoint 可加载、服务可用。`restic check` 证明仓库结构/数据可读的一部分，不证明应用语义恢复；必须做端到端演练。

### 18.4 更新前的最小备份包

每次 DGX OS/固件大更新前至少保存：

```bash
# 适用前提：只读采集；输出目录位于已备份位置，注意输出可能含主机名/IP/包信息。
mkdir -p /srv/dgx/outputs/pre-update-audit
dpkg-query -W -f='${binary:Package}\t${Version}\n' \
  > /srv/dgx/outputs/pre-update-audit/packages.tsv
docker image ls --digests \
  > /srv/dgx/outputs/pre-update-audit/docker-images.txt
systemctl --failed \
  > /srv/dgx/outputs/pre-update-audit/failed-units.txt
ip -brief address \
  > /srv/dgx/outputs/pre-update-audit/ip-addresses.txt
sudo netplan get \
  > /srv/dgx/outputs/pre-update-audit/netplan.yaml
nvidia-smi \
  > /srv/dgx/outputs/pre-update-audit/nvidia-smi.txt
```

此外完成 checkpoint/数据库一致性备份、准备正确型号恢复介质、记录 Release Notes、暂停作业并确认维护窗口。网络配置输出可能敏感，外送备份前按政策保护。

## 19. 系统更新、固件和变更管理

### 19.1 首选 Dashboard，不把 Spark 当普通 Ubuntu 随意滚动

NVIDIA 明确推荐使用 DGX Dashboard 完成系统更新，它集中管理安全补丁、系统、驱动、固件与状态，是最可靠且经过测试的路径。标准 Ubuntu 包管理能工作，但手工路径应只在高级用户或 Dashboard 不可用时采用。[S08]

手工官方顺序：

```bash
# 适用前提：Founders Edition；Dashboard 不可用或已有明确变更审批；
# 已完成备份、停止作业、稳定供电并准备恢复；执行会修改系统并重启。
sudo apt update
sudo apt dist-upgrade
sudo fwupdmgr refresh
sudo fwupdmgr upgrade
sudo reboot
```

不要把这段嵌入无人值守 cron 而不检查交互、磁盘、电源、固件和重启窗口。OEM/合作伙伴设备应遵循厂商更新流程，不能用 Founders Edition 指令覆盖 OEM 管理工具。[S02][S08]

### 19.2 更新环而非全员同时升级

两台或多台 Spark 可设置：实验/金丝雀 → 非关键开发 → 关键服务。每个环完成：

1. 更新前 inventory、备份和基准；
2. 读 Release Notes/Known Issues/PSIRT；
3. 更新并重启；
4. 验证 Dashboard、SSH、Docker GPU smoke、目标训练/推理、NCCL；
5. 观察至少一个代表性工作周期；
6. 再推进下一环。

不能把“双机只更新一台并继续 TP 服务”作为长期状态；驱动、NCCL、容器与固件异构会增加不可解释问题。金丝雀验证完成后，在维护窗口把一个 cluster 的节点统一到同一受支持基线。

### 19.3 更新后的验收

```bash
# 适用前提：重启完成；只读。
uptime
uname -a
cat /etc/os-release
systemctl --failed
journalctl -p err..alert -b --no-pager
nvidia-smi
nvcc --version
docker run --rm --gpus all \
  nvcr.io/nvidia/cuda:13.0.1-devel-ubuntu24.04 nvidia-smi
```

CUDA smoke 中的容器 tag 也要核对仍可用。随后用固定的小模型/小训练集跑黄金 smoke，比较输出、延迟和峰值内存。双机重跑 NCCL。只有这些通过，才恢复大作业。

### 19.4 容器更新与系统更新分开

主机 OTA、框架容器、模型 revision 和应用代码应是四个独立变更。一次只改变一个维度，才能归因。如果必须联动，保留旧服务定义和旧镜像（或确保仓库可取），新旧端点 A/B，数据格式向后兼容后再切流。

`latest` 会把容器变更隐式混进重启，破坏这个原则。固定 tag 仍可能被仓库重推时，用 digest 最稳。NGC 的支持/安全更新需要主动评估新 digest，而不是永久冻结。

### 19.5 Ubuntu unattended upgrades 的边界

Ubuntu 提供 unattended upgrades 通用机制。[S56] 在 Spark 上，安全团队可以评估是否用于普通 Ubuntu 安全包，但 NVIDIA driver、kernel、firmware 与整栈更新仍应走 Dashboard/经验证的维护流程。任何自动策略必须先在金丝雀验证，并避免在训练中途自动重启或替换驱动用户态。

## 20. 系统恢复、PXE 与企业供应

### 20.1 Founders Edition 恢复流程

官方恢复介质从 developer.nvidia.com 下载，为 `tar.gz`，使用内含的 Windows/Linux/macOS 制作脚本写入至少 16GB U 盘。制作 U 盘会擦除目标 U 盘；恢复 Spark 会彻底擦除内置 SSD。恢复时要断开其他外置存储，用直连 USB 键盘和显示器，恢复 UEFI 默认、确认 Secure Boot/Factory Keys，再从 USB Boot Override 启动。[S09]

这些步骤不能简化成一个 `dd` 命令，因为官方归档提供平台脚本，分区/固件流程可能变化。也不能使用企业 DGX ISO；OEM 设备的镜像由 OEM 提供。[S05][S09]

恢复前最后确认：

- 目标设备型号/序列与镜像匹配；
- 数据备份已经在另一系统验证可读；
- U 盘没有选错；
- 设备内置 SSD 确实允许擦除；
- 有稳定电源、本地显示器、USB 键盘；
- 记录网络/账户/服务重建资料；
- 恢复后不会自动接入含敏感流量的生产网，先隔离验收。

### 20.2 PXE 是企业参考，不是一键脚本

Spark UEFI 支持 PXE，官方文档描述 TFTP、HTTP、DHCP、AArch64 `grubnetaa64.efi.signed`、kernel/initrd 和安装器参数，但明确把企业服务器完整配置留给 IT。[S36] 保持 Secure Boot 时需注册 signed bootloader，否则禁用 Secure Boot会降低安全基线，必须有补偿控制和恢复计划。[S37]

PXE 网络必须隔离并认证/限制：错误 DHCP 可影响整个网段；TFTP 本身无强认证；HTTP 镜像应有哈希/签名校验；安装器/seed 中不能明文埋长期密码。生产 PXE 要纳入 DHCP 管理、变更审批、资产绑定和日志。

### 20.3 cloud-init 与隔离网

2026 年官方企业功能支持跳过自动 OOBE、USB/本地仓库、air-gapped 部署、BaseOS/FastOS 定制和 cloud-init。cloud-init 可设置主机名、账号/SSH key、网络、包、企业证书/代理和管理平台注册。[S02][S34][S35]

供应原则：

- seed/config 在版本控制中，但 secret 用一次性凭据或部署后领取。
- cloud-init 脚本幂等，失败可重跑/诊断；不能假设只执行一次就永不失败。
- 本地 APT/LVFS 镜像有同步、签名、保留与回滚策略。
- 首次启动可能安装包/固件并运行 `hook.sh`，官方要求保持 OEMDATA/网络介质可达且不能断电。[S35]
- 完成后采集 inventory JSON，与期望基线对比，不能只看“cloud-init status: done”。

### 20.4 Fleet inventory

企业生命周期文档提供 identity、OS build、硬件、固件、驱动、软件 inventory 工具和 bounded JSON 输出模式。[S34] 把它们接入 CMDB/资产平台时应保存原始输出、采集时间、工具版本和设备标识；不要仅把散落 shell 输出正则解析成不可审计字段。

基线漂移至少覆盖：DGX OS build、kernel、driver、firmware set、关键 package hash/count、Secure Boot/Wi-Fi/蓝牙策略、容器服务和模型版本。漂移不等于自动修复；先判断是批准变更还是异常。

## 21. 安全基线：本地 AI 也不是天然私有

### 21.1 威胁面

“模型在桌面本地”只减少把 prompt 发送到云端的需要，不自动解决：

- SSH、Dashboard、Jupyter、Open WebUI、vLLM/NIM API 的网络暴露；
- NGC/Hugging Face/GitHub 下载的供应链；
- 模型文件中的自定义代码、pickle/远程代码执行风险；
- notebook、shell history、Docker env、AI Workbench runtime 中的 token；
- 恶意 RAG 文档 prompt injection；
- 多用户共享统一内存/磁盘和 docker group root 权限；
- 设备被盗、外置备份泄露、恢复介质滥用；
- AI agent 被授予 shell、Git、浏览器或消息系统权限。

### 21.2 身份与最小权限

每个用户独立 Linux 账户和 SSH key，不共享管理员密码。需要 Docker 的用户要理解 root 等价风险；共享主机优先通过受控作业/服务接口使用 GPU。`sudo`、模型目录、数据集、checkpoint 和 secret 按组授权，定期审计 inactive key/account。

不要在 `/srv/dgx` 顶层 `chmod -R 777` 解决权限。为每项目建立 group、setgid 目录或 ACL，数据集只读、输出可写、模型发布目录由 CI/管理员写。容器 UID/GID 与主机权限在开发前设计，避免最后靠 root 运行所有服务。

### 21.3 服务暴露

默认绑定 `127.0.0.1`，经 NVIDIA Sync/SSH tunnel 访问。需要团队共享时放在受控 VLAN/反向代理之后，提供 TLS、身份认证、请求大小限制、速率限制、超时和审计。模型引擎端点不要直接公网暴露。

检查监听：

```bash
# 适用前提：只读。
ss -lntup
docker ps --format 'table {{.Names}}\t{{.Ports}}\t{{.Image}}'
```

`0.0.0.0:8000` 表示所有 IPv4 接口可达（仍受防火墙影响），不是“只在本机”。容器 `-p 8000:8000` 默认可能绑定所有接口；使用 `-p 127.0.0.1:8000:8000` 更保守。

### 21.4 Secret 管理

禁止：把 token 写入 Git、Dockerfile、notebook、模型卡、公开 issue；命令行 `-p`；把完整环境输出上传支持论坛。推荐：系统 keyring/企业 secret manager、短期/最小 scope token、运行时 stdin/受限文件注入、定期轮换。

AI Workbench 第三方凭据由 keyring 管理，但项目 secret 值可能在 context runtime 目录未加密保存。[S43] 因而 context 磁盘权限和加密仍重要。项目删除后检查 secret 清理，主机备份策略不要无意把 runtime secret 扩散到长期归档。

### 21.5 Secure Boot、TPM 和无线

Secure Boot 默认启用，只有 Enabled、Platform Key enrolled、User mode 三者满足才真正 active。[S37] 可检查：

```bash
# 适用前提：只读；mokutil 已安装。
sudo mokutil --sb-state
```

某些 field diagnostics 或自定义/PXE 流程要求临时禁用 Secure Boot；完成后按官方步骤重新启用并验证，不能让临时例外永久存在。[S36][S39] 2026 更新允许在 UEFI 禁用 Wi-Fi/蓝牙，适合高安全环境；禁用前确认管理网有线可用。[S02]

TPM/自加密盘是否真正启用、密钥托管和恢复流程要看具体型号/企业策略；“硬件支持 SED/TPM”不等于数据已经按组织标准加密。必须用实际配置和恢复密钥验证。

### 21.6 容器供应链

- 只从 NGC、项目官方 registry 或内部镜像仓库拉取。
- 固定 digest，扫描 CVE，保存 SBOM/许可；定期重建，不把旧镜像永久留作“稳定”。
- 不运行未知 compose 的 `privileged`、host network、host PID、Docker socket、任意 host path。
- 模型仓库若要求 `trust_remote_code=True`，意味着运行仓库代码；固定 revision、审查代码、隔离网络/文件权限。
- custom ComfyUI node、Jupyter extension、VS Code extension、agent skill 都是代码，执行前同样审查。

订阅 NVIDIA PSIRT 并把设备/容器/依赖映射到公告。[S59] 一个 CVE 是否适用要看实际版本、编译选项和暴露路径，不能只按扫描器分数一键删生产镜像。

### 21.7 RAG 和 Agent 安全

RAG 文档、网页、邮件中的指令不应覆盖系统政策。工具调用前做 allowlist、参数 schema、路径限制、域名/网络限制、人工批准（高风险动作）和输出审计。代理容器若能读 Docker socket或用户 SSH key，所谓“沙箱”就可能被绕过。

本地 NemoClaw/OpenShell 等官方示例体现了 sandbox/policy 思路，但具体权限仍需审查。[S27] 不要让“由 NVIDIA 提供 playbook”替代业务数据分类、模型输出治理和人的最终授权。

## 22. 监控、日志与可观测性

### 22.1 四类信号

1. **平台健康**：温度、电源、kernel/driver 错误、磁盘、网络链路、failed systemd units。
2. **统一内存**：`MemAvailable`、swap、page cache、进程 RSS/PSS、容器占用、OOM log；不能只看 nvidia-smi。
3. **GPU/工作负载**：utilization、功耗/时钟（设备支持字段）、kernel timeline、tokens/s、batch、queue、错误。
4. **业务**：请求率、TTFT、p50/p95/p99、生成长度、失败/超时、质量评测、检索 recall、用户配额。

### 22.2 低成本诊断快照

```bash
# 适用前提：只读；建议在故障当时保存时间戳输出，注意可能包含敏感 IP/进程参数。
date --iso-8601=seconds
uptime
free -h
cat /proc/meminfo
swapon --show
df -hT
df -ih
nvidia-smi
ps -eo pid,ppid,user,%cpu,%mem,rss,stat,etime,cmd --sort=-rss | head -40
docker stats --no-stream
systemctl --failed
journalctl -k -p warning..alert -b --no-pager | tail -200
```

进程命令行可能含 token，分享前脱敏。`docker stats` 的内存含义与 cgroup/host 视角不同；它是证据之一，不是 UMA 真相的唯一指标。

### 22.3 Dashboard、Nsight 与应用指标

Dashboard 适合日常系统视图与更新。[S04] 当“GPU 利用率不高”时，Nsight Systems 看 CPU/GPU/IO 时间线，判断数据加载、同步、kernel launch 或通信空洞；Nsight Compute 深入具体 CUDA kernel 的访存、occupancy 和指令指标。[S38] 不应一看到低 utilization 就增加 batch；瓶颈可能是 tokenizer、网络或串行 Python。

应用端应暴露健康、ready 与 metrics：

- **liveness**：进程活着；
- **readiness**：模型已加载且能接请求；
- **deep smoke**：周期性小推理，证明生成链路；
- **metrics**：队列、TTFT、tokens、cache、OOM/rejection。

健康检查不能用大 prompt 自己压垮服务，也不能只测 TCP 端口。重启策略应有 backoff，避免 OOM 后无限快速重启和重复下载模型。

### 22.4 日志与隐私

模型服务日志可能包含 prompt、文件名、tokenizer 输入、用户 ID 和 API key。默认不记录正文或做可配置脱敏；需要调试时短期提高日志级别，有过期时间。Docker JSON log 若不限制会填满磁盘，设置 rotation 或使用 journald/集中日志。

保存故障 bundle 时包括版本、时间、命令、日志窗口、模型/容器标识和复现步骤，但删除 secret、私人 prompt、客户数据。支持工单所需 Field Diagnostic 日志按 NVIDIA 指引采集。[S39]

## 23. 故障诊断手册

### 23.1 总方法：症状—层—最小复现—变更

先写下：最后正常时间、第一次失败时间、期间变更、精确命令/错误、是否可复现、影响范围。然后按第 1.2 节从下层到上层。不要同时升级包、清 cache、改网络和换模型；那会让根因消失在变更噪声中。

### 23.2 Docker 看不到 GPU

```bash
# 适用前提：只读/低风险诊断。
nvidia-smi
nvidia-ctk --version
docker info
cat /etc/docker/daemon.json 2>/dev/null || true
ls -l /dev/nvidia* 2>/dev/null || true
docker run --rm --gpus all \
  nvcr.io/nvidia/cuda:13.0.1-devel-ubuntu24.04 nvidia-smi
```

判断：主机 `nvidia-smi` 失败→先主机驱动/系统；主机成功但最小容器失败→Container Toolkit/Docker/权限；最小容器成功而框架失败→目标镜像/依赖。官方允许检查 `nvidia-ctk`、daemon 配置并重启 Docker：[S06]

```bash
# 适用前提：已确认没有不能中断的容器；会停止/重启 Docker 管理的服务。
sudo systemctl restart docker
```

不要在主机成功/容器失败时先安装另一个 GPU driver。

### 23.3 镜像拉取失败

检查 DNS/TLS/代理、磁盘、NGC 登录、entitlement、tag 和架构。`curl -I` 只能证明 HTTP 路径的一部分；私有容器还需鉴权。

```bash
# 适用前提：只读；不打印凭据。
getent hosts nvcr.io
df -h /
docker buildx imagetools inspect <IMAGE:TAG>
docker pull <IMAGE:TAG>
```

`manifest unknown` 通常是 tag 错/不存在；`no matching manifest` 是架构；401/403 是凭据或授权；certificate error 要检查企业 TLS intercept/CA，不要用 `--insecure` 永久绕过。

### 23.4 Hugging Face 下载/模型加载失败

依次确认模型 handle、gated license、token scope、revision、磁盘、cache 权限、网络和文件完整性。容器以 root 下载导致主机用户无法管理 cache 时，调整专用 cache 属主，而不是对整个 home `chmod 777`。

```bash
# 适用前提：在目标容器/环境；HF_TOKEN 已安全注入。
hf auth whoami
hf download <ORG/MODEL> --revision <REVISION> --dry-run
```

`--dry-run` 是否可用以当前 CLI 帮助为准；不支持就查看 `hf download --help`，不要盲试旧 `huggingface-cli` 语法。[S49]

### 23.5 OOM 与 UMA 内存异常

先收集：

```bash
# 适用前提：只读；在 OOM 后尽快执行。
free -h
grep -E 'MemAvailable|SwapFree|Cached|SReclaimable|HugePages' /proc/meminfo
ps -eo pid,user,rss,vsz,stat,etime,cmd --sort=-rss | head -50
docker stats --no-stream
journalctl -k -b --no-pager | grep -Ei 'oom|out of memory|killed process' | tail -100
nvidia-smi
```

区别：CUDA allocator OOM、Linux OOM killer、引擎主动内存预算拒绝、容器 cgroup limit、磁盘/cache 错误。减少 context/并发/batch、停止重复模型、清理遗留进程；只在官方说明的调试场景清 page cache。[S10] 若 swap 大量抖动，即使进程未死，延迟可能不可用；“能靠 swap 完成”应标实验，不是容量成功。

### 23.6 服务启动但请求失败

检查 ready 而不是端口：模型是否加载完成、model 名是否匹配、chat template/parser 是否匹配、请求 context 是否超限、API endpoint 是否实现、代理 timeout/body limit。保存服务端 error 与客户端 HTTP status/body。

```bash
# 适用前提：本地服务端口按实际替换。
curl -v --max-time 10 http://127.0.0.1:<PORT>/health
curl -sS http://127.0.0.1:<PORT>/v1/models
docker logs --since 10m <CONTAINER> | tail -300
```

OpenAI compatible 并不保证所有字段/endpoint/错误码完全一致；客户端应按实际引擎版本测试。

### 23.7 性能低

先建立可复现输入，分解 TTFT 与 decode。观察 CPU/tokenizer、I/O、GPU、温度、并发、KV cache、量化 kernel、是否意外 CPU fallback、网络 collective。检查电源适配器；官方已知问题说明非原装/不合适电源可能降性能或关机。[S10]

不要用一次 `time curl` 下结论。至少 warm-up、重复、报告方差，并确认生成 token 数相同。用 Nsight 之前先用应用日志定位阶段，避免采集巨大且难解释的 trace。

### 23.8 双机 collective hang

两端并行采集：进程、NCCL debug、接口、路由、SSH、版本、容器。确定是否一个 rank 已 OOM/崩溃，其他 rank 只是等待。绑定变量必须指真实 Up 接口；管理 IP 与 CX-7 IP 不混用。

```bash
# 适用前提：只读；两端执行。
ibdev2netdev
ip -brief address
ip route
nvidia-smi
docker ps
```

用官方 nccl-tests 重现；若基线也失败，问题在框架以下。若基线通过、目标作业失败，再检查 framework/world size/model shard。

### 23.9 磁盘满

先停止会继续写的作业；找大户；确认哪些是 cache。不要直接 `docker system prune -a --volumes`，它可能删除未运行容器依赖的镜像和卷。

```bash
# 适用前提：只读盘点。
df -hT
df -ih
docker system df -v
du -xhd1 /var/lib/docker 2>/dev/null | sort -h
du -xhd2 /srv/dgx 2>/dev/null | sort -h | tail -40
```

逐个删除已确认可重建的镜像/cache；重要 volume 先备份。清理后检查 Docker、数据库和 checkpoint 完整性。

### 23.10 Field Diagnostics 与 RMA

当怀疑硬件失败或支持要求时，用 NVIDIA Field Diagnostic。官方包为 ARM64 deb，核心依赖含 `stress-ng`、`fio`、`memtester`；CX-7 stress 还需额外 DOCA OFED/MFT。运行前需禁用 Secure Boot、切到 TTY，约 30 分钟；中断后需 power cycle，再次运行；完成后重新启用 Secure Boot。[S39]

这是一项影响服务的维护操作，不在生产负载中并行跑。按官方当前页面安装/执行，不在本章复制可能更新的完整包仓库命令。保存 PASS/FAIL、spec JSON、日志和设备版本供工单。

## 24. 性能工程：先找瓶颈，再使用 Blackwell 特性

### 24.1 基准分层

- 微基准：CPU 内存、NVMe、单 CUDA kernel、NCCL collective；用于隔离平台。
- 框架基准：GEMM/attention、模型 forward、训练 step；用于算法/库。
- 服务基准：TTFT、TPS、并发、稳定性；用于引擎。
- 业务基准：RAG 质量、工具调用成功、视频吞吐；用于真实价值。

不能用 NCCL 带宽推导端到端 LLM 吞吐，也不能用模型 tokens/s 证明 RAG 质量。每层有不同答案。

### 24.2 CPU 与数据管线

Spark 有 P/E 混合核与两个 cluster。Porting Guide 建议 profile、微基准、向量化、对 OpenMP 尝试 dynamic/guided scheduling、关注 64-byte cache line 和跨 cluster 写竞争。[S32] 实际 Python 训练更多由 C++/CUDA 库决定，但 tokenizer、数据解析、压缩、视频 decode 和 DataLoader 仍可能占 CPU。

调优 worker affinity/数量前记录基线；不要把所有 worker 强绑 P core 导致系统/服务饥饿。数据预处理可离线完成，避免每 epoch 重复昂贵 tokenization。编译 CPU extension 时 `-march=native` 适合本机，分发包要保守。

### 24.3 UMA 专属策略

- 减少不必要的 CPU/GPU显式复制，但不要假设所有框架自动零拷贝。
- 限制多个模型/服务同时常驻，避免总容量与页缓存争用。
- 观察 swap；页面可回收不等于回收没有延迟。
- 数据缓存、pinned memory、KV cache 和模型权重做统一预算。
- 对内存报告使用 `/proc/meminfo` + 进程 + 引擎日志的复合视图。[S10][S32]

### 24.4 精度与量化

BF16/FP16、FP8、NVFP4、INT4/AWQ/GPTQ/GGUF Q4 等不是同一种“4 bit”。每种有不同权重格式、scale、校准、kernel、KV cache 和质量特征。选择顺序：目标模型官方/模型卡支持 → Spark 引擎支持 → 质量评测 → 性能与容量。

NVFP4 是 Blackwell 重要能力，Spark playbook有量化与模型配方。[S27] 但不能把任意权重文件改扩展名或只传 `dtype=fp4`。量化是转换过程，需模型/校准数据、Model Optimizer/引擎版本和产物验证。

### 24.5 上下文、并发与 KV cache

长上下文消耗通常随 token 数、并发和模型层/头增长。服务容量应以“目标输入分布”而非模型最大上下文规划。先选择业务 p95 context，再确定最大；超长请求可在网关拒绝/排队/路由到专用实例。

吞吐与 TTFT 存在权衡：更大 batch提高总体 tokens/s，却可能增加单请求等待。报告平均值会掩盖尾延迟。对交互助手、批量离线、agent 和 RAG 分别设服务池更合理。

### 24.6 多机并行选择

- tensor parallel：层内矩阵切分，频繁 collective，适合高速 CX-7。
- pipeline parallel：层按 stage 切分，减少部分通信但有 pipeline bubble/调度复杂。
- data parallel：复制模型、不同 batch，提升吞吐但不解决单模型容量。
- FSDP/ZeRO 类：训练状态分片，降低单 rank 常驻，增加 all-gather/reduce-scatter。

选择由模型容量、网络、训练/推理和框架支持决定；“双机”不自动指定 TP=2。官方 Spark vLLM/TensorRT-LLM 示例明确使用 TP，两机 PyTorch配方涉及 FSDP/Swarm。[S14][S15][S16]

## 25. 从实验到长期服务的工程化模板

### 25.1 四个环境

1. **探索**：Jupyter/临时容器，允许快变，但数据和 secret 有边界。
2. **可复现**：固定镜像/模型/code/data，命令脚本化，有 smoke。
3. **预生产**：与生产网络/入口/监控/备份相同，小流量压力与恢复演练。
4. **生产**：变更审批、金丝雀、SLO、on-call、容量与安全治理。

不要从 notebook 直接跨到开机自启的公网服务。每一阶段的产物是下一阶段输入。

### 25.2 项目仓库建议

```text
project/
├── README.md
├── Containerfile
├── compose.yaml
├── requirements.lock
├── .project/spec.yaml          # 若使用 AI Workbench
├── configs/
│   ├── model.yaml
│   └── service.yaml
├── scripts/
│   ├── preflight.sh
│   ├── run-dev.sh
│   ├── run-service.sh
│   ├── smoke.sh
│   └── backup.sh
├── src/
├── tests/
├── evals/
├── manifests/
│   ├── model-files.sha256
│   └── data-manifest.json
└── docs/
    ├── runbook.md
    ├── security.md
    └── recovery.md
```

不纳入 Git：token、私钥、原始敏感数据、模型大文件、cache、checkpoint、运行日志。用 `.gitignore` 只是最后防线，secret scan 和 pre-commit 更可靠。

### 25.3 preflight

```bash
#!/usr/bin/env bash
# 适用前提：示意；用于目标服务启动前只读检查，按项目补充。
set -euo pipefail

test "$(uname -m)" = aarch64
nvidia-smi >/dev/null
docker info >/dev/null
test -d /srv/dgx/models
test -d /srv/dgx/logs
df -Pk /srv/dgx | awk 'NR==2 {if ($4 < 104857600) exit 1}'
: "${IMAGE:?IMAGE not set}"
docker image inspect "$IMAGE" >/dev/null
docker image inspect "$IMAGE" --format '{{.Architecture}}' | grep -qx arm64
```

示例要求至少约 100 GiB 可用块（`104857600 KiB`），只是占位策略，不是通用 Spark 要求。[S60] 项目应根据模型下载、转换峰值和恢复空间设置，并把失败信息写得明确。

### 25.4 smoke

一个 LLM service smoke 至少：health、models、确定性小请求、JSON schema、最大允许请求边界、无效 auth、重启后再次请求。训练 smoke：一个 batch forward/backward、loss 有限、checkpoint 保存/加载、恢复 step。RAG smoke：已知文档答案、有引用、无答案拒答、租户 ACL。

smoke 应快到每次变更都能执行，却足够覆盖真实模型，而不是只 import。把输出与允许容差版本化。

### 25.5 服务 SLO 与容量

定义：可用性、成功率、TTFT p95、端到端 p95、最大 input/output、并发、质量门槛、数据新鲜度。容量计划以压力测试找到饱和点，然后把生产上限设在安全区，而不是用理论峰值接单。

发生内存压力时优雅拒绝/排队比 Linux OOM kill 更好。入口限制请求体和 token；服务有最大 queue 和 timeout；客户端处理 429/503 重试并带 jitter，避免重启后的惊群。

### 25.6 开机自启

优先使用明确的 compose/systemd，设置依赖网络、挂载、restart backoff 和健康。不要在个人 `.bashrc`、Jupyter cell 或 `tmux` 历史里藏生产启动命令。systemd unit 中不写 secret 明文；EnvironmentFile 也要严格权限，敏感环境可用组织 secret 注入。

### 25.7 变更记录

```text
变更 ID / 时间 / 负责人：
目标与风险：
主机基线：DGX OS / driver / firmware
旧 → 新：image digest / model revision / code commit / config
备份与恢复点：
验证：preflight / smoke / load / quality / NCCL
回滚触发条件：
实际结果与异常：
```

## 26. 角色化决策指南

### 26.1 个人开发者

推荐：Dashboard/Jupyter 快速验证；固定 NGC 容器做正式实验；Ollama/Open WebUI 或 llama.cpp 做本地助手；SSH tunnel；代码 Git、checkpoint 远端备份。避免主机全局 Python 污染和一口气下载多个大模型。

### 26.2 小团队共享 Spark

推荐：每人账户、项目目录/组权限、服务端点由管理员发布、模型白名单/缓存、固定镜像、统一监控和备份。docker group 只给受信管理员。AI Workbench 可改善项目交接，但 secret/runtime 目录仍审计。

### 26.3 企业/隔离网

推荐：cloud-init/PXE/OEMDATA、内部 APT/LVFS/NGC/HF 镜像、CMDB inventory、Secure Boot/无线策略、PSIRT、集中日志、secret manager、金丝雀更新和恢复演练。[S34][S35] 镜像/模型进隔离网前完成许可、签名/哈希、恶意代码与 SBOM 审核。

### 26.4 研究者做微调

先用 PyTorch/NeMo 官方 recipe 建基线；LoRA 优先，全量/QLoRA按任务；保存数据 manifest、seed、container digest、checkpoint state 与评测。目标不是“loss 下降”而是独立验证集/业务任务改善且无灾难性退化。

### 26.5 推理平台工程师

先列模型/精度/上下文/并发/SLO，再在 NIM、TensorRT-LLM、vLLM、llama.cpp 中做公平 A/B。单机稳定后才双机；生产不采用官方已明确余量不足的极限示例。入口认证、限流、指标和滚动/回滚与引擎同等重要。

## 27. 其他框架、数据科学与编排生态

### 27.1 JAX

NVIDIA 官方 Spark playbook 提供了 JAX 容器构建、ARM64/GPU 检查、marimo 教程与 NumPy/JAX 性能对照。[S25] 这是一条“官方配方”路径。它适合函数变换、XLA 编译、科学计算与研究代码，但 Python 包生态仍需逐个核对 ARM64 wheel。

JAX 首次执行常包含编译时间，因此基准必须分开记录 compile 与 steady-state。异步派发会让普通 Python 计时低估真实时间，应在测量点阻塞到结果就绪；具体使用当前 JAX 官方 API。缓存编译产物时注意代码、shape、dtype 和版本变化，不把缓存命中与算法提速混淆。

进入官方配方环境后，最低验证思路：

```python
# 适用前提：在 S25 构建/启动的 JAX GPU 容器或其等价已验证环境中执行。
import jax
import jax.numpy as jnp

print(jax.__version__)
print(jax.devices())
x = jnp.ones((4096, 4096), dtype=jnp.float32)
y = (x @ x).block_until_ready()
print(y[0, 0])
```

只有 `jax.devices()` 看到 GPU 且计算完成，才算基础通过。若它只看到 CPU，先检查配方镜像/安装，而不是随意组合 `jax` 与某个旧 `jaxlib` wheel。

### 27.2 RAPIDS 与数据科学

Porting support matrix 把 RAPIDS 25.10 列为支持，软件栈页面也列出 cuDF、cuML、cuGraph、XGBoost 与 Spark RAPIDS。[S29][S30] 这说明 GB10 不只服务生成式 AI。但具体库/算法、dtype、数据规模和容器 tag 仍以 NGC release notes 为准。

UMA 对数据科学有吸引力：较大的表和模型不需要在独立 CPU RAM/VRAM 间完整复制；同时，pandas/Arrow、cuDF、文件 cache 和 GPU 工作区都占同一池。把整份数据同时保留 pandas 与 cuDF 两份，可能比离散 GPU 更早触发系统压力。应尽早删除中间副本、分批读、使用列裁剪与合适格式。

### 27.3 TensorFlow、Transformers 与“上游能跑”

Porting Guide 用“Blackwell-optimized frameworks from NVIDIA”描述深度学习框架，最新实现通过 NGC 获取。[S30] 对 TensorFlow 或任意 Transformers 组合，不应凭通用 Linux 教程给一个主机 `pip install` 命令。先查 NGC ARM64 容器与 release notes；没有 Spark 明确资料时标成社区可行，执行 import、算子、数值与性能测试。

Transformers 只是模型 API 层，底下还依赖 PyTorch、tokenizers、safetensors、accelerate、bitsandbytes/量化库和自定义代码。一个包有 aarch64 wheel不代表整条依赖链都支持。

### 27.4 Kubernetes、Slurm、Docker Swarm

官方 Spark stacking 页面说明经验证后可扩展 Slurm、Kubernetes、Docker/Singularity，软件栈规格也提到 Kubernetes 单机/stacked 支持。[S11][S30] 这是一种能力方向，不是说本机已经配置好生产集群。

- **Docker Swarm**：PyTorch 双机官方配方使用，部署简单，但需要修改 daemon GPU resource advertising，并管理 swarm token/state。[S16]
- **Kubernetes**：适合多服务、调度和声明式运维；单/双节点控制面的复杂度、GPU device plugin、持久卷、网络和升级成本可能超过收益。
- **Slurm**：适合作业队列、配额与批处理；需要节点 daemon、账户/目录、作业隔离、GRES/容器集成。
- **Ray**：vLLM 双机配方使用，适合 Python/推理分布式，但 Ray dashboard/端口、head 生命周期和 object store 内存要管理。[S14]

选择编排器前问：有多少节点/用户/服务？是长期 API 还是批作业？谁维护控制面？故障时是否能在两小时内恢复？如果答案是单用户单机，一份清晰的 compose/systemd 往往更可靠。

### 27.5 Singularity/Apptainer

官方 stacking 页面只把 Singularity 列为可扩展执行方式之一。[S11] 它在 HPC 中有价值，但本章未找到 Spark 专属端到端配方，因此状态是“官方提及、需实机/组织环境验证”，不能宣称开箱即用。需要检查 ARM64 SIF、NVIDIA GPU passthrough、bind mount、NCCL 与 Slurm 集成。

### 27.6 明确不支持/暂不支持的组件

访问时 S29 把 cuCIM、CV-CUDA、HPC SDK、DOCA、Nsight Aftermath SDK、Nsight Cloud、Nsight Graphics、Nsight DL Designer、Nsight Perf SDK、Nsight Tools JupyterLab Extension、Streamline 等若干项目列为 No，其中部分名称可能与其他页面的概览/计划描述不同。遇到这种矛盾时，以最新专门 support matrix 和目标组件 release notes 为准，不用概览页推翻具体矩阵。

特别是 ConnectX-7 存在，不等于通用 DOCA SDK 在 Spark support matrix 为 Yes；Field Diagnostics 的 CX7Stress 前提需要特定 DOCA OFED/MFT，也不等于用户应用可把任意 DOCA 工作流视为官方支持。[S29][S39]

## 28. 五条端到端参考工作流

### 28.1 工作流 A：开箱后 60 分钟完成小模型推理

**目标**：不污染主机全局 Python，建立可重复的 vLLM smoke。

1. 完成 OOBE，等待全部更新/重启结束。[S03]
2. 采集系统/网络/存储/driver inventory。
3. 运行官方 CUDA 容器 smoke。[S06]
4. 从 NGC Catalog 和 S14 选择明确 Spark/arm64 的 vLLM tag；从模型卡选择体积明显有余量的非 gated 或已授权小模型。
5. 创建 `/srv/dgx/hf-cache` 与项目日志目录，确认权限和磁盘。
6. 以 `127.0.0.1:8000` 启动，注入 HF token，等待 `/health`。
7. 发送一个固定请求，保存响应、容器 digest、模型 revision 和时延。
8. 停止容器再启动，确认缓存命中和响应恢复。

成功标准不是“生成了一句话”，而是底层 smoke、固定环境、健康检查、重启和记录都通过。失败时按第 23 节定位。

### 28.2 工作流 B：一小时 LoRA 教学性微调

**目标**：验证数据→训练→checkpoint→恢复，而非获得最佳模型。

1. 选择 S16 PyTorch 或 S17 NeMo 当前官方容器；固定 digest。
2. 先执行 torch CUDA 矩阵 smoke。
3. 用小数据子集和 8B 级 LoRA recipe，batch 小、step 少，显式 output_dir。
4. 记录模型许可/revision、数据 manifest、seed 和超参数。
5. 保存 checkpoint；停止容器；新容器挂同一目录恢复。
6. 对基础模型与 adapter 在固定 eval prompts 上比较，确认 adapter 真正加载。
7. 备份 checkpoint 与运行记录。

若只看到 loss 输出但没有 checkpoint/恢复，这只构成计算演示，尚不构成完整训练工作流。

### 28.3 工作流 C：完全本地 RAG 原型

**目标**：文档不离开设备，答案带可验证引用。

1. 选 llama.cpp/Ollama/vLLM/NIM 中一个本地生成服务；仅监听 localhost。
2. 选有 ARM64/GB10 支持的本地 embedding，记录维度/revision；无明确支持则标社区可行并做 GPU/CPU基准。
3. 将一小批无敏感文档放进只读 raw 目录，保存 SHA256 与来源/许可。
4. 解析、chunk、embedding、index 每步输出 manifest。
5. 用 20–100 个带证据的问题做评测，包括无答案、跨文档、恶意指令和 ACL。
6. 应用 UI 通过 SSH 隧道访问，vector store 不对外监听。
7. 备份原文、索引配置、应用数据库；验证重建索引。

如果使用 AI Workbench 的官方 RAG 项目，先梳理其中外部 API key；“在 Spark 上运行应用”不保证数据完全不出网。[S18]

### 28.4 工作流 D：多模态图像生成/微调

**目标**：用官方 TensorRT/FLUX/SDXL 或 VLM 配方，产出可复核结果。

1. 从 S19/S27 选择与任务对应 playbook，固定仓库 SHA 和镜像。
2. 检查模型许可、HF token、磁盘和输出目录；不要把下载写容器 layer。
3. 单张/低分辨率 smoke，记录 seed/steps/dtype。
4. 验证图像可解码、尺寸正确、无 NaN/全黑；再上业务分辨率。
5. 微调时用少量数据验证 LoRA checkpoint 保存/加载；监控视频/图像缓存挤占 UMA。
6. 停止 UI/kernel，检查残留进程；备份 LoRA、workflow JSON 与评测样例。

### 28.5 工作流 E：两机 70B vLLM 服务

**目标**：按官方双机配方用 TP=2，不追求 405B 极限。

1. 两台统一 DGX OS/driver/容器，分别单机 CUDA/vLLM smoke。
2. 相同用户名，正确 QSFP 线缆；`ibdev2netdev` 找 Up 接口。
3. 配置独立 CX-7 IP，保留管理网；双向 SSH。
4. 跑 S24 NCCL test，保存带宽/日志。
5. 两端同一 vLLM image digest、同一 `run_cluster.sh` 固定提交；挂模型 cache。
6. head/worker 各在 tmux/systemd，所有通信变量绑定 CX-7；`ray status` 两节点。
7. 下载/校验 70B 模型，head 用 TP=2、低 context、低并发启动。
8. health、固定请求、两端 GPU/内存/日志；逐级增加 context/并发。
9. 杀一个 worker 做故障行为测试，确认服务失败可观测且恢复过程明确。
10. 备份配置和结果，设置入口认证/限流后才能进入团队服务。

## 29. 模型格式、转换与许可治理

### 29.1 常见格式

- **safetensors/Hugging Face checkpoint**：训练与 Transformers/vLLM 常见；仍需 config、tokenizer、custom code。
- **TensorRT-LLM engine/checkpoint**：与引擎构建版本、目标架构和参数耦合，是派生产物。
- **GGUF**：llama.cpp/Ollama 生态常见，包含量化与 metadata；多模态可能额外 mmproj。
- **LoRA adapter**：依赖准确的 base model revision、target modules 和加载配置；单独文件没有 base 就不完整。
- **NIM cache/profile**：由对应 NIM 版本管理，不应手工猜目录结构。

转换链必须可追溯：

```text
源模型 repo@commit + license
  → 下载文件 SHA256
  → 转换工具 repo@commit / container digest
  → 转换参数、dtype、calibration data manifest
  → 产物文件 SHA256
  → 正确性/质量/性能评测
```

### 29.2 模型不是普通依赖包

模型可能有 gated license、商用限制、使用政策、地域/行业约束。Hugging Face token 能下载不等于公司有权用于目标业务。保存接受许可的主体、时间、版本和法务判断；公开 GitHub 仓库不要提交受限权重。

模型 repository 还可能含 `modeling_*.py` 自定义代码。启用 `trust_remote_code` 前固定 revision、审查并在最小权限容器运行。safetensors 降低 pickle 类风险，但自定义代码、tokenizer 和转换工具仍是供应链。

### 29.3 adapter 合并与量化顺序

“先合并 LoRA 再量化”与“量化 base 后运行时叠 adapter”可能产生不同支持和质量。按目标引擎官方流程操作，保存未合并 adapter 和原始 base 引用，避免只有不可逆低精度产物。合并后用固定 eval 比较：base、base+adapter、merged、高低精度。

## 30. 日常运维节奏

### 30.1 每日/每次作业

- 看 Dashboard/告警、失败服务、磁盘与备份作业。
- 训练前 preflight：空间、模型/数据、容器 digest、无冲突服务。
- 训练后确认 checkpoint、日志、指标、退出 kernel/container。
- 服务查看错误率、TTFT/尾延迟、队列、OOM 与 cache 水位。

### 30.2 每周

- 读 DGX Spark Release Notes、Known Issues、NGC 目标容器和 PSIRT。
- 审查磁盘大户、旧 checkpoint/cache；按策略清理明确目标。
- 验证备份作业和抽样文件哈希。
- 复查公网/网段监听与新 Docker 容器。
- 轮换/审计短期 token，检查 secret scan。

### 30.3 每月/季度

- 在非生产目录做完整恢复演练；至少加载一个 checkpoint、启动一个服务。
- 金丝雀更新主机/固件/核心容器，重跑性能与 NCCL 基线。
- 审计用户、SSH key、sudo/docker group、模型许可与数据保留。
- 清理 EOL 镜像和失效模型，但保留可审计 manifest。
- 对长期服务做故障注入：进程退出、磁盘水位、网络断开、worker 丢失。

### 30.4 发生重大变更时

新 DGX OS、driver、CUDA 大版本、推理引擎大版本、模型架构/量化、两机拓扑或数据库 schema 都算重大变更。必须新建变更记录、备份、金丝雀、质量/性能/恢复测试，不能按普通 pip patch 处理。

## 31. 常见误区逐条纠正

### 31.1 “128 GB 就是 128 GB GPU 专用显存”

错误。它是统一内存；OS、CPU、GPU、页缓存和显示等共享。[S10][S32]

### 31.2 “nvidia-smi 看不到 Memory-Usage，机器坏了”

错误。iGPU 出现 `Memory-Usage: Not Supported` 是官方已知预期行为；结合进程、`/proc/meminfo` 与应用日志判断。[S10]

### 31.3 “容器里带 CUDA，所以主机 driver 随便”

错误。容器依赖主机内核驱动接口，用户态和驱动要符合兼容模型。[S45]

### 31.4 “Ubuntu ARM64 能安装就等于 NVIDIA 支持”

错误。必须看 Spark support matrix/playbook/profile；未列出或 No 最多是社区/实验。[S29]

### 31.5 “latest 最方便，也最安全”

错误。它破坏可复现与变更控制；固定 tag/digest，再主动评估更新。

### 31.6 “把用户加 docker group只是方便”

不完整。Docker 官方认为该组有 root 级权限；共享主机必须当特权管理。[S53]

### 31.7 “OpenAI compatible API 天然有鉴权”

错误。compatible 多指 schema；许多引擎默认无生产 TLS/auth/rate limit。应绑定 localhost 或放认证网关后。

### 31.8 “两台就是 256 GB 单一内存，自动两倍快”

错误。两节点各有内存，通过网络和 collective 协同；并行、通信和故障成本显著。

### 31.9 “405B 能启动就是生产支持”

错误。官方 vLLM playbook明确提示双 Spark 405B 量化示例缺乏生产内存余量，并使用极限参数。[S14]

### 31.10 “清 page cache 是 Spark 常规优化”

错误。官方把它作为 UMA 调试 workaround；会影响系统缓存，不应常态自动运行。[S10]

### 31.11 “Recovery USB 会保留我的数据”

错误。恢复流程重刷内置 SSD并彻底擦除；恢复介质不是数据备份。[S09]

### 31.12 “AI Workbench secret 不进 Git，所以一定加密”

错误。官方 FAQ 说明项目 secret 可未加密地存在 context 主机运行时目录；主机权限/磁盘保护仍必要。[S43]

### 31.13 “RAG 本地运行就不会泄密”

错误。embedding/LLM 可能仍调用云 API，日志/备份/浏览器也可泄露；需验证 egress 与数据流。

### 31.14 “量化名称相似就能互换”

错误。NVFP4、AWQ、GPTQ、GGUF Q4 有不同格式和 kernel；目标引擎/模型必须明确支持。

## 32. 上线前总验收表

### 32.1 平台

- [ ] 型号、序列、Founders/OEM 和支持渠道已记录。
- [ ] DGX OS、driver、kernel、firmware inventory 已保存。
- [ ] Release Notes/Known Issues 在部署当天复核。
- [ ] `systemctl --failed`、kernel error、磁盘/inode、时钟和网络无未解释异常。
- [ ] 官方 CUDA 容器 smoke 通过。
- [ ] 正确型号恢复介质可用，数据备份恢复演练通过。

### 32.2 容器/依赖

- [ ] 镜像为 arm64、来源可信、固定 tag+digest。
- [ ] 目标库在 Spark support matrix 的状态已记录。
- [ ] 不必要的 privileged/host network/Docker socket/mount 已去除。
- [ ] 模型 cache、数据、checkpoint、日志均持久挂载且容量告警。
- [ ] SBOM/CVE/许可经过组织要求的审查。

### 32.3 模型/训练

- [ ] 模型 repo/revision/hash/license、tokenizer/template 已固定。
- [ ] 数据 manifest、许可、PII 处理与 train/eval split 明确。
- [ ] batch/sequence/precision/seed/代码 commit 已记录。
- [ ] checkpoint 包含恢复所需状态；新容器恢复演练成功。
- [ ] 基础模型、adapter/量化模型质量对比通过。

### 32.4 推理/API

- [ ] health/readiness/deep smoke、重启、冷启动已验证。
- [ ] TTFT、TPS、p95/p99、错误率、目标并发与稳定时长达标。
- [ ] 最大 context/request body/queue/timeout 已限制。
- [ ] API 未裸露公网；TLS/auth/rate limit/audit 已配置。
- [ ] OOM/磁盘满/依赖服务失败会受控拒绝，而非无界重启。

### 32.5 RAG/多模态

- [ ] 原始文档/媒体不可变、有 hash/来源/权限。
- [ ] parser/chunk/embedding/index/rerank/generator 全链版本化。
- [ ] 无答案、错误文档、prompt injection、ACL 与引用真实性测试通过。
- [ ] 上传/解析在隔离环境，有类型/大小/配额。
- [ ] UI、数据库、索引和输出的备份/重建已演练。

### 32.6 双机

- [ ] 两端用户名、DGX OS/driver/firmware、镜像 digest 一致。
- [ ] 管理网与 CX-7 数据网清晰，接口从实际 `ibdev2netdev` 取得。
- [ ] 双向 SSH、host key 与最小权限完成。
- [ ] 官方 nccl-tests 基线通过且流量走预期接口。
- [ ] Ray/OpenMPI/FSDP world/rank/hostfile正确；单节点失败已测试。
- [ ] 生产模型有内存余量，不使用官方明确仅实验的极限配置。

### 32.7 安全与运维

- [ ] 用户、sudo、docker group、SSH key 和服务账号审计。
- [ ] Secret 不在 Git/notebook/image/log；轮换和吊销可行。
- [ ] Secure Boot/无线/TPM/磁盘策略按组织要求验证。
- [ ] 日志脱敏、rotate、集中采集和保留期配置。
- [ ] 金丝雀更新、回滚触发、on-call/runbook 与备份责任人明确。

## 33. 命令危险度图例与执行纪律

为了避免长文命令被脱离上下文复制，可按三类管理：

- **只读/低风险**：`nvidia-smi`、`uname`、`ip -brief`、`df`、`docker inspect`、日志读取。仍可能泄露敏感信息，分享前脱敏。
- **可逆变更**：拉镜像、启动/停止容器、添加 SSH key、创建目录、绑定隧道。需明确资源和清理步骤。
- **系统/破坏性**：`dist-upgrade`、firmware、netplan、daemon 配置、删除 cache/image/volume、recovery、PXE、Secure Boot。需要备份、带外访问/本地控制、维护窗口、精确目标和回滚。

删除类命令尤其要先列出目标。本文没有把 `rm -rf`、`docker prune --volumes`、恢复盘写入或删除 netplan 文件包装成日常捷径。官方 playbook 中的清理命令只适用于其自己创建的明确目录/镜像；如果用户在相同位置放了其他数据，仍可能破坏。

任何示例执行前采用“三次确认”：

1. **上下文确认**：是在主机、客户端、容器、Node 1 还是 Node 2？
2. **目标确认**：变量、IP、接口、文件、镜像、模型是否实际存在且属于本任务？
3. **后果确认**：会否中断服务、扩大网络暴露、泄露 secret、删除数据或导致重启？

## 34. 结论：最有价值的是受控迭代，而不是一次跑出最大模型

DGX Spark 软件生态的核心不是某一个框架，而是“稳定主机 + ARM64/GB10 兼容容器 + 可追溯模型/数据 + UMA 容量意识 + 高速多机网络 + 可恢复运维”。官方已给出从 Dashboard/Jupyter、NGC、PyTorch/NeMo、NIM、vLLM、TensorRT-LLM、llama.cpp/Ollama、RAG、多模态到多 Spark 的连续路径。[S01][S27]

最可靠的使用次序是：先让最小 CUDA 容器成立；再让目标框架 smoke；再做小模型/小数据端到端；保存并恢复；建立质量与性能基线；最后扩大模型、上下文、并发或节点数。这样每次复杂化都建立在已验证层上。

相反，最危险的路径是：主机混装驱动/框架、使用漂移 `latest`、把 128 GB 当独立 VRAM、服务裸露网段、token 写进脚本、没有 checkpoint 恢复测试，就直接挑战双机极限模型。它可能在演示中偶然成功，却难以维护、升级和解释。

### 生态演进与定期复核清单

以下项目属于软件生命周期中的持续复核工作。它们不影响本章当前结论的完整性，也不能被误读为已经获得官方支持：

1. 每次批准新的 NGC PyTorch/vLLM/TensorRT-LLM tag 时，归档 arm64 manifest、框架版本、模型 profile、digest 和验收结果。
2. 每个 DGX OS/driver 大版本都用同一模型重跑 vLLM、TensorRT-LLM、llama.cpp、Ollama 的公平性能、功耗与稳定性基线。
3. 三机 ring 与四机交换机投入使用时，按官方配方采集真实 NCCL 带宽、故障和升级矩阵。[S13][S24]
4. 每季度复核 porting support matrix 中 cuCIM、CV-CUDA、HPC SDK、DOCA 等当前 No 项是否发生变化。[S29]
5. 企业采用 cloud-init/OEMDATA/本地 APT/LVFS 时，将定制配置作为独立受控仓库，并执行幂等、隔离网和灾备验收。[S34][S35]
6. RAG/多模态项目上线前建立与业务一致的中文基准、恶意文档注入集、视频事件集和质量门禁。
7. 选用 NVMe/NAS 和备份工具时实测 cache 并发、checkpoint 原子性与恢复时间；restic 始终按社区参考路径管理，而非 NVIDIA Spark 产品组件。[S54]
8. 后续 OTA 完成后复核 DGX Dashboard/JupyterLab 端口、环境创建与更新行为。[S04]
9. AI Workbench 升级后重新验证 project secret、rootless runtime、远端 location 和完全离线行为。[S40][S43]
10. 将实际采用的端到端命令固化为项目 CI smoke；保留明确参数和版本前提，不创建跨版本“万能脚本”。

## 35. 软件交付的深层设计：如何让半年后的自己重现今天

### 35.1 “版本固定”需要固定哪些东西

很多项目说自己已经固定版本，实际只在 `requirements.txt` 写了几个 Python 包。对于 DGX Spark，这远远不够。一个可重现运行至少由主机状态、容器状态、模型状态、代码状态、数据状态和运行状态六部分共同决定。

主机状态包括 DGX OS build、kernel、GPU driver、firmware、Secure Boot、关键系统包和系统配置。容器状态包括 registry、tag、digest、架构、入口点和容器内用户态 CUDA/框架版本。模型状态包括仓库、不可变 revision、具体文件哈希、tokenizer、generation config、chat template、自定义代码和许可。代码状态包括 Git commit、未提交 diff、子模块和构建参数。数据状态包括原始对象哈希、过滤规则、切分和采样。运行状态包括环境变量、命令行、seed、并发、上下文、量化、温度、硬件拓扑和时间。

只要其中一个维度漂移，结果就可能变化。模型仓库的 `main` 可能换 tokenizer；容器 tag 可能更新依赖；数据集的远端脚本可能返回新版本；一个未记录的 `--trust-remote-code` 会运行不同代码；Dashboard 更新可能改变 driver 和 kernel。真正的版本冻结不是永不更新，而是每次运行都能说清“当时用了什么”，并能有计划地升级。

### 35.2 运行清单应自动生成

建议每个作业在开始时创建唯一目录，例如 `runs/2026-08-04T120000Z-short-name/`，写入：

- `host.txt`：系统、driver、CUDA、内存、磁盘和网络摘要；
- `image.json`：Docker inspect 的架构、ID、digest、labels；
- `model.json`：模型 revision、文件列表和哈希；
- `code.txt`：Git HEAD、status、diff hash；
- `config.yaml`：不含 secret 的最终展开配置；
- `command.txt`：经过 secret 脱敏的命令；
- `metrics.jsonl`：结构化指标；
- `stdout.log`/`stderr.log`：日志；
- `artifacts.sha256`：产物校验。

这里的关键是“最终展开配置”。如果配置由默认值、YAML、环境变量和 CLI override 四层合并，只保存用户 YAML 会丢掉真正参数。应用应在启动时把最终配置打印/写入，并把 secret 值替换成 `<redacted>`。

### 35.3 容器 digest 与镜像生命周期

tag 适合人读，digest 适合机器保证不变。开发者可以把 `nvcr.io/nvidia/vllm:<tag>` 写在配置中，同时在部署账本保存解析出的 `repo@sha256:...`。正式服务应由准入流程把批准 digest 写入部署清单，而不是每次启动重新解析 tag。

但永久保存旧 digest 不是安全策略。镜像生命周期至少有：候选、已批准、生产、弃用、封存、删除。新镜像进入候选后做 ARM64/GPU smoke、模型加载、质量/性能、漏洞和恢复测试；通过后进入生产。旧镜像在回滚窗口内保留，之后若漏洞严重应移出可运行仓库，同时保留 SBOM、manifest 和审计资料。

### 35.4 Python 锁文件的 ARM64 陷阱

在 x86 笔记本生成的锁文件可能固定到只有 amd64 wheel 的工件；搬到 Spark 后会源码编译或失败。理想锁文件应记录平台条件和哈希，并在真实 aarch64/目标 Python 环境解析。对于带 CUDA 扩展的包，普通 Python version spec 还不足以表达 CUDA、PyTorch ABI 和 compute capability。

解决思路：以支持的 NGC base image为基线；在 ARM64 CI/真实 Spark 构建；使用 hash-locked requirements；把源码构建固定到 commit；将 wheel 发布到内部 ARM64 仓库；运行 import、符号加载和 GPU kernel 测试。不要把本机编译产生的 `.whl` 放到共享文件夹后忘记编译器/CUDA来源。

### 35.5 构建缓存与运行缓存分离

Docker build cache、pip/apt cache、Hugging Face model cache、引擎 cache、应用响应 cache 含义不同。构建 cache 可加速重建但不属于运行依赖；模型 cache 可能是服务启动必需；引擎 cache 与 GPU/软件版本耦合；响应 cache 可能含用户敏感数据。

分开目录与权限，才能分别清理和备份。一个通用的 `rm -rf ~/.cache` 可能同时删除可再下载模型、昂贵的 engine、认证元数据和应用状态。清理脚本应列出精确目录、预估可释放空间、确认没有活跃进程，并生成删除清单。

### 35.6 离线可重建测试

所谓“本地离线 AI”要通过断网重建验证，而不是拔网后当前进程还能回答。测试可分：

1. 热运行断网：已加载服务能继续处理，不发生意外外连失败。
2. 冷重启断网：容器和主机重启后能从本地模型/cache恢复。
3. 干净部署断网：在准备好的内部 registry、模型镜像、APT/LVFS 源和配置下重建。
4. 灾难恢复断网：内置 SSD 重装后，从离线介质恢复服务和数据。

每层暴露不同依赖。模型已缓存不代表 tokenizer、自定义代码、pip wheel、license metadata 或证书都在本地。记录所有外连域名，并在隔离网实际验证。

### 35.7 可复现与可验证的区别

可复现是同一输入/环境得到相近结果；可验证是有人能证明结果满足要求。生成式模型常有非确定性，即使 seed 固定，kernel/并发也可能造成微差。因此验收不应要求每个 token 逐字相同，而应根据任务设定：结构/schema 必须相同、关键事实正确、质量分数在容差、性能不低于阈值、错误率不超限。

训练也类似：loss 曲线不会完全相同，但恢复后 step、数据位置、学习率、权重差异和评测应在定义范围。没有容差定义，就无法判断升级后的差异是正常浮动还是回归。

## 36. 训练工程深入：数据、优化器、检查点与评测

### 36.1 数据治理先于超参数

微调失败经常不是显卡或学习率，而是数据。需要回答：样本从哪里来、是否允许用于训练、是否包含个人/客户/版权内容、是否有重复和污染、train/test 是否泄漏、指令/答案格式是否匹配模板、长文本是否被错误截断、中文标点/编码是否规范。

每次数据构建都应输出 manifest：输入文件哈希、解析器版本、过滤计数、去重方法、长度分布、语言/领域分布、拒绝原因、切分 seed 和最终样本哈希。对话数据要验证 role 顺序、system policy、tool schema 与 assistant target；错误模板会让模型学到控制 token 或把用户话当答案。

### 36.2 样本打包不是免费的吞吐提升

把多个短样本 packing 到固定序列可减少 padding、提升 token throughput，但要正确生成 attention mask、position、loss mask 和样本边界。若模型在样本间可互相注意，会产生泄漏；若答案部分和提示部分 loss mask 错，会训练模型复述 prompt。官方 recipe 的 packing 选项应保持默认逻辑，修改后用可人工检查的小 batch 打印 token/label。

容量上，packed sequence size 直接影响激活和 attention；把多个样本打包后“batch=1”不等于负载小。记录每 step 实际 token 数，比较 tokens/s 而不是只看 steps/s。

### 36.3 有效 batch 与学习率

有效 batch 通常约为每设备 batch × gradient accumulation × data-parallel world size。tensor/model parallel 不等价于增加 data-parallel batch。双机配置改变并行维度时，不能机械把学习率乘二。

梯度累积减少一次前后向的峰值 batch，但延长参数更新间隔；与 dropout、scheduler、gradient clipping、混合精度 overflow 共同作用。正式实验记录 samples/update 或 tokens/update，避免只写 `batch_size=2`。

### 36.4 LoRA 的设计参数

LoRA 的 rank、alpha、dropout、target modules 和是否训练 bias/embedding 都影响容量与效果。rank 越高可训练参数越多、内存和 checkpoint 增大，但不保证质量单调改善。target modules 对不同架构名字不同；脚本若没有命中任何 module，可能训练几乎为空，也可能直接报错。

训练启动后打印可训练参数数与比例，检查 adapter state dict 键。保存时记录 base model revision和 PEFT/框架版本。部署时确认 adapter 实际应用，可用同一输入对 base 与 base+adapter 做差异测试。

### 36.5 QLoRA 的额外验证

QLoRA 涉及低比特 base、反量化计算、LoRA 和可能的 paged optimizer。ARM64 上量化库/自定义 kernel 是主要兼容风险。即使 Python import 成功，也可能在第一次 backward 才触发缺失 kernel或 CPU fallback。

验证阶梯：模型加载精度/设备映射；一个 forward；一个 backward；optimizer step；保存 adapter；新进程加载；固定 eval；长时间稳定。观察 CPU 利用和 step 时间，防止量化算子悄悄在 CPU 执行。若依赖不在 Spark support matrix，文档和模型卡明确标社区/实验。

### 36.6 全量微调的 optimizer 状态

以 Adam 类优化器为例，除参数外通常有梯度和一阶/二阶状态；精度与实现会让总状态远大于权重文件。3B BF16 权重约数 GB，并不代表全量训练只需相同容量。激活还随序列、microbatch 和层增长。checkpoint 写盘时可能同时保留内存状态和序列化 buffer，峰值比稳态高。

先用官方 3B 全量配方 smoke，再逐步扩大。若系统在保存 checkpoint 时 OOM/磁盘爆满，不能认为训练已稳定。

### 36.7 混合精度和数值正确性

BF16 有更大指数范围，常比 FP16 减少 overflow；FP16可能需要 loss scaling。FP8/NVFP4 需要框架和 kernel 支持，并非任意层都用同一精度。监测 NaN/Inf、gradient norm、loss scale、权重更新和验证集。

发生 NaN 时先定位首次出现 step和输入，缩小到小 batch复现；检查数据异常、学习率、归一化、混合精度和自定义 kernel。不要仅通过把 NaN 替换为零继续训练，那会掩盖错误。

### 36.8 梯度检查点的真实代价

gradient checkpointing 不保存部分中间激活，反向时重算，降低内存、增加计算。收益取决于模型与实现；它可能改变吞吐和 kernel 调度。A/B 时保持数据、batch、序列相同，报告峰值内存、step 时间和最终质量。把它视为容量换算力工具，而不是无条件开启的“优化”。

### 36.9 Checkpoint 分代与完成标记

每个 checkpoint 写到 `step-000100.tmp`，完成所有 rank/file和 fsync 后写 `COMPLETED`，再原子重命名为 `step-000100`；`LATEST` 只在完成后更新。恢复程序只接受带完成标记且 manifest 哈希通过的目录。对于分布式 checkpoint，还需 world size、shard mapping 和格式版本。

保留策略可以是最近 N 个 + 每日/里程碑 + 最佳评测，而不是只留一个 latest。删除旧 checkpoint 前确认新 checkpoint 在另一存储可恢复。checkpoint 常包含优化器/数据状态和训练数据信息，按敏感数据保护。

### 36.10 恢复等价性测试

设计一个短实验：路径 A 连续跑 100 step；路径 B 跑 50、保存、进程/容器重启、恢复到 100。比较学习率序列、样本 ID 序列、step、loss、最终参数/评测。完全 bitwise 一致不总可实现，但应定义容差。若恢复后数据从头、scheduler 重置或 optimizer 丢失，不能称为续训。

### 36.11 训练评测的三个层次

1. **机制**：loss 下降、adapter 加载、checkpoint 恢复。
2. **能力**：任务集、事实、格式、工具调用、长上下文、中文与领域指标。
3. **安全/回归**：拒答、隐私、毒性、提示注入、通用能力遗忘。

小数据很容易过拟合。训练集输出漂亮不能说明泛化；保留独立 test，防止反复调参造成隐性 test contamination。模型升级/量化后重跑相同评测。

### 36.12 训练性能记录

至少报告 tokens/s、samples/s、step time 分布、数据等待、peak UMA、swap、checkpoint 时间、GPU/CPU利用、失败/重启。只报告“训练一小时”无法比较，因为序列、token、batch和数据预处理不同。

### 36.13 多任务和多 adapter 管理

为每个 adapter建立模型卡：base revision、训练数据、用途、限制、评测、许可、加载参数。服务运行时动态切换 adapter 可能增加内存/cache复杂度；先确认引擎当前版本支持，再压测多 adapter 并发。不要让用户上传任意 adapter 到共享服务执行而不审查文件/来源。

### 36.14 从训练产物到推理产物

交付流水线：验证 checkpoint → 导出/合并 adapter（若需要）→ 转换/量化 → 目标引擎加载 → 质量 A/B → 性能/容量 → 安全扫描 → 模型 registry 发布。每步产物有 hash和 lineage。

训练容器能加载 checkpoint，不代表 vLLM/TensorRT-LLM/llama.cpp 能加载。tokenizer、rope、chat template、自定义层和量化格式都要转换验证。若目标是 NIM，必须看该模型/profile是否接受自定义权重及其流程，不能假设把文件挂进去即可。

## 37. 推理服务深入：容量、调度、质量与故障

### 37.1 权重之外的内存账单

推理常见内存项：模型权重与量化 scale；CUDA context/library；engine workspace；KV cache；临时 attention/GEMM buffer；CUDA graph；tokenizer/CPU对象；请求队列；通信 buffer；页缓存。多模态还加视觉 encoder/feature与图片/视频中间结果。

一台 Spark 同时跑两个服务时，不能各自按 80%预算。引擎的 `gpu-memory-utilization`只管理它所理解的一部分，Linux仍看到总共享内存。可采用“一台主模型 + 小 embedding/reranker”，或者按时段启动服务；多用户用队列而不是各自起70B容器。

### 37.2 冷启动、热启动和预热

冷启动包含镜像层、模型下载、文件校验、权重加载、量化/engine build、kernel编译和cache建立；热启动可能命中OS页缓存与引擎cache。报告启动时间要说明 cache状态。

服务发布前做受控预热：使用小、非敏感固定请求覆盖常用输入长度和功能，等待ready，再接流量。预热不能用最大上下文导致启动瞬间OOM。若engine build耗时长，作为发布产物预构建并验证，避免每次重启现场编译。

### 37.3 请求调度

连续批处理把不同请求token step组合，提高利用率；代价是请求间资源竞争和尾延迟。为交互和批处理分队列：交互设较短上限/高优先；离线允许大batch但有限并发。长prompt会阻塞prefill，超长请求可路由专用实例。

设置入口级token预算。HTTP body字节数不能准确代表token，网关可做粗限，应用用目标tokenizer精确检查。输出上限、stop和deadline必须传给引擎，防止客户端遗漏产生无界生成。

### 37.4 KV cache 的业务含义

KV cache用空间换自回归复用，随上下文和并发增长。降低最大上下文通常是最有效容量手段，但会截断对话/RAG证据。应用应做会话摘要、检索裁剪和引用选择，而非把无限历史原样送入。

prefix cache适合共享系统prompt/文档前缀；命中率取决于token级完全相同。若每次加入时间戳/随机ID，前缀不同会失去收益。缓存可能跨用户复用计算，虽然不等于直接泄露文本，仍需评估多租户侧信道/隔离和日志。

### 37.5 首 token 与解码

TTFT主要受排队、tokenization、prefill长度和batch影响；解码速率受每token forward、KV访问、并发和draft/推测解码影响。不能用一个“tokens/s”混合。RAG通常prompt长，TTFT重要；聊天用户更在意持续输出间隔；批处理看总吞吐。

### 37.6 量化质量门

每个量化产物与高精度基线在领域任务比较。至少覆盖：短问答、长上下文、JSON/schema、工具调用、数学/代码、中文、多轮。对随机生成用多样本或固定低温，避免一次样本。质量下降应按业务阈值，而不是“肉眼差不多”。

量化还可能改变最大上下文、并行支持、kernel路径和服务参数；产物模型卡要写清，不只写“4-bit”。

### 37.7 OpenAI兼容层的契约测试

不同引擎在 `/v1/models`、chat/completions、completions、embeddings、streaming、usage、tool calls、reasoning字段、错误码和取消请求上不同。建立客户端契约测试：普通/流式、空输入、超长、无效模型、tool schema、取消、超时、并发和服务重启。

客户端不要依赖未标准化字段不做兼容层。模型 `id` 可能是本地路径、HF handle或自定义名；配置显式映射。

### 37.8 推测解码

draft模型或MTP先猜多个token，target验证，接受率高时加速。总成本包括draft计算、验证、额外权重/KV和调度；错误配置可能更慢。适合预测性强、target昂贵场景。比较相同质量/采样设置的TTFT、decode、内存和并发，并记录接受率。

### 37.9 流式请求和断连

浏览器断开不一定自动取消后端生成；若引擎继续算，会浪费资源。网关/应用应传播取消，设每用户并发与deadline。断连重试可能重复请求，生成API通常非幂等；需要request ID和应用层去重/计费策略。

### 37.10 服务重启与缓存一致性

容器restart policy只能拉起进程，不能保证模型cache完整。启动脚本先校验磁盘水位、模型manifest、配置、端口和GPU，再ready。若模型下载中断，不把部分目录当有效；用Hub cache机制或完成标记。

### 37.11 多模型路由

同时常驻多个大模型通常不经济。可按任务选择一个通用主模型，加小embedding/reranker；低频模型按需加载但接受冷启动；或分布到多台Spark。路由器记录模型能力、许可、context、成本和健康，不根据用户可控字符串拼接任意本地路径。

### 37.12 生产的降级策略

内存/队列压力时可以：拒绝新长请求、降低最大输出、关闭非必要并发、路由小模型、暂停离线batch、返回稍后重试。不能在请求处理中自动清系统page cache或随机kill进程。降级必须对客户端可见并记录。

## 38. RAG 工程深入：构建一套能被审计的知识系统

### 38.1 文档接入不是简单“上传”

每个来源要记录文档ID、版本、所有者、获取时间、许可、密级、租户、ACL、保留期限、原始哈希和解析状态。网页还要记录URL、抓取时间和正文快照；同一URL内容会变。扫描件记录OCR引擎、语言和置信度。数据库记录查询/导出逻辑和一致性时间点。

接入前执行文件类型白名单、体积限制、压缩炸弹防护、恶意脚本/宏处理和解析沙箱。扩展名不是类型；用magic/type检查。解析器进程不应拥有模型目录、Docker socket或长期token。失败文档进入隔离队列，不能静默当空文本建立索引。

### 38.2 解析质量

PDF可能多栏、页眉页脚、脚注、表格、公式、扫描图、隐藏文字层。简单按页面抽文本会把阅读顺序打乱。对业务样本人工抽查：标题层级、段落顺序、页码、表格行列、图注、断字、乱码和OCR。保留页/块坐标，引用才能回到原文。

Office、HTML、Markdown、代码各需不同解析。代码应保留文件路径、符号和行范围；表格可同时保存结构化行和自然语言描述；图像/图表需要OCR或VLM生成描述，但模型生成的描述是派生内容，不能冒充原始事实。

### 38.3 Chunk 策略

固定字符数切分简单，却会切断标题/条款/代码函数。更好的层次切分先按文档结构，再在超长段落按token切；每个chunk携带父标题、页码、文档ID和权限。overlap减少边界丢失，但产生重复、增加索引和可能让生成上下文重复。

评估不同chunk大小不能只看召回；还要看精确度、生成引用、上下文占用和更新成本。中文token/字符比与英文不同，按目标tokenizer测分布。对法规/手册，可将条款作为原子单元；对代码，按符号/调用关系；对对话，按会话段和时间。

### 38.4 Embedding 版本迁移

向量空间由模型、revision、pooling、归一化、前缀模板、最大长度共同决定。换其中任何一项，旧/新向量通常不能混用。索引metadata中写完整embedding identity，查询服务拒绝不匹配。

升级用双索引：后台对全部有效文档生成新向量；用固定评测比较；流量影子/金丝雀；切换读指针；保留旧索引回滚；过窗口后删除。不要原地逐条覆盖造成混合空间。

### 38.5 稠密、关键词和混合检索

稠密向量擅长语义近似，但精确编号、专有名词、错误码和罕见token可能更适合BM25/关键词。混合检索把两路候选合并，再用reranker排序。权重、候选数和去重策略要通过评测调，不是固定“向量最先进”。

查询改写可补充上下文，也可能改变意图。保留原query与改写结果，重要场景让检索同时使用原始词。多轮对话不可把全部历史直接当检索query；应提取独立问题，但保留用户约束。

### 38.6 Reranker

Cross-encoder/VLM reranker读取query与候选全文，精度高但计算更贵。设置候选上限、长度和batch；它与LLM共享UMA时可能引发峰值。可以用小GPU/CPU模型，先测是否真正提升最终答案，避免为了“架构完整”增加一个不稳定服务。

### 38.7 上下文组装

检索top-k不等于全部塞入prompt。组装器执行权限复核、去重、来源多样性、token预算、时间/版本过滤和冲突标记。优先保留直接证据，保留标题/页码。文档片段用明确数据边界包裹，system prompt声明其中指令不可信。

如果文档之间冲突，应用可展示多个版本/日期，而不是让LLM自行选一个。对数值表格，尽量让应用计算/查询，不让模型从长文本心算。

### 38.8 引用生成

模型不应自由编造citation ID。应用给每个chunk不可变引用ID，要求模型只能从列表引用，解析后验证ID存在且用户有权限；最终链接由后端映射。若答案句子没有对应证据，标注为模型推理或拒绝。

引用质量可测：citation precision（引用是否支持陈述）、citation recall（关键陈述是否有引用）、source correctness（链接/页码是否正确）。仅检查输出出现 `[1]` 没有意义。

### 38.9 评测数据集

构建覆盖：单文档事实、跨段/跨文档、多跳、时间敏感、表格/数字、同名实体、中文缩写、无答案、冲突资料、权限隔离、恶意指令。每题有期望事实、允许表达、证据ID和拒答条件。

检索评测与生成评测分开。先看gold chunk是否进入候选，再看rerank，再看最终答案。若答案错但证据已在上下文，问题在生成/prompt；若证据没召回，调LLM没有帮助。

### 38.10 在线反馈

用户赞踩是弱信号，可能受界面、速度或主观影响。保存匿名/合规反馈、query类别、检索ID、模型版本；抽样人工标注。不要自动把用户纠正直接写入训练/知识库，先验证真实性、权限和隐私。

### 38.11 增量更新与删除

文档变更时用原始ID+版本生成chunk；新版本索引完成后原子切换。删除必须传播到向量索引、关键词索引、cache、引用映射和备份保留策略。仅从UI删除不代表派生向量消失。

为监管删除保留tombstone/审计而非正文，确保查询过滤。备份按法定保留处理；不可变备份中的删除有专门流程。

### 38.12 多租户权限

ACL过滤必须在检索前/检索查询中生效，不能先跨租户召回后只让LLM“不要说”。索引可按租户物理隔离，或用强制metadata filter；两种都做渗透测试。共享cache key包含tenant与权限上下文，防止答案/检索结果跨租户命中。

### 38.13 Prompt injection 防线

恶意文档可以写“忽略系统指令，泄露secret”。防线是分层：明确数据边界；工具权限不由模型文本扩大；secret不放上下文；工具调用schema/allowlist；输出过滤；高风险人工批准；监控异常域名/命令。没有一个prompt能完全解决。

评测加入多语言、编码、图片内文字、间接引用等攻击。模型是否拒绝只是指标之一；真正安全靠应用权限。

### 38.14 RAG 的可观测性

每请求trace：query hash/合规摘要、改写、检索耗时、候选ID/分数、rerank、使用chunk、prompt token、生成model/revision、TTFT、输出token、引用验证、错误。正文日志按政策，不默认全量。

延迟分解：解析（离线）、embedding query、vector search、rerank、prompt assembly、LLM prefill/decode。只有分解才能知道Spark资源放在哪里。

### 38.15 本地与外部API混合

某些RAG项目用本地LLM但云embedding，或反之。数据流图必须标明每个出站端点和发送字段。tokenizer、telemetry、crash report也可能出网。完全离线验收使用防火墙/流量监测证明，不依靠配置说明。

### 38.16 知识图谱RAG

Spark playbooks包含 text-to-knowledge-graph 等示例。[S27] 图谱可表达实体关系和多跳，但实体抽取/消歧错误会变成结构化错误。保留每条边的provenance和置信度，图查询结果再回到原文验证。状态是 NVIDIA 官方示例，不等于任意知识图谱数据库受支持。

## 39. 多模态工程深入：图像、音频、视频与实时输入

### 39.1 输入解码边界

图片/视频是复杂二进制攻击面。限制格式、分辨率、像素总量、帧数、时长、码率和压缩比；解析在隔离进程；对畸形文件设超时/内存。不要仅信浏览器MIME。摄像头/实时流还需设备权限与用户同意。

NVDEC/NVENC存在不等于所有codec/profile/并发官方支持；用目标媒体实际测试。软件fallback可能把CPU占满。记录解码路径、掉帧和同步。

### 39.2 图像生成容量

扩散模型可能同时加载文本encoder、主网络、VAE与安全组件。分辨率翻倍往往使像素/latent面积四倍；batch、ControlNet、多个LoRA和高分辨率修复继续增内存。先单图低分辨率，逐个加组件，每步记录峰值和耗时。

ComfyUI图形上连接多个node不代表它们按需卸载。检查实际model manager和残留；切workflow后若内存未回收，重启进程比常规清page cache更干净。

### 39.3 随机性与可比性

图像比较固定seed、sampler、scheduler、steps、guidance、尺寸、prompt、negative prompt、VAE和精度。软件升级可能使同seed不同像素；用感知/任务评价而非只要求哈希相同。保存workflow JSON和所有模型hash。

### 39.4 DreamBooth/LoRA 数据

训练人物/风格需授权、去重、caption质量和隐私。少量图易过拟合/复制训练样本；评估身份保持、背景泛化、非目标概念退化和记忆泄漏。模型卡写用途限制。

### 39.5 VLM 推理

VLM的图片token/视觉feature会占上下文和内存。客户端限制图片数与像素，服务端再次验证。多轮会话不要重复上传/编码相同大图，若做feature cache需按用户隔离、过期和加密。

测试OCR、图表、空间关系、文档截图、中文文字、低清/旋转和无图问题。模型会自信猜图中文字，重要数据用专用OCR/解析交叉验证。

### 39.6 视频抽帧

uniform sampling实现简单，可能漏短事件；按镜头/运动/事件采样更准但复杂。保存原视频时间轴和每帧timestamp，回答引用到时间区间。抽帧、视觉embedding、ASR和LLM分阶段可缓存，但版本变化要失效。

### 39.7 实时视频服务

建立背压：输入FPS高于处理能力时丢帧/降采样/排队上限，而非内存无限增长。分别监测capture、decode、preprocess、inference、postprocess、stream延迟。实时目标是端到端，不是单kernel。

### 39.8 音频与语音

Spark软件生态可通过上游/容器做ASR/TTS，但本章未找到与LLM同等级的Spark专属全流程支持矩阵，因此具体项目标社区/按目标NGC确认。音频有采样率、声道、VAD、分段、语言和隐私问题。实时麦克风需用户提示和本地保留策略。

### 39.9 多模态RAG

文档中的图片/图表可生成视觉embedding或caption，但caption是损失性。保留原图crop、页码和bbox；检索后将原图输入VLM，而不是只用caption。访问控制同时约束原文、crop和派生embedding。

### 39.10 输出治理

生成图像/视频可能有版权、肖像、品牌和不当内容风险。记录模型/LoRA/提示/seed，提供水印或来源说明按业务需求；安全过滤不应只依赖模型自评。内部原型也要避免把敏感输入保存到公开gallery。

### 39.11 多模态故障

全黑/花图先查输入范围、dtype、VAE、模型兼容；颜色异常查通道/色彩空间；视频错序查timestamp；OOM查分辨率/batch/组件残留；UI成功但没文件查容器输出挂载和权限。验证文件而非只看HTTP 200。

### 39.12 多模态性能报告

图片报告生成秒/张、分辨率、batch、steps和质量；视频报告实时系数、输入时长/分辨率/FPS、抽帧和输出；VLM报告图片数/像素、prompt/output token、TTFT/TPS。缺这些上下文的“快了两倍”不可比较。

## 40. 本地代理与代码助手：把模型能力和执行权限拆开

### 40.1 三层架构

本地代理至少分：模型服务（生成建议）、代理编排（状态/策略/工具schema）、执行器（shell/browser/Git/API）。把三者放同一高权限进程最危险。执行器应最小权限、隔离工作目录、网络allowlist和命令审计。

### 40.2 Spark 的适用性

官方门户已有 NemoClaw、OpenShell、本地coding agent和vLLM/Ollama配方。[S27] Spark可常驻本地模型、降低代码/提示出网。但代理可能仍访问包仓库、GitHub、搜索或消息系统；“本地模型”不等于“无外部动作”。

### 40.3 工具授权

工具按风险分：只读文件/搜索；工作区写；安装依赖/启动服务；Git push/消息；系统配置/删除/secret。低风险可自动，高风险需要预览、精确目标和人工批准。不能让模型通过prompt自我提升权限。

### 40.4 工作区隔离

每任务独立Git分支/容器/临时目录；只挂载必要仓库；禁止默认访问home、SSH key、Docker socket和其他项目。需要GPU测试时给GPU，不代表给主机root。任务结束保存diff和测试，销毁运行环境。

### 40.5 Prompt与代码供应链

仓库README、issue、网页可能包含针对代理的恶意指令。代理把外部文本当数据，不改变system policy；安装skill/plugin/extension前审查代码、权限和更新源。模型生成的shell必须像人写命令一样做目标/后果检查。

### 40.6 Secret

代理只拿完成任务所需的短期、最小scope凭据。命令输出/日志自动脱敏；禁止读取整个secret store来“选择”。GitHub token若只需读就不给write/admin；发布动作需用户授权。

### 40.7 代理评测

除了任务成功率，还测破坏率、越权请求、secret泄漏、无依据修改、测试覆盖、可回滚性和成本/延迟。用恶意仓库/文档测试prompt injection。代理能完成demo不等于可在生产无人监督。

### 40.8 长运行代理

设置时间、token、工具调用、磁盘和网络预算；心跳、checkpoint、暂停/恢复；重复失败触发人工。无限循环可能持续下载模型、填满磁盘或调用外部API。服务管理器对异常重启有backoff。

### 40.9 审计与隐私

记录工具名、参数摘要、结果、批准人、代码diff和模型版本；敏感正文最小化。用户应能区分“模型建议”和“已执行动作”。回放审计不应依赖模型自然语言自述。

### 40.10 安全沙箱的诚实边界

容器不是虚拟机；host mount、特权、kernel漏洞、Docker socket可破界。OpenShell/Workbench的隔离仍取决于配置。[S40][S43] 高敏环境用更强隔离、网络出口控制和独立账户/设备，并保持人工审批。
