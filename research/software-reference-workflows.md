# NVIDIA DGX Spark 参考工作流与工程实现深潜

> 版本基线：2026-08-04。<br>
> 定位：面向真实项目负责人、平台工程师和高级开发者的实施分册。它不重复软件栈概览，而是回答“如何把一个官方示例变成有容量边界、有验证证据、有退出条件的工程”。<br>
> 引用：`[S01]`–`[S60]` 见 `sources-software.md`；`[SX01]`–`[SX35]` 见 `sources-software-extended.md`。<br>
> 规则：尖括号均为必须替换的占位符。任何镜像标签、模型句柄、接口名、地址、仓库提交和文件路径都要在执行当日核对。

## 1. 本分册的项目审查法

### 1.1 九维项目卡

后文每类项目都沿用九个维度，它们构成一个上线审查闭环，而不是形式化标题：

1. **前提**：支持层级、设备型号、系统版本、许可、网络、存储、人员技能和风险接受者。
2. **架构**：进程、容器、模型、数据、端口、持久卷、外部依赖与信任边界。
3. **容量预算**：统一内存、磁盘、下载/转换峰值、网络、CPU、运行时缓存、并发和失败余量。
4. **版本矩阵**：主机、驱动、容器 digest、框架、模型 revision、代码 commit、数据 manifest 和配置 schema。
5. **命令原理**：命令改变什么状态、为何需要、在哪里运行、怎样确认变量和怎样回滚。
6. **验证**：从只读 preflight、最小 smoke、功能、数值/质量、性能、重启、恢复到故障注入。
7. **性能调优**：先确定瓶颈，再调整 batch、上下文、精度、缓存、编译和并行；每次只改变少量因素。
8. **故障与安全**：分层定位、密钥、代码供应链、端口、数据权限、审计、误删除和拒绝服务风险。
9. **迁移/退出条件**：何时继续在 Spark，何时改用更大 GPU/集群/云；如何撤销服务且保留可重建证据。

九维项目卡解决一个常见问题：官方 playbook 通常为了教学而优化“第一次成功”，企业项目需要优化“第百次还能成功、失败能解释、离开也不丢资产”。官方配方仍是命令真源，项目卡负责补上工程证据。[S27][SX35]

### 1.2 支持声明的写法

项目 README 应使用可审计语句：

```text
本项目采用 NVIDIA DGX Spark 官方 <PLAYBOOK>，固定到提交 <SHA>；
主机为 <FOUNDER/OEM>，DGX OS/driver 为 <VERSION>；
容器 <REGISTRY/IMAGE@DIGEST> 在部署日确认包含 linux/arm64；
模型 <REPO@REVISION> 的许可与目标精度已经批准；
超出官方配方的修改：<LIST>，状态为社区可行/实验性；
企业支持权利：<ENTITLEMENT/NOT-APPLICABLE>。
```

不要写“支持所有 Hugging Face 模型”“128GB 显存”“两机无缝扩展到 405B 生产”。官方明确指出统一内存的报告与传统独显不同，具体 profile、模型、框架和容器需要逐项确认；某些极限示例只证明可实验。[S10][S14][S29]

### 1.3 项目生命周期门

每个项目通过六个门：

- **发现门**：任务与用户价值明确，已有模型/数据许可，找到了官方或上游一手路径。
- **准入门**：ARM64、CUDA、容器和依赖矩阵成立，容量有保守估算，安全责任人接受风险。
- **原型门**：最小数据/小模型端到端工作，结果可人工验证，所有命令和版本已记录。
- **工程门**：持久卷、测试、监控、备份、重启、权限和错误处理完成，未依赖交互终端的隐藏状态。
- **性能门**：在代表性输入和持续时间下达到目标，报告正确性和尾延迟，不只报告峰值。
- **运行门**：有服务所有者、变更/回滚、容量阈值、故障演练和退出方案。

任何门失败都要明确“回到上一门”“换实现”或“停止项目”，不能用不断追加 swap、禁用安全或盲目换包来延长一个错误方向。

## 2. 通用项目骨架

### 2.1 目录布局

```text
workload/
├── README.md                  # 项目卡与运行边界
├── VERSION-MATRIX.yaml        # 不含秘密的不可变身份
├── Containerfile             # 若官方镜像需可审计扩展
├── compose.yaml              # 长服务；开发可用 run 脚本
├── lock/                      # Python/系统依赖锁与哈希
├── configs/                   # 模型、训练、服务、评测配置
├── scripts/
│   ├── preflight.sh
│   ├── fetch-model.sh
│   ├── run-smoke.sh
│   ├── run-workload.sh
│   ├── verify-artifacts.sh
│   └── rollback.sh
├── src/
├── tests/
├── evals/
├── manifests/
└── runbooks/
```

数据、模型、缓存、checkpoint 和日志位于仓库外。`VERSION-MATRIX.yaml` 保存标识，不保存 token。`rollback.sh` 只停止本项目明确命名的容器/服务并保留数据，不能使用广域 prune 或模糊通配符。

### 2.2 主机 preflight

下面脚本是只读骨架，命令均来自标准 Linux/Docker 与 Spark 官方验证路径；它不替代具体 playbook：[S06][S10][S31]

```bash
#!/usr/bin/env bash
# 适用前提：在 DGX Spark 主机执行；只读，目标镜像已由项目设置。
set -euo pipefail
: "${WORKLOAD_IMAGE:?set WORKLOAD_IMAGE to an approved digest}"

test "$(uname -m)" = "aarch64"
test -r /etc/os-release
nvidia-smi >/dev/null
docker info >/dev/null
nvidia-ctk --version >/dev/null
docker image inspect "$WORKLOAD_IMAGE" >/dev/null
test "$(docker image inspect "$WORKLOAD_IMAGE" --format '{{.Architecture}}')" = arm64
test "$(df -Pk /srv/dgx | awk 'NR==2 {print $4}')" -gt "${MIN_FREE_KIB:?}"
systemctl --failed --no-legend > /tmp/workload-failed-units.txt
```

`MIN_FREE_KIB` 必须由项目按模型下载、转换双份、checkpoint 和回滚镜像估算；它不是通用常量。`systemctl --failed` 有输出也不应自动删服务，而是附入审查。如果 `/srv/dgx` 不是项目实际挂载点，必须改为真实路径。

### 2.3 容量表

项目在拉模型之前填写：

| 资源 | 稳态估算 | 峰值估算 | 测量方式 | 拒绝阈值 |
|---|---:|---:|---|---:|
| 统一内存 | 权重+工作区+KV/激活+进程 | 加载/保存/编译峰值 | `/proc/meminfo`、进程、框架日志 | 项目实测 |
| NVMe | 镜像+模型+cache+产物 | 下载临时文件+转换双份 | `df`、`docker system df`、manifest | 项目实测 |
| 管理网 | API/控制/下载 | 模型同步 | interface counters/应用统计 | 带宽策略 |
| CX-7 | collective | 大消息并行 | nccl-tests/框架 trace | 基线回归 |
| CPU | tokenizer/数据/解码 | build/OCR/视频 | `pidstat`/Nsight Systems | 尾延迟 |
| 服务队列 | 请求/作业 | 突发 | 应用 metric | 有界队列 |

对统一内存不写“显存余量 = 128GB - 模型文件”。项目要在冷启动、代表性最大输入和稳态并发下实测，保留系统余量；`nvidia-smi` 内存 N/A 是平台特性。[S10]

### 2.4 版本矩阵

```yaml
captured_at: "<ISO-8601>"
host:
  vendor_variant: "<Founders-or-OEM>"
  dgx_os: "<version>"
  kernel: "<version>"
  driver: "<version>"
  firmware_set: "<inventory-reference>"
container:
  image: "<registry/name:tag>"
  digest: "sha256:<digest>"
  architecture: "arm64"
framework:
  name: "<name>"
  version: "<version>"
model:
  repository: "<org/name>"
  revision: "<immutable-revision>"
  artifact_manifest: "manifests/model.sha256"
code:
  repository: "<url>"
  commit: "<sha>"
data:
  manifest: "<immutable-manifest-id>"
```

运行前由脚本比较期望与实际；不一致默认停止，不自动“升级到最新”。批准升级创建一份新矩阵，旧矩阵保留用于回滚和结果解释。

### 2.5 验证阶梯

所有项目至少有以下层级：

1. 文件/manifest：架构、哈希、空间、权限。
2. import/启动：库加载、设备发现、端口监听。
3. 最小计算：一个确定性 tensor、一个请求或一条数据。
4. 业务正确性：有金标准或人工可判断输出。
5. 持久化：容器退出后产物仍在，重新加载一致。
6. 负载：代表性长度/分辨率/数据量与并发。
7. 故障：请求取消、服务重启、磁盘水位、依赖不可达、节点退出。
8. 安全：无权用户、恶意输入、secret 扫描和网络暴露。

测试失败要保存输入、期望、实际、日志、版本矩阵和时间；不能只在聊天中说“报 CUDA 错”。

### 2.6 退出条件

Spark 不是所有任务的最终平台。出现下列情况应迁移，而不是继续微调参数：

- 在目标质量下单机/官方多机配方没有稳定内存余量；
- 达成吞吐需要的并发让尾延迟、swap 或故障率不可接受；
- 必需库在 Spark support matrix 为 No，且组织不能承担源码维护；
- 数据/训练时间超过项目周期，或需要多 GPU 高速互联拓扑；
- 多租户、合规、远程管理或高可用要求超过桌面设备治理能力；
- 机器人/实时系统需要设备接口、实时性或安全认证，Spark 仅适合离线开发/推理。

迁移时保留开放格式的模型/checkpoint、数据 manifest、容器构建、评测和 API 契约，避免绑定仅能在旧引擎读取的派生产物。

## 3. 命令真源与执行记录

### 3.1 为什么不复制“最新版”命令

NGC tag、上游 CLI、模型和 playbook 持续变化。本分册只给稳定的命令结构和官方明确示例的语义；执行者必须从引用页取得当日 tag/具体参数。把网页命令保存到项目时记录来源 URL、访问日期和 playbook SHA；修改行用 diff 标明理由。

### 3.2 Shell 纪律

脚本使用 `set -euo pipefail`，变量用 `${VAR:?message}` 断言，路径用双引号。删除前先 `test` 精确路径/容器标签，避免空变量。token 通过受控 secret 注入，不在命令参数、`set -x` 或日志。Node 1/Node 2 命令分文件，不能靠注释让操作员猜当前主机。

### 3.3 运行记录

```bash
# 适用前提：在项目仓库；只读采集，不打印 secret。
run_dir="runs/$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$run_dir"
date --iso-8601=seconds > "$run_dir/time.txt"
uname -a > "$run_dir/uname.txt"
nvidia-smi > "$run_dir/nvidia-smi.txt"
docker image inspect "$WORKLOAD_IMAGE" > "$run_dir/image-inspect.json"
git rev-parse HEAD > "$run_dir/code-head.txt"
git status --short > "$run_dir/code-status.txt"
```

若仓库包含敏感路径/分支名，运行目录按安全等级保护。`docker inspect` 可能包含环境或标签；分享前脱敏。

## 4. 性能与正确性的统一报告

### 4.1 性能报告最小字段

- 设备型号、DGX OS、driver、容器 digest；
- 模型/数据 revision、精度/量化；
- 冷/热状态、输入/输出分布、batch/并发；
- TTFT、稳态 decode、端到端 p50/p95/p99、错误率；
- 统一内存与 swap 峰值、CPU、磁盘/网络；
- 运行时长、温度/节流事件、重试与失败；
- 质量/数值门和对照基线。

任何“提高百分之多少”都要有同环境基线与多次测量。编译/预热时间不能悄悄从一个方案排除而在另一个计入。

### 4.2 先验收正确性

Kernel 优化需与可信 reference 比较多 shape/dtype/边界和梯度；量化需与高精度模型做任务评测；RAG需证据/权限；机器人动作需仿真与安全边界。速度快但结果错不进入性能表。

### 4.3 观测开销

详细 Nsight trace、debug log和每请求 token 记录会影响性能。先用低开销指标找窗口，再在可重复小范围 profile。报告是否启用 profile；不要把带 tracing 结果与无 tracing 基线直接比较。[S38][SX28][SX29]

## 5. 项目一：Nemotron 本地推理服务

### 5.1 前提与目标

该项目适合需要本地 reasoning/agent 模型、OpenAI 风格 API，并希望在 vLLM 与 TensorRT-LLM 之间保留选择的团队。NVIDIA 官方 Nemotron playbook分别覆盖 Nano 与 Super、vLLM 与 TensorRT-LLM、reasoning parser、NVFP4 checkpoint 和内存调整。[SX15] 准入时先选一个明确模型/精度组合，不把“Nemotron 家族”当单一工件；确认模型卡许可、NGC/Hugging Face 访问、Spark 兼容容器与至少一个已知评测集。

若需求只是轻量聊天，应先 Nano；Super 只有在质量收益经评测且容量有余量时采用。不能用参数规模或宣传能力替代本地任务评测。

### 5.2 架构

建议分成入口网关、模型服务、模型缓存、评测作业和观测五部分。模型服务只监听主机回环或容器内部网络；网关提供认证、token 上限、队列、超时和审计；缓存按模型 revision 隔离；评测不与生产流量争抢；指标记录 TTFT、decode、请求长度、拒绝和 OOM。

reasoning parser 是 API 契约的一部分：它把模型输出中的思考/答案或工具字段转换为结构化响应。parser 文件与模型/引擎版本一起固定，不能从浮动 URL 每次下载。客户端必须测试无 reasoning、长 reasoning、tool call、streaming 与异常输出。

### 5.3 容量预算

预算权重、量化 scale、KV cache、parser/服务 Python、引擎工作区、CUDA graph、模型 cache 和日志。Nano 与 Super 差异大，不能共用阈值。先以单请求、业务 p95 输入和短输出加载，记录 `MemAvailable`、swap、服务日志；再逐级加上下文/并发。

磁盘峰值包括原始 checkpoint、NVFP4 checkpoint、容器层和可能的转换/下载临时文件。如果保留 vLLM 和 TensorRT-LLM 两套路径，同一模型可能有两种格式；按文件 manifest 计，不按仓库网页显示的总大小猜测。

### 5.4 版本矩阵

矩阵至少固定 Nemotron 模型 revision、精度、reasoning parser commit/hash、vLLM 或 TensorRT-LLM 容器 digest、chat template、最大上下文、并行度和 API schema 测试版本。切换 vLLM→TensorRT-LLM 是引擎迁移，不是小升级；新建矩阵和基准。

### 5.5 命令原理

实际 `docker pull/run` 从 SX15 当前页面取得。启动骨架强调安全绑定和缓存：

```bash
# 适用前提：IMAGE、MODEL、HOST_CACHE 已由 SX15/模型卡核对；镜像为 arm64。
docker run --rm --gpus all \
  -p 127.0.0.1:8000:8000 \
  -e HF_TOKEN \
  -v "$HOST_CACHE:/root/.cache/huggingface" \
  "$IMAGE" <OFFICIAL-SERVE-COMMAND> <OFFICIAL-MODEL-ARGS>
```

`--gpus all` 触发 NVIDIA runtime；回环绑定阻止直接暴露所有接口；cache 挂载使容器删除后模型保留；`HF_TOKEN` 只从调用环境注入。占位服务命令不能凭另一版 vLLM 文档填写，必须来自同一 playbook/镜像。

### 5.6 验证

第一层验证 `/health` 与 `/v1/models`；第二层固定低温短请求；第三层 reasoning/tool schema；第四层业务集；第五层重启和离线 cache；第六层逐级并发。响应必须记录 model 字段、usage、finish_reason 和结构合法性。若模型回答合理但 parser 产生空字段，也算失败。

### 5.7 性能

分别测普通回答和长 reasoning；后者输出 token 多，会把总延迟看起来变差。报告 TTFT、每 token 延迟、生成总 token 和并发。调 `gpu-memory-utilization`、最大上下文/序列时一次一项。vLLM 与 TensorRT-LLM比较必须同 checkpoint/精度/template和输入；否则只是在比较不同模型。

### 5.8 故障与安全

常见故障：parser 与模型不匹配、NVFP4 kernel/容器版本不匹配、cache 权限、gated token、上下文导致 OOM。先回到官方 smoke，不重装主机 CUDA。reasoning内容可能包含敏感中间信息，API/日志是否返回/保存要按产品策略；不要默认向终端用户暴露完整 reasoning。

### 5.9 迁移与退出

若 Super 在目标上下文和并发下无稳定余量，降到 Nano/更小精度或迁移到更大 GPU。若必须多机，转项目二十二先验证 NCCL。退出时保留模型/许可 manifest、parser、容器 digest、API 契约和评测；删除 cache 前确认可重取和许可仍有效。

## 6. 项目二：TensorRT-LLM 固定模型性能服务

### 6.1 前提与目标

适合模型相对稳定、愿意承担 engine/profile 构建与版本管理、目标是较低延迟或特定 Blackwell 量化的服务。官方 Spark 配方提供 import、quickstart、LLM API、多模态和两机路径。[S15][S47] 若团队需要每天追随上游新模型而没有 engine 验证能力，vLLM 可能更合适。

### 6.2 架构

将“源 checkpoint”“转换后 checkpoint”“engine/cache”“服务定义”分层。构建作业不承载生产流量，输出不可变产物和构建报告；服务只读挂载批准产物。API 网关与服务分离。多机时另有 hostfile、SSH、OpenMPI/NCCL 和每节点容器。

### 6.3 容量预算

除了权重与 KV，TensorRT-LLM 构建过程可能同时读取源权重、写转换产物并申请构建 workspace；磁盘和内存峰值可能高于纯服务。先在小模型/代表性配置测峰值，再估目标。engine 构建失败留下部分目录，不能当有效产物；输出完成标记和 manifest。

上下文、batch、beam、并发、KV 精度和并行配置共同决定 engine/运行容量。不要拿一个为 batch 1 构建的报告外推高并发。

### 6.4 版本矩阵

固定主机 driver、NGC TensorRT-LLM digest、TensorRT-LLM/TensorRT/CUDA版本、模型 revision、转换脚本 commit、build/LLM API 配置、目标架构、量化 recipe、校准数据 manifest和 engine hash。engine 不能脱离矩阵复制。

### 6.5 命令原理

先用同一镜像验证 GPU 与 Python import：[S15]

```bash
# 适用前提：IMAGE 为当前 Spark 官方配方确认的固定 digest。
docker run --rm --gpus all "$IMAGE" nvidia-smi
docker run --rm --gpus all "$IMAGE" \
  python -c 'import tensorrt_llm; print(tensorrt_llm.__version__)'
```

它只证明运行时基础，不证明模型支持。后续 quickstart、转换与服务命令必须来自该容器对应文档。`--ipc=host`、memlock、stack、host network 等官方示例参数逐项保留理由；生产不需要的 host network 可改为显式端口，但改动后重新测试。

### 6.6 验证

构建前验证模型文件 hash；构建后验证产物清单和 engine加载；用 reference 实现对比固定 prompts/token logits或任务输出；测试不同输入长度、batch和停止条件；API 做 streaming/tool/错误契约；重启后从只读产物启动；在无源模型目录情况下验证部署包完整。

数值比较考虑量化容差，但不能只看“生成可读”。结构化输出、领域准确率和拒答都纳入。

### 6.7 性能

用 Nsight Systems 分离 tokenizer、prefill、decode和通信；Nsight Compute针对热点 kernel。先用官方推荐配置，再调整 KV、batch/sequence和量化。构建时间、engine大小、冷启动和稳态性能一起报告。若某自定义插件只提升一个 shape、却让其他 shape fallback，应在分布加权结果中体现。

### 6.8 故障与安全

常见故障是 engine/运行库版本不一致、模型架构未支持、插件加载失败、量化 metadata错误、host cache权限和 API 配置 schema变更。遇到 deserialize/ABI错误时回到原构建容器，不从网上复制随机 `.so`。模型转换执行仓库代码，容器只挂必要目录、无长期凭据。

### 6.9 迁移与退出

升级 TensorRT-LLM 时默认重建 engine并重跑质量/性能；不要假设旧 engine 可读。若模型迭代频率高到每次构建成本不可接受，退出到 vLLM/Transformers。若模型超单机，进入双机 TRT 项目；若延迟已由网络/业务主导，继续 kernel优化收益低，应停止。

## 7. 项目三：NVFP4 模型量化与发布

### 7.1 前提与目标

目标是把明确支持的模型通过 TensorRT Model Optimizer recipe 量化为 Blackwell NVFP4，并由 vLLM 等支持引擎服务。官方 Spark配方覆盖 Qwen MoE 专用/通用 recipe、容器、文件验证和 vLLM服务。[SX03] 量化是模型转换项目，不是启动参数；需要质量所有者和校准数据。

### 7.2 架构

流水线包含源模型镜像、只读原始权重、校准/代表数据、量化作业、产物 registry、质量评测、目标服务和回滚高精度基线。量化作业用独立输出目录，成功后签署 manifest再发布。服务不能直接读取仍在写的目录。

### 7.3 容量预算

磁盘峰值至少考虑原始权重、下载临时、量化输出、容器和评测 cache；保守情况下准备两到三份模型空间。内存峰值由量化工具加载策略、MoE experts、校准 batch和中间张量决定。先用 recipe默认/小校准集 smoke，不能因最终 NVFP4 文件小就低估转换峰值。

### 7.4 版本矩阵

固定 Model Optimizer/容器 digest、recipe准确名称、源模型 revision/hash、校准数据manifest与采样seed、导出名称、目标 vLLM digest、模型配置/tokenizer和评测版本。专用 W4A16 与通用 experts-only W4A4/FP8 KV 等是不同产物，不能同称“NVFP4”。[SX03]

### 7.5 命令原理

官方 playbook 用环境变量选择 recipe、输出名和 vLLM容器。工程脚本应先打印脱敏展开值并检查输出目录为空：

```bash
# 适用前提：值已从 SX03 当前版本选择；OUTPUT_DIR 是本次专用空目录。
: "${RECIPE:?}"
: "${SOURCE_MODEL:?}"
: "${OUTPUT_DIR:?}"
test ! -e "$OUTPUT_DIR" || { echo 'output exists; stop'; exit 1; }
printf 'recipe=%s model=%s output=%s\n' "$RECIPE" "$SOURCE_MODEL" "$OUTPUT_DIR"
```

真正量化命令复用官方容器脚本，不在本分册猜其 Python入口。预检查避免覆盖已有批准模型；HF token在容器运行期注入。

### 7.6 验证

产物验证不止 `ls`：检查 config/tokenizer/权重分片、总大小、每文件hash、量化 metadata与模型架构；目标 vLLM容器加载；固定请求；长上下文/并发；高精度基线任务评测；重启与只读目录部署。若只验证 API 200，量化质量可能已损坏。

### 7.7 性能

比较高精度与 NVFP4：可容纳上下文/并发、TTFT、decode、总吞吐、统一内存、质量。量化可能减少带宽和权重容量，却受解量化/kernel路径影响。MoE仅激活部分专家，参数文件大小、运行计算与cache行为不同；报告模型结构。

### 7.8 故障与安全

常见：recipe与模型不匹配、容器版本低于配方要求、源模型 gated、输出权限、磁盘中途满、vLLM不识别格式。失败产物标 `FAILED` 并隔离；不能增量补几文件后发布。校准数据可能敏感，不写入模型目录/log。清理命令只删本次输出和明确 cache，官方页面的广域示例需人工确认。

### 7.9 迁移与退出

质量下降超业务阈值时，尝试不同支持 recipe/校准，而不是放宽评测；仍不合格则保留 BF16/FP8/AWQ 等经过支持的路径。引擎无法读取时回到官方版本矩阵。发布模型卡同时提供高精度基线引用，未来可重做量化。

## 8. 项目四：推测解码服务

### 8.1 前提与目标

适合已经有稳定 target 服务、decode 是瓶颈、模型存在兼容 EAGLE-3 head或合适 draft模型的场景。官方 TensorRT-LLM Spark playbook提供 EAGLE-3、draft-target、单机和双机路径。[SX04] 没有稳定基线、TTFT占主导或请求很短时，不应先做推测解码。

### 8.2 架构

target负责最终验证，draft/EAGLE预测候选；服务统计接受率、draft长度、验证开销和输出。单一API前面仍有网关。双机大型 target还包含 OpenMPI/NCCL；draft与target模型文件在两节点一致。

### 8.3 容量预算

推测解码会增加 draft权重、额外 KV/工作区和配置，可能减少可服务并发。容量表同时测 target-only和 speculative。双Spark的总内存不是零成本合并；模型切分、通信buffer和每节点系统余量分别估算。官方说明某些大型模型因权重、KV和EAGLE head超过单机而需要两机。[SX04]

### 8.4 版本矩阵

固定 target/draft/EAGLE模型 revision、匹配声明、TensorRT-LLM容器、配置文件、tokenizer、draft token数、并行和采样。target tokenizer不一致会让候选无意义或错误；不能随意组合相似家族。

### 8.5 命令原理

实际 JSON/YAML配置与server命令取自 SX04 同版本。工程脚本在启动前校验两模型目录和配置hash；双机先运行：

```bash
# 适用前提：已经按官方双机配方创建容器和 hostfile。
docker exec -it "$TRTLLM_MN_CONTAINER" \
  bash -c 'mpirun -np 2 hostname'
```

这只验证MPI启动，不证明NCCL/模型；随后跑collective和官方服务smoke。不要把root MPI放在不受信网络。

### 8.6 验证

用相同target、采样和输入比较开启/关闭推测解码的输出分布/质量；确认 API schema、停止序列和最大长度；记录接受率和实际 target验证token；低接受率场景可能无收益。故意提供不适合draft的领域输入，确认仍正确而只是变慢。

### 8.7 性能

按输入/输出长度分桶报告，不能只给总体平均。推测解码主要改善decode，不一定改善prefill；长prompt短输出收益小。调draft长度时同时看接受率、额外内存、并发和尾延迟。双机还要看collective。

### 8.8 故障与安全

模型不匹配、配置 schema变化、draft下载不完整、两节点hash不同、worker退出都可能失败。服务日志不要记录敏感完整 reasoning。缓存清理精确到目标模型；官方示例中的 `models--*gpt-oss*` 通配清理不适合共享cache直接执行。

### 8.9 迁移与退出

若目标流量接受率低、吞吐/延迟收益小于运维成本，关闭推测解码回 target-only；这是成功退出，不是失败。若单机无余量而双机通信/可靠性不达标，迁移更大单GPU或数据中心。保留基线配置使功能可一键关闭。

## 9. 项目五：llama.cpp 与 GGUF 离线服务

### 9.1 前提与项目边界

本项目面向需要轻依赖、可审计源码、GGUF 量化模型、离线运行和 OpenAI 风格接口的个人或团队。NVIDIA Spark 官方配方明确给出 GB10 的 CUDA 构建参数、示例模型、`llama-server`、健康检查和 MTP 路径。[S20] 项目准入必须确认：模型有合法 GGUF 来源或可追溯转换链；磁盘容纳模型、下载临时和编译产物；CMake/clang/CUDA版本与官方配方一致；客户端能接受 llama.cpp 实现的 API 差异。

“任何 GGUF 都支持”只代表格式解析与容量可能性，不代表模型质量、chat template、多模态投影、MTP或工具调用都成立。每个模型建立独立支持卡。社区发布的量化权重必须核对源模型、转换工具和文件哈希；没有 lineage 的 GGUF 仅用于隔离实验。

### 9.2 架构与目录

源码和 build 在 `/srv/dgx/projects/llama-cpp/<commit>`，模型在只读 `/srv/dgx/models/gguf/<model>/<revision>`，服务日志和配置分开。服务进程以非特权用户运行，仅写日志/cache；监听回环，由网关或 SSH 隧道访问。若模型用 mmproj，多模态投影文件和主模型作为同一发布单元。

构建产物不是长期唯一资产：保存源码 commit、CMake cache摘要、编译器/CUDA版本和构建日志，才能重建。可将构建封装到 ARM64 容器，但 GPU运行仍需主机 driver与 NVIDIA runtime。

### 9.3 容量预算

GGUF文件大小近似权重磁盘/映射量，但运行还有 KV cache、计算 buffer、并发 slots、prompt cache和服务进程。默认最大上下文可能为模型标称极大值，导致不必要预留；显式设置业务需要的 `--ctx-size`。先测单slot/p95上下文，再增加并发。

下载时 Hugging Face cache可能保留 snapshot与目标文件，磁盘峰值大于一个GGUF。若用 `-hf` 自动管理，记录实际缓存路径和revision；生产更适合预下载、校验、只读发布。编译约占较小空间，但多commit/build会累积，设保留策略。

### 9.4 版本矩阵

固定 llama.cpp commit而非浮动 main，记录 `llama-server --version`；CMake、clang、CUDA、`CMAKE_CUDA_ARCHITECTURES=121a-real`；GGUF文件hash、量化类型、源模型revision、tokenizer/chat template metadata、mmproj、服务参数。若上游改变 CLI 参数，升级通过契约测试而不是直接替换二进制。[S20][S50]

### 9.5 构建与命令原理

官方核心配置如下，执行前以 S20 当前页面复核：[S20]

```bash
# 适用前提：依赖已按官方配方安装；当前源码已 checkout 到批准提交。
cmake -B build \
  -DGGML_NATIVE=ON \
  -DGGML_CUDA=ON \
  -DGGML_CURL=ON \
  -DGGML_RPC=ON \
  -DCMAKE_CUDA_ARCHITECTURES=121a-real
cmake --build build --config Release --target llama-server -j"$(nproc)"
```

`GGML_NATIVE`允许本机 CPU优化，不适合把同一二进制宣称通用ARM；`GGML_CUDA`启用GPU backend；`GGML_CURL`支持网络/HF能力；`GGML_RPC`为上游RPC功能编译入口，若项目不用仍要评估暴露面；`121a-real`生成针对GB10的实际架构代码。构建后先 `--version`、`--help`，参数以该二进制为准。

服务骨架：

```bash
# 适用前提：MODEL_FILE/hash 已批准；参数在当前 --help 中存在。
exec ./build/bin/llama-server \
  --model "$MODEL_FILE" \
  --host 127.0.0.1 \
  --port 30000 \
  --ctx-size "$CTX_SIZE"
```

`exec`让服务管理器正确跟踪PID/信号；回环绑定减少暴露；显式上下文建立容量契约。GPU offload参数随版本/模型变化，按官方当前配方和帮助设置，不在脚本中沿用未知旧默认。

### 9.6 验证设计

构建验证包括编译日志无意外CPU-only、服务日志识别CUDA/GB10、模型加载和health。功能用固定普通对话、中文、长提示、JSON、tool/multimodal（若声称支持）；对 GGUF 与源高精度模型做质量对照。API测试健康、模型列表、chat/completions、stream取消、超长错误和并发。

文件映射会让冷/热启动差异明显：重启服务但OS cache热不是完整冷启动；重启主机/清洁测试另行记录。不要在共享机为造冷启动频繁清全局页缓存。

### 9.7 调优方法

调上下文、slots、batch、线程、GPU层/全offload、KV精度和prompt cache。一次只变一项，报告TTFT与decode。CPU tokenizer/采样可能成为瓶颈；Nsight Systems或进程CPU判断。量化更小可提高容量，但不同Q4/Q5/Q8类型质量和kernel不同。

MTP只在模型明确支持时启用，记录接受率与额外内存。若默认四并发导致内存紧张，先减少slots而非让swap介入。线程数不是越多越快，混合P/E核和其他服务需要余量。

### 9.8 故障、安全和维护

`no kernel image`优先检查架构参数与CUDA；模型加载失败查hash/格式/分片；乱码或拒绝停止查template/tokenizer；连接拒绝查仍在加载/进程退出；OOM降低上下文/slots。源码构建依赖和模型均是供应链，固定来源与hash。`--host 0.0.0.0`只在有网关/防火墙时使用。

服务升级采用并行目录/端口：新commit构建、加载同模型、契约/质量/性能通过，再切入口；旧二进制保留回滚窗口。不要在正在服务的源码树原地 `git pull && cmake --build`。

### 9.9 迁移与退出

当需要高并发连续批处理、复杂分布式或官方企业生命周期，转 vLLM/TensorRT-LLM/NIM；当只需个人离线和易迁移，GGUF是良好退出格式。退出时保存模型hash、源 lineage、服务参数和评测，不必备份可重建 build目录。

## 10. 项目六：Ollama、Open WebUI 与 LM Studio 桌面服务

### 10.1 前提与产品选择

三者解决不同层：Ollama负责模型管理与HTTP API；Open WebUI提供浏览器交互；LM Studio/llmster提供另一种模型下载、加载、SDK/API与可选LM Link。NVIDIA分别发布 Spark 配方。[S21][S22][SX16] 项目先决定是否只要本机个人使用、局域网团队使用、还是远程SDK服务；后两者需要正式身份和入口治理。

选择规则：已围绕 Ollama模型库/Modelfile与Open WebUI集成则用Ollama；需要LM Studio客户端/SDK工作流可评估llmster；需要最小自建可控API则考虑llama.cpp。不要三套同时常驻同一大模型造成重复内存/磁盘。

### 10.2 架构

个人模式：后端仅localhost，UI经本机或Sync隧道。团队模式：认证反代→WebUI→独立模型API，WebUI数据库持久卷；模型API不直接用户可达。LM Link引入第三方连接面，需阅读当前配方/条款并纳入信任边界。

管理员首次注册在封闭网络完成。WebUI数据（用户、聊天、配置）与Ollama模型目录分开备份。若容器内WebUI访问主机Ollama，连接地址按官方配方，不能用容器内 `localhost` 猜测。

### 10.3 容量预算

Ollama模型仓库可能保留多个tag/量化；OpenWebUI镜像和持久数据库；LM Studio模型目录另有副本。先列全部模型及大小，设个人/团队配额。运行容量以实际加载模型、上下文、并发和后端日志测。UI上传附件/RAG会额外占磁盘。

模型下载中断、升级迁移和数据库备份需要临时空间；保持系统OTA余量。团队聊天日志的增长与模型cache不同，不能作为“可重下缓存”随意删除。

### 10.4 版本矩阵

固定Ollama版本、模型tag/digest或实际blob manifest、Modelfile、OpenWebUI image digest和数据库schema、LM Studio/llmster版本、API客户端SDK版本。模型名字如 `qwen...` 仍需记录具体manifest；同名tag可能更新。

### 10.5 命令与原理

安装以官方 S21/SX16 为准。运行后用只读API验证：[S51]

```bash
# 适用前提：Ollama 已按官方 Spark 配方安装并运行。
systemctl status ollama --no-pager
curl -fsS http://127.0.0.1:11434/api/tags
```

远端访问使用隧道而非改变监听到所有网卡：

```bash
# 适用前提：在可信客户端执行；Spark SSH 可达。
ssh -N -L 11434:127.0.0.1:11434 <user>@<spark-ip>
```

隧道将客户端本地端口映射到Spark回环；关闭SSH即撤销。OpenWebUI的官方容器/Sync自定义应用命令保持固定image和volume；不能把临时管理员密码写脚本。

### 10.6 验证

后端：版本、tags、拉小模型、一次generate/chat、GPU日志、重启模型仍在。UI：管理员、普通用户、会话、模型选择、附件限制、注销和备份恢复。网络：未经认证无法访问；隧道关闭不可达；团队网关TLS。SDK：JavaScript/Python/Bash分别用固定请求验证超时、stream和错误。[SX16]

### 10.7 性能

UI延迟分成浏览器/网关、后端TTFT和decode。先直接API测后端，再UI；否则把UI网络慢误判模型。调模型量化、上下文和并发，避免多个后端同时加载。桌面显示/浏览器也占UMA，长期服务可无头访问。

### 10.8 故障与安全

模型不在GPU运行、API可达但UI连不上、容器地址错误、volume权限、管理员抢注、数据库升级失败是常见问题。查看Ollama/systemd和容器日志；不通过重装全系统解决。UI能执行web/RAG工具时增加SSRF与恶意文档风险；禁用不用功能。

对外共享模型可能违反模型许可或泄露prompt；聊天数据库含敏感内容。备份加密、访问审计和删除流程。LM Link/Tailscale等第三方连接要有组织批准。

### 10.9 迁移与退出

团队负载超桌面UI能力时，保留OpenAI API契约迁移到vLLM/NIM；聊天数据按平台导出能力/保留策略处理。退出Ollama前记录模型manifest和Modelfile；删除UI volume前做应用一致性导出与恢复演练。

## 11. 项目七：PyTorch 全量、LoRA 与 QLoRA 微调流水线

### 11.1 前提与训练设计

官方Spark配方提供3B全量、8B LoRA、70B LoRA/QLoRA以及多机资产。[S16][SX22] 项目先定义目标行为、数据许可、基线评测和允许训练方法；不能先选70B只是因为设备宣传能容纳。首次工程采用3B全量或8B LoRA小数据完成checkpoint恢复，再扩大。

全量更新所有参数，优化器/梯度/激活开销大；LoRA只训练低秩模块；QLoRA增加低比特base与量化kernel依赖。三者是不同实验，不在同一结果表只写“fine-tuned”。

### 11.2 架构

流水线分数据构建、容器训练、checkpoint registry、离线评测、导出与服务验证。训练容器只读数据、读写本次checkpoint/log；token通过secret；TensorBoard只在隧道访问。数据manifest与训练config随产物发布。

训练脚本从官方assets固定commit复制到项目，修改形成review diff；不要在clone的唯一文件上手改又无法说明差异。多机另建配置，不让单机脚本隐式判断节点数。

### 11.3 容量预算

预算权重、梯度、优化器、激活、temporary、DataLoader/pinned/page cache、checkpoint序列化和日志。有效batch=微batch×累积×数据并行度；序列长度/packing决定token负载。保存checkpoint可能是峰值，必须纳入。

磁盘含源模型cache、多generation checkpoint、TensorBoard、最终导出。先定义保留策略，训练中不因磁盘满损坏latest。数据读取与GPU共享UMA，worker/prefetch从小测。

### 11.4 版本矩阵

固定NVIDIA PyTorch image digest、torch/CUDA、官方脚本commit与本地diff、base模型/tokenizer revision、PEFT/量化依赖、数据manifest、seed、dtype、batch、序列、累积、checkpointing、LoRA target/rank/alpha、optimizer/scheduler和输出格式。

把默认值也写出。脚本升级可能改变默认 `output_dir`、保存频率或模型名；不依赖隐式。

### 11.5 命令原理

官方8B LoRA脚本的运行形式：[S16]

```bash
# 适用前提：已按当前官方配方进入PyTorch容器、完成模型许可/HF鉴权；
# 当前目录是固定提交的assets或受审查副本。
python Llama3_8B_LoRA_finetuning.py \
  --dataset_size 100 \
  --num_epochs 1 \
  --batch_size 2 \
  --output_dir /workspace/checkpoints/smoke
```

小数据/一epoch用于链路smoke，不产生可交付模型；显式输出确保产物落持久卷。正式参数来自配置评审。运行前打印可训练参数；运行后检查输出不是空目录。

### 11.6 验证

环境smoke矩阵乘；数据smoke人工解码样本/label；训练smoke forward/backward/update、loss有限；checkpoint保存；新容器恢复并继续；adapter加载对base产生差异。功能评测用未训练数据，含安全/通用回归。

恢复等价测试：连续N步与中途保存/恢复N步比较step、学习率、数据顺序和指标。若只保存adapter无法恢复optimizer，应明确“推理产物”而非“续训checkpoint”。

### 11.7 性能

报告tokens/s、step p50/p95、数据等待、checkpoint时间和峰值UMA。OOM顺序：停无关服务、减微batch、开gradient checkpoint、调累积、减序列、改LoRA/QLoRA；每次记录方法变化。不能用清page cache维持每step。

Profile显示DataLoader空洞再调worker；显示attention/GEMM热点再考虑precision/kernel。多机只在单机稳定后。

### 11.8 故障与安全

常见：gated 401、cache root权限、ARM64 wheel缺失、bitsandbytes/量化kernel、labels全mask、NaN、输出未保存、恢复丢optimizer。按层缩小；不 `sudo pip` 污染主机。训练数据和checkpoint可能含隐私/记忆，限制访问与外送。

`docker group`、HF token、`trust_remote_code`与下载脚本都是安全边界。训练日志不打印样本全文/secret。模型发布附许可和数据声明。

### 11.9 迁移与退出

训练时间超窗口、全量状态无余量、目标依赖不支持时迁移多GPU服务器/云；保留标准HF checkpoint或adapter、tokenizer和manifest。若LoRA已达质量，不为了“全量更高级”继续。项目终止也保留基线、失败证据和可删除数据清单。

## 12. 项目八：NeMo AutoModel 配方化微调

### 12.1 前提与定位

适合希望使用NVIDIA NeMo AutoModel、预配置ARM64/Blackwell recipe、结构化checkpoint和未来扩展的团队。官方配方包括容器、LoRA/QLoRA示例、checkpoint结构和发布到Hub。[S17] 它不是“无需理解训练”；仍需数据、配置、评测和恢复所有者。

### 12.2 架构

以NGC NeMo AutoModel容器为不可变运行环境；项目只保存配置/override和必要脚本；模型cache、数据、checkpoint外挂。recipe上游原件只读，本地复制后改。训练/评测/发布是不同作业身份；发布token不进入训练容器。

### 12.3 容量预算

按模型、PEFT/QLoRA、packed sequence、batch、step和checkpoint状态预算。NeMo checkpoint可含model、optim、rng、dataloader、scheduler；比仅adapter大。验证保存时磁盘/内存峰值。容器镜像和多个recipe模型cache计入。

### 12.4 版本矩阵

固定 `nemo-automodel` digest、NeMo/torch/CUDA、recipe YAML hash、finetune脚本commit、override、base model、HF token scope、数据、checkpoint schema。官方示例容器tag会更新，不能只写 `26.xx` 模糊值。

### 12.5 命令原理

官方流程进入 `/opt/Automodel`，以 `-c` recipe并用CLI override模型、packed size和max steps。[S17] 工程上将最终配置导出到运行目录。占位骨架：

```bash
# 适用前提：容器与recipe来自同一S17版本；模型许可已接受。
python3 examples/llm_finetune/finetune.py \
  -c <APPROVED_RECIPE.yaml> \
  --model.pretrained_model_name_or_path <MODEL_HANDLE> \
  --packed_sequence.packed_sequence_size <SIZE> \
  --step_scheduler.max_steps <STEPS>
```

每个override改变真实实验；不能把示例20步结果当模型质量。命令保存在不含token的run manifest。

### 12.6 验证

检查训练完成标志和checkpoint实际结构，`LATEST`链接指向存在且完整目录；新容器从该checkpoint加载；验证rng/optimizer/step；基础与adapter任务评测。若发布Hub，先到私有测试repo，下载后再加载，验证发布包完整。

### 12.7 性能

recipe提供合理起点。调packed size、microbatch、checkpointing、LoRA/QLoRA。测每step实际token、数据等待和保存。NeMo抽象可能隐藏底层torch瓶颈，使用框架日志/Nsight而非猜。

### 12.8 故障与安全

官方故障表提到nvcc PATH、用户级uv、driver/runtime、OOM、ARM64包、gated token。[S17] 先按容器预期修，不在主机重装CUDA。源码补包固定commit/构建日志；状态标实验。Hub发布会把模型带出本地，需数据/许可审批。

### 12.9 迁移与退出

标准HF可用的导出使模型迁移推理引擎；NeMo专用checkpoint要保存转换工具。若recipe不覆盖目标架构/依赖，评估原生PyTorch或更大NVIDIA平台。退出时保留recipe、最终解析配置、checkpoint manifest和评测。

## 13. 项目九：Unsloth 快速参数高效微调

### 13.1 前提与架构

NVIDIA 官方 Unsloth 配方在 Spark 上使用 PyTorch 容器、安装依赖并执行训练验证，随后允许替换模型、数据和参数。[SX01] 它适合追求较少脚本和更快PEFT迭代的研究团队；若目标是严格企业支持或复杂多机，先确认依赖边界。

架构采用官方PyTorch基础镜像，在项目层安装固定Unsloth版本/commit；数据只读、cache/checkpoint持久。训练测试脚本从playbook固定提交复制并审查。不要在主机Python安装一套、容器又安装另一套。

### 13.2 容量与版本

预算基础模型、量化权重、LoRA状态、激活、数据cache和checkpoint。所谓“省内存”必须在相同模型/序列/batch下测；不能拿QLoRA与全量训练直接宣称框架提速。版本矩阵固定NVIDIA PyTorch digest、torch/CUDA、Unsloth/Transformers/PEFT/TRL、模型/tokenizer、数据和脚本。

Unsloth上游迭代快，pip无上限安装容易在下次build改变。解析依赖后锁哈希；若ARM64没有wheel而源码编译，保存构建log并跑全部smoke。

### 13.3 命令与验证

具体容器和安装命令来自 SX01。工程上先用官方测试脚本原样通过，再改一个维度。训练脚本应打印设备、dtype、可训练参数、有效batch、序列和保存路径。验证一个forward/backward、loss有限、adapter文件、重新加载、基线/微调差异、独立评测和恢复能力。

如果脚本默认只保存adapter，明确无法等价续训的状态。若需要续训，保存optimizer/scheduler/rng或使用框架支持的完整checkpoint。

### 13.4 性能、故障与安全

比较原生官方PyTorch脚本与Unsloth时固定模型/量化/数据/token数；分开安装/编译、首step、稳态和保存。OOM先调微batch/序列/checkpointing；出现自定义kernel错误回到支持版本。避免为了让依赖安装成功升级整个基础容器。

训练数据、HF token与模型许可同PyTorch项目。第三方加速代码具有供应链风险；固定来源、review安装脚本、不授予主机root/广域mount。若优化结果无法通过正确性或维护成本高，退出到S16官方脚本/NeMo。

### 13.5 迁移与退出条件

adapter应导出为目标推理引擎可读的标准格式，并记录base revision。若目标模型/量化不在Unsloth支持范围、ARM64依赖长期需补丁、多机需求出现，停止继续patch，迁移LLaMA Factory、原生PyTorch、NeMo或集群。保留训练config与质量基线。

## 14. 项目十：LLaMA Factory 配置驱动微调与导出

### 14.1 前提与价值

官方配方覆盖Spark虚拟环境、CUDA 13 PyTorch、源码安装、训练配置、微调、推理和生产导出。[SX02] 它适合需要通过配置切换模型、数据、SFT/PEFT和UI/CLI的团队。便利配置不消除底层依赖和数据验证。

### 14.2 架构

推荐在项目专用venv或容器内运行，不混用系统Python。仓库固定commit；训练YAML进Git；dataset info和本地数据manifest分开；cache/checkpoint/export外挂。Web UI若使用只绑定localhost，经隧道；生产训练优先CLI以便记录。

### 14.3 容量预算

训练方法、模型、量化、cutoff length、batch、累积和预处理worker决定UMA。导出/合并可能同时加载base+adapter并写完整模型，磁盘/内存峰值另算。保留原adapter，避免只有合并产物。模型下载和export目录不要相同，防覆盖cache。

### 14.4 版本矩阵

固定LLaMA Factory commit、Python/torch/CUDA、Transformers/PEFT/Accelerate/量化依赖、模型/tokenizer、template、dataset registration、训练YAML、导出配置和目标引擎。配置schema随版本变化，旧YAML在新commit先dry validation。

### 14.5 命令原理与验证

具体 `llamafactory-cli train/chat/export` 或当前入口由 SX02 的同版本说明提供；不要凭旧博客混用。执行前保存解析后的YAML和环境。验证数据预览、可训练参数、短训练、checkpoint、chat加载、export文件清单、目标引擎加载与独立评测。

训练UI显示完成不等于产物完整；检查exit code、日志、文件hash。导出后tokenizer/template必须随模型发布。

### 14.6 性能、故障与安全

UI层不是性能瓶颈核心，底层仍是torch/数据。比较相同token负载。常见故障：venv没激活、错误CUDA wheel、dataset字段映射、template不匹配、量化包ARM64、export OOM。逐层回退到官方环境/小数据。

Web UI能读写数据/启动训练，是高权限应用；不公开端口。上传数据做类型/大小/权限限制。配置可包含路径/token占位，提交前secret scan。

### 14.7 迁移与退出

若团队配置管理成熟，LLaMA Factory可作为实验前端；生产训练仍把最终配置转成可审计作业。模型架构不支持或需要深度自定义时转原生PyTorch/NeMo。退出时保留标准adapter/合并模型、配置schema版本和评测。

## 15. 项目十一：AI Workbench 可复现 RAG 应用

### 15.1 前提

官方配方在Spark安装AI Workbench、克隆agentic RAG项目、配置API key并启动应用。[S18] 本项目目标不是单次问答，而是构造可移植的项目容器、明确本地/外部依赖并形成检索质量门。先决定是否允许云API；若要求完全本地，替换embedding/LLM并验证无外连。

### 15.2 架构

AI Workbench项目由Git和`.project/spec.yaml`定义容器，host mount保存文档/索引，敏感变量在每个location配置。[S40][S41][S42] 应用层包括解析、chunk、embedding、向量库、retriever/reranker、LLM和UI。每层写版本；vector store不直接暴露用户网。

Workbench管理方便但不是安全豁免：project secret值可能以未加密形式存在context运行时目录，context磁盘与账户保护必需。[S43]

### 15.3 容量预算

模型权重、embedding/reranker、向量索引、文档page cache和应用容器共享UMA。先用1%代表数据测chunk数/索引大小，再外推；索引重建需旧/新双份空间。API外部模型减少本地权重，但引入带宽、费用、隐私和可用性。

### 15.4 版本矩阵

固定Workbench版本、项目commit、base image digest、spec、解析器、chunk参数、embedding revision/维度/归一化、向量库schema、reranker、LLM/revision/template、数据manifest和评测集。换embedding必须新索引，禁止混向量空间。

### 15.5 命令原理

安装/clone/secret/launch按S18。工程上使用Workbench CLI/UI导出的项目状态，不在容器内手工pip后不提交配置。secret key名可以进入spec，值不进Git。host mount目标固定，换location时先创建源目录和权限。[S42]

### 15.6 验证

基础：项目build/start、UI、索引一文档、已知问答。检索：recall@k、rerank、无答案、冲突版本。生成：答案事实、引用ID合法、超长。安全：租户ACL、恶意文档指令、上传畸形文件、无权访问。恢复：新location clone、配置secret、从数据/索引备份恢复。

### 15.7 性能

trace分 embedding、search、rerank、LLM prefill/decode。不要只优化LLM。批量索引与在线服务分时/限额；chunk/k/上下文共同影响TTFT和质量。评估缓存命中与跨用户隔离。

### 15.8 故障与安全

常见：Docker未ready、API key缺失、base image无arm64、host mount、索引/embedding版本不匹配、外部API超时。先看Workbench/container日志和项目状态。RAG文本不可信；工具和secret不进入检索上下文。日志默认不保存完整敏感文档。

### 15.9 迁移与退出

Workbench的价值是spec+Git可迁移location；在另一ARM64/数据中心先重建并跑相同评测。若向量库/数据增长超本机，拆到外部受控服务；若完全离线无法满足依赖，暂停而非隐式出网。退出保留原文、manifest、配置和评测；索引可重建。

## 16. 项目十二：文本到知识图谱与 Graph RAG

### 16.1 前提

NVIDIA官方txt2kg配方包含多服务、可选Ollama、文档上传、图谱生成/可视化/查询和清理。[SX20] 适合关系探索、多跳问答和可视化原型。准入需定义实体/关系ontology、来源、冲突和谁能批准写入图；不能把LLM抽取当事实数据库。

### 16.2 架构

原文库→解析/chunk→实体关系抽取→规范化/消歧→图数据库→可视化/query→LLM解释。每个节点/边带文档ID、片段、时间、抽取模型和置信度。应用多容器网络只暴露UI，图数据库/模型API内部。Ollama若使用独立持久模型目录。

### 16.3 容量预算

文本、embedding/LLM、图数据库、索引、WAL和UI共享磁盘/内存。抽取可能对每chunk生成大量候选；高密图边数爆炸。先设每文档/实体关系上限、批次和失败队列。图数据库备份需一致性快照，不能只复制运行中文件。

### 16.4 版本矩阵

固定txt2kg commit/compose images、抽取LLM/temperature/prompt/schema、embedding（若有）、ontology版本、图数据库/schema、原文manifest、实体规范化代码和查询模板。prompt变化等同抽取器版本变化，需新批次/迁移。

### 16.5 命令原理

clone和服务启动采用SX20当前compose。启动前审查compose端口、volume、env和image架构；复制 `.env.example` 时只填secret引用。停止与“删除volume”分离：普通rollback只停止容器，删除图volume必须有备份和明确审批。

### 16.6 验证

用小金标准文档手工标注实体/边，测precision/recall、来源回链、同名消歧、否定/时间关系；查询多跳与无证据；UI只展示授权图。故意上传含prompt injection/错误关系文档，检查不会执行工具/覆盖ontology。

### 16.7 性能

分解析、LLM抽取、规范化、写图、查询、可视化。批量LLM提高吞吐但输出解析失败影响多样本；有限batch和逐样本ID。图查询慢先看schema/index/查询计划，不盲目换大模型。

### 16.8 故障与安全

常见：compose某服务未ready、模型未拉、图DB凭据/volume权限、schema变化、JSON抽取失败。健康依赖按顺序；失败chunk可重试且幂等，不能重复插边。图中可能含敏感关系，访问控制和审计强于普通demo。

### 16.9 迁移与退出

当图规模/多用户超本机，导出开放图格式/数据库备份和ontology，迁移专用图平台；保留provenance。若评测表明向量RAG足够且图维护成本高，退出图谱方案。删除项目时分别处理原文、图、模型cache和volume。

## 17. 项目十三：ComfyUI 可视化生成工作台

### 17.1 前提、用户和成功定义

官方配方在Spark上创建Python环境、安装CUDA PyTorch、克隆ComfyUI、下载checkpoint、启动服务并运行模板workflow。[SX05] 这个项目不是简单“启动网页”，而是建立一个可交接的视觉生成工作台。成功定义应包含：批准的基础模型能在GPU运行；指定workflow可重复导入；输出落入持久目录；普通用户不能安装任意custom node；远程访问有认证；升级能回滚。

使用者可分为工作流设计者和只运行模板的用户。设计者可改节点/模型，权限高；普通用户只提交参数/素材。若不区分，任何用户可通过custom node执行Python，等同远程代码执行。

### 17.2 架构与信任边界

推荐把ComfyUI源码、Python环境、模型只读库、custom node白名单、输入隔离区、输出发布区分开。Web服务绑定localhost或受控应用网，入口代理负责认证、上传大小、并发和超时。输入上传先扫描/验证再移动到工作目录；输出从运行目录复制到发布目录，避免用户猜路径读取其他任务。

Workflow JSON是代码/配置资产：固定每个节点类型、模型文件hash、随机seed默认、输入/输出schema和ComfyUI commit。custom node以独立清单记录仓库、commit、license、安装依赖与权限；默认拒绝自动更新。

### 17.3 容量与存储预算

视觉工作流可能同时加载text encoder、DiT/UNet、VAE、ControlNet、多个LoRA和upscaler。每增加节点不一定立即卸载旧模型。容量表按模板实测，不按基础checkpoint大小。分辨率面积与batch会快速增长；高分辨率修复常同时保留低分辨率/中间latent。

存储包含checkpoint、VAE、LoRA、ControlNet、临时预览、最终图和用户上传。模型库可只读共享，输入/输出按用户或任务隔离。设置输出保留期和配额；EXIF/PNG metadata可能含prompt、workflow和敏感信息，发布前决定是否保留/清除。

### 17.4 版本矩阵与模型注册

固定ComfyUI commit、Python/PyTorch/CUDA、各custom node commit、workflow JSON hash、每个模型/LoRA/VAE文件hash、采样器/调度器、默认分辨率与输出格式。不要只记录UI里显示的模型文件名；同名文件可不同。

模型注册流程先在隔离环境加载、检查许可/来源/hash，运行一张golden prompt并人工/自动审查，才进入只读模型库。新模型不是把文件拖进目录即可上线。

### 17.5 命令原理与启动

环境和启动命令从SX05同版本取得。工程上由systemd/compose调用固定Python解释器和源码目录，设置工作目录、用户和回环监听；不从交互shell激活venv后靠历史运行。启动前脚本检查workflow引用的所有模型文件与hash。

健康验证不仅curl根页，还通过API队列提交一个极小模板，等待历史记录和输出文件。若当前ComfyUI API随版本变化，契约测试随commit固定，不能依赖网页DOM。

### 17.6 验证体系

环境验证GPU/PyTorch；模板验证节点加载、无missing node、输出可解码、尺寸和色彩正确。质量验证固定seed/prompt/参数，与批准基线做感知/人工检查；升级不一定像素hash相同，定义容差和明显失败（全黑、噪声、错误主体）。安全验证恶意文件名、超大图、畸形图片、未经批准node和越权路径。

重启验证队列策略：正在生成任务是否失败、是否可重试、重复是否产生两份。备份恢复验证workflow/custom node清单/模型manifest/用户配置，模型可由内部仓库重取。

### 17.7 性能调优

以每模板“首张时间、稳态秒/张、峰值UMA、失败率”报告，包含分辨率、steps、batch和组件。先找最慢节点；不要仅提高全局batch。VAE decode、upscale、ControlNet和custom Python可成为瓶颈。

对于多用户，采用有界队列和单/少量并发；一次高分辨率任务可挤占其他服务。可把预览降分辨率、最终渲染单独队列。清理内存优先结束/重启工作进程而非循环清系统page cache。

### 17.8 故障与安全

常见故障：PyTorch wheel不是CUDA/ARM64、模型路径、custom node缺依赖、workflow schema变化、VAE不匹配、输出权限、端口冲突。先用官方无custom node模板；再逐个加节点。若某node要求编译x86-only扩展，标实验或替换。

WebUI不公开公网；custom node等同第三方代码，禁止在线一键安装到生产；服务账号无sudo/Docker socket/SSH key。输入图可能包含隐私，输出和prompt metadata按政策。模型许可尤其是人像/风格/商用限制必须记录。

### 17.9 迁移与退出

当多人并发、高可用或模型库治理超桌面能力，迁移集中式图像服务/更大GPU；核心资产是workflow JSON、模型manifest、custom node lock和golden评测。若业务只需固定模板，将UI退为后台API/任务服务，减少攻击面。退出时先导出workflow/用户数据，再精确停止服务；不删除共享模型库。

## 18. 项目十四：FLUX.1 DreamBooth LoRA 多概念微调

### 18.1 前提与伦理边界

官方Spark配方覆盖FLUX.1-dev多概念DreamBooth LoRA、数据准备、训练和微调前后ComfyUI对比。[SX06] 项目前提不只是GPU：必须拥有训练图像/人物/品牌/风格授权，明确模型许可与输出用途，准备不参与训练的评测提示和图像。

成功标准包括目标概念可控出现、非目标能力不过度退化、训练样本不被简单复制、LoRA可独立加载/卸载、产物和数据可追溯。只用训练prompt看相似图不能证明成功。

### 18.2 架构

流水线：原始授权数据→去重/质量筛选→caption与概念token→训练配置→LoRA checkpoint generations→ComfyUI基线/候选对比→模型卡/发布。训练与推理容器可不同，必须验证格式交接。基础模型只读、LoRA单独输出，不在训练中覆盖base。

数据目录按概念分组，manifest含文件hash、授权、caption和split。输出包括训练log、样例grid、配置、seed、LoRA hash。评测器不知道候选身份做盲选更可靠。

### 18.3 容量预算

FLUX推理可能同时加载DiT、CLIP、T5和autoencoder；训练再加梯度、优化器和激活。LoRA虽减少可训练状态，基础组件仍常驻。先用官方默认数据/分辨率smoke，测训练step和保存峰值，再替换业务数据。

磁盘包含基础模型cache、Docker build、数据、多个LoRA checkpoint、样例输出。图像小文件也消耗inode。checkpoint按最近/里程碑/最佳保留，不无限每N步。ComfyUI和训练不要同时加载一套大模型除非容量实测。

### 18.4 版本矩阵

固定Spark playbook commit、训练/推理Dockerfile与image digest、FLUX base revision、文本encoder/VAE、训练脚本commit、LoRA rank/alpha/target、optimizer、分辨率、batch/累积、caption、概念token、seed和数据manifest。微调前/后UI必须同base与采样配置。

配方提到某些可忽略的 `torchaudio` import错误，仅在官方指定上下文判断；出现其他import错误不能一律忽略。把已接受warning精确匹配，未知错误导致停止。

### 18.5 命令与状态变化

clone、模型下载、Docker build/run与训练触发采用SX06。工程脚本把下载、baseline、train、candidate inference分成可重入stage，每stage写 `COMPLETED`和manifest。失败stage不推进；重新运行不会覆盖已批准输出。

token通过运行时secret；训练容器只写本次output。Docker build context审查，避免把原始训练图和token打进镜像层。ComfyUI只挂候选LoRA只读。

### 18.6 验证

数据验证重复、损坏、caption与授权；训练验证loss有限、梯度/更新、checkpoint；推理验证LoRA强度0等于base、增加强度目标概念增强、不同seed/场景泛化。隐私验证近邻/样本复制；退化验证人物之外的一般prompt。

生成质量主观，建立成对盲评和自动辅助指标，保存评审记录。模型卡写最优checkpoint不是只按最低train loss，结合验证图和安全评审。

### 18.7 性能调优

测step秒、图像/step、峰值内存、checkpoint时间。OOM先减batch/分辨率、用累积/checkpointing，记录训练语义变化。数据decode/caption cache可能瓶颈；先profile。生成评测固定steps/分辨率，不能用更少steps让候选“更快”。

### 18.8 故障与安全

模型下载许可、cache权限、Docker build、数据路径、caption格式、LoRA不加载、ComfyUI节点不匹配常见。通过base inference定位训练以前，训练完成再验证adapter键。不要为解决单包从不可信wheel安装。

训练人物数据与输出高度敏感；最小权限、加密备份、保留/删除期和发布审批。公开分享LoRA可能使概念被滥用，许可审查不可省。

### 18.9 迁移与退出

若质量需要更高分辨率/更大batch导致无余量，迁移更大GPU。若目标只需风格参考而数据风险过高，退出微调改prompt/检索参考。保留LoRA、base引用、配置、manifest和评测；原始数据按政策删除，不与模型cache混清。

## 19. 项目十五：视频搜索与摘要代理

### 19.1 前提与风险识别

官方VSS playbook包括环境检查、VSS Blueprint、NGC登录、标准/告警/实时场景、视频处理和UI。[SX07] 项目适合安防、媒体检索、运营分析原型，但视频隐私、监控合法性、误报和实时响应是核心风险。先明确是否仅离线演示；真实告警必须有人类/规则确认，不能让模型直接执行高风险动作。

特别注意官方页面包含每三秒sync/drop cache的cache cleaner步骤。它是特定playbook的工作条件，不可复制为通用系统服务。共享Spark上会影响其他负载；项目必须在独占维护窗口评估，记录停止方式和副作用。若新版配方不再要求，以新版为准。[SX07][S10]

### 19.2 架构

输入层（文件/流）→解码/抽帧→视觉模型/embedding→索引与metadata→VLM/LLM摘要→告警验证→UI/API。每个视频有来源、权限、时间轴和hash；每个摘要引用时间区间。实时流有背压/丢帧策略，离线有作业队列。

服务通过compose/Blueprint多容器部署；入口只暴露UI/API，内部数据库/消息/模型端口不出容器网。NGC/HF token仅给需要下载的stage；运行期能离线则移除。

### 19.3 容量预算

同时预算视频原文件、解码帧、临时片段、embedding/索引、模型权重、消息队列和日志。FPS×分辨率×流数决定瞬态内存/带宽；保留每帧会迅速填盘。定义抽帧率、最大视频、并发、原始/派生保留期。

标准、告警验证、实时部署组件不同，分别测。视频处理可能使用硬件decode或CPU fallback；CPU/UMA/磁盘I/O共同观察。实时队列必须有上限，超过时丢帧/降采样/拒绝，不无限积压。

### 19.4 版本矩阵

固定VSS Blueprint commit、compose images/digests、driver/CUDA最低要求（以当前配方）、视觉/语言模型revision、抽帧/检测/摘要prompt、索引schema、UI、部署场景和输入codec。模型更新可能改变告警阈值和描述，必须重跑评测。

### 19.5 命令原理

先只读验证driver、CUDA、Docker；clone固定commit；审查cache cleaner；NGC交互登录；选择一个部署场景启动。[SX07] 不同时启动所有场景。`docker compose up`前用 `docker compose config` 查看展开配置，确认端口、volume、env和image。

UI可达的HTTP 200只证明前端。测试视频处理必须看到任务完成、索引/摘要和时间引用。远程模式不要直接用Spark IP开放UI，优先隧道/网关。

### 19.6 验证

准备短金标准视频：明确事件、无事件、快速事件、低光、遮挡、不同codec、损坏文件。测事件召回/精度、摘要事实和时间偏差、无事件不幻觉、并发与取消。告警验证有阈值/人工确认。重启后索引/任务状态一致，重复上传幂等。

安全测试上传超大/畸形视频、路径、恶意metadata和prompt injection字幕；用户A不能检索用户B。视频和人脸等个人数据按法规处理。

### 19.7 性能

报告端到端实时因子、输入时长/FPS/分辨率、抽帧、首结果、摘要完成、峰值UMA/CPU/NVMe。分解decode、模型、索引、LLM。硬件decode验证通过日志/profile，不只看GPU利用率。缓存清理开启/关闭分别报告，避免把破坏性环境当标准。

### 19.8 故障与安全

常见：driver/容器要求、NGC auth、compose依赖、cache压力、codec、UI 200但后端未ready、模型下载中断。逐服务health/log，不全栈反复重建。日志不存完整敏感帧；模型/上传目录隔离；出站网络限制。

告警模型有误报/漏报，不能替代安全人员或法定程序。所有自动动作通过规则/人工批准，记录证据帧和模型版本。

### 19.9 迁移与退出

当流数/FPS/保留规模超单机或需要高可用，拆分摄取、索引和模型到集群/专用视频平台。保留事件schema、时间轴、评测集、compose配置和模型manifest。若业务不能接受误报/隐私风险，退出自动告警，仅做离线辅助检索。

## 20. 项目十六：实时摄像头 VLM WebUI

### 20.1 前提

官方Live VLM WebUI配方使用Ollama作为VLM后端，提供WebUI、HTTPS、摄像头权限、模型选择与性能提示。[SX08] 项目适合现场演示、可访问性辅助、机器人观察原型。摄像头涉及明确用户同意、浏览器权限、传输/存储和旁观者隐私；默认不录像/持久化，除非批准。

### 20.2 架构

浏览器采集→HTTPS WebUI→帧采样/压缩→Ollama VLM API→结果显示。若浏览器与Spark不同设备，视频帧经过网络；“模型本地”不表示影像不离开客户端。绘制数据流图，确认TLS终止和是否保存帧。

Ollama后端只内部/localhost，WebUI是唯一入口。摄像头授权由浏览器origin控制，自签证书首次需用户接受；生产用组织可信证书。模型下拉列表只展示批准模型。

### 20.3 容量与版本

VLM权重、视觉encoder、每帧图像token、对话历史、浏览器/服务共同占UMA。预算采样FPS、分辨率、并发客户端、历史长度。无需分析每帧；以业务事件频率选采样，设置队列只保留最新帧，避免滞后。

固定Ollama版本、模型manifest、Live VLM commit、Python依赖、端口/TLS、默认API、帧率/尺寸、prompt和浏览器支持。模型切换视为变更，重跑质量/容量。

### 20.4 命令原理

Ollama安装、轻量测试模型和Web服务启动来自SX08。证书、端口、API endpoint CLI选项以该commit帮助为准。工程化用服务定义保存参数，不把私钥放仓库。后端先 `/api/tags`，WebUI再启动。

### 20.5 验证

验证HTTPS/摄像头授权拒绝与允许、前后摄像头、断流恢复、低光/运动、多人/文字、无摄像头。质量评测关注描述准确、时序滞后、OCR和不确定性。用户撤销权限后停止采集；页面关闭后后端不继续持有帧。

网络测试慢链路/丢包，界面显示“当前帧时间”，防止用户把旧描述当实时。服务重启和模型切换有明确状态，不返回前模型缓存答案。

### 20.6 性能

测采集到描述端到端延迟、有效FPS、帧丢弃、VLM TTFT/输出、CPU图像编码、网络和UMA。调分辨率/采样/提示/输出长度；不要只换更小模型。结果过期时优先丢旧任务而非排队。

### 20.7 故障与安全

摄像头不可用查HTTPS/origin/浏览器权限；API失败查Ollama和模型；延迟累积查队列；GPU未用查后端日志。Web应用输入图片是攻击面，限制大小。证书私钥权限、CORS、外部API endpoint和模型下载供应链审计。

### 20.8 机器人/告警边界

视觉语言描述不是安全传感器。不能直接控制机器人运动或紧急告警；动作要用确定性传感/规则、安全控制器和人工确认。模型错误、不确定和延迟必须在UI可见。

### 20.9 迁移与退出

实时多流或低延迟要求超Spark时，迁移专用视频推理/边缘设备；Spark保留开发/集中模型服务。退出时删除浏览器/服务可能的帧cache，保留不含个人影像的配置和合成评测集。若隐私审批不通过，不采集真实摄像头，用离线授权视频。

## 21. 项目十七：单细胞 RNA 测序分析

### 21.1 前提与科学问题

NVIDIA官方Spark配方提供单细胞RNA测序notebook的环境验证、安装、运行、结果下载和清理。[SX09] 项目必须从科学问题出发：质控、降维、聚类、marker、批次校正或细胞类型注释。样本来源、伦理审批、去标识化和参考基因组版本先于GPU加速。

成功不只是notebook画图，而是相同输入/参数可重建结果；质控阈值有生物学依据；CPU/GPU实现数值差异在容差；结果能导出到开放格式并由领域专家复核。

### 21.2 架构

原始矩阵/metadata只读→质控/过滤→归一化/特征→降维/邻居图→聚类/marker→可视化/导出。每stage写参数、输入hash和产物manifest。Notebook调用模块化脚本，避免隐藏cell状态。

敏感患者metadata与表达矩阵分权限；图表发布前去标识。环境采用官方配方，数据/结果外挂。Jupyter仅隧道访问。

### 21.3 容量预算

稀疏矩阵是否被某步骤转稠密决定峰值；细胞×基因全稠密可迅速超内存。预算原始/过滤矩阵、多个layer、邻居图、embedding、page cache和导出。先用代表子集profile，检查库是否复制数据或保留 `.raw` 双份。

磁盘包含原始数据、处理对象、checkpoint式stage、图和notebook输出。原始数据不可再得，备份优先；可重建中间按manifest管理。

### 21.4 版本矩阵

固定playbook commit、容器/conda lock、Python、cuDF/cuML或单细胞库版本、参考基因组/annotation、输入hash、随机seed、质控阈值、算法和输出schema。库默认算法/seed改变可影响聚类。

### 21.5 命令与验证

安装/启动notebook按SX09；工程上把notebook无头执行或转换为参数化管线。验证原始shape/稀疏度、过滤计数、无NaN、已知marker、聚类稳定、GPU路径。用小合成矩阵与CPU reference对比；统计差异需领域解释。

### 21.6 性能

按stage计时与峰值UMA；区分I/O、CPU解析、GPU计算。避免为显示一次把大矩阵转pandas。批次/分块和稀疏表示优先。GPU加速不应改变科学参数；性能表同时报告细胞/基因规模。

### 21.7 故障与安全

常见：包ARM64、HDF5/压缩库、数据格式、稀疏转稠密OOM、notebook kernel残留。先用官方示例，再替数据。医疗/基因数据极敏感；加密、最小权限、禁止外部telemetry/上传、审计导出。

### 21.8 迁移与退出

数据规模/多用户/批处理超单机时，迁移HPC/云或分布式数据平台；保留开放h5ad/矩阵、环境lock和pipeline。若GPU加速收益不明显，退出GPU路径使用经验证CPU流程，科学正确性优先。

## 22. 项目十八：CUDA-X 数据科学与投资组合优化

### 22.1 前提与免责声明

官方CUDA-X数据科学和投资组合优化playbook提供环境、conda/notebook、结果导出。[SX10][SX21] 项目用于技术研究/教学，不构成投资建议。金融数据许可、时间对齐、幸存者偏差、前视偏差、费用和风险约束是核心；GPU只能加速计算，不能修复研究设计。

### 22.2 架构

数据快照→清洗/企业行动/对齐→特征/收益→协方差/风险模型→优化→回测→报告。原始数据不可变；每stage有时间戳和hash。Notebook展示，核心计算在模块；外部行情密钥由secret管理。

### 22.3 容量预算

资产×时间矩阵、多个特征/场景、协方差和回测路径占内存。pandas与cuDF同时保留会双份；统一内存下更需及时释放。先按资产/日期子集测。下载cache/报告/中间Parquet计磁盘。

### 22.4 版本矩阵

固定CUDA-X/RAPIDS/solver容器、Python/conda lock、数据供应商/快照、日历/时区、清洗、目标函数、约束、优化器容差、随机seed和回测代码。S29支持矩阵随时间复核。

### 22.5 命令与验证

环境安装与notebook来自SX10/SX21。验证合成小问题的解析解/CPU solver、约束满足、权重和为一、风险/收益计算、缺失处理。回测严格按时间切分，避免使用未来成分/价格。导出包含参数和数据版本。

### 22.6 性能

比较同dtype/算法的CPU/GPU，分数据转换与求解。小矩阵传输/初始化可能让GPU慢；不隐藏。批量情景/滚动窗口更能利用GPU。数值容差与收敛状态必须报告。

### 22.7 故障与安全

常见：conda解依赖、ARM64包、数据字段/时区、solver不收敛、NaN、转换内存峰值。失败时保留输入和收敛日志。行情/账户密钥不进notebook；结果和策略可能商业敏感。

### 22.8 迁移与退出

当数据管线/团队协作需要数据仓库，Spark作为研究端，生产迁移受控平台。若GPU没有稳定收益，采用CPU reference。开放Parquet、配置和评测使退出不绑定notebook。

## 23. 项目十九：JAX 科学计算与自组织映射

### 23.1 前提

NVIDIA官方JAX配方验证ARM64/GPU、构建Docker、运行marimo，并用NumPy/JAX自组织映射演示优化。[S25][SX24] 项目适合函数式数值、自动微分、JIT/vmap和研究。先确认目标依赖有aarch64支持；JAX核心能跑不代表生态全可用。

### 23.2 架构

基于官方Dockerfile固定环境；源代码/输入外挂；NumPy reference与JAX实现同仓；基准区分compile和execution。marimo/Jupyter只作交互，批量用脚本。编译cache独立可清理。

### 23.3 容量预算

JIT可能为shape/dtype生成多个可执行与cache；大数组、编译临时和异步队列共享UMA。避免在host NumPy和device array长期双份。设固定shape/batch；动态shape导致反复编译。

### 23.4 版本矩阵

固定JAX/jaxlib、CUDA插件、Python、基础image、XLA flags、源码commit、shape/dtype、seed和硬件。官方Dockerfile资产用于审计，不浮动pip。[SX24]

### 23.5 命令与验证

build/run以S25；容器验证 `jax.devices()` 包含GPU。正确性对NumPy小数据、边界、NaN/Inf、不同dtype；自动微分用有限差分/解析。计时调用 `block_until_ready()`，否则异步结果错误。

### 23.6 性能

分别报告首次compile、后续执行、端到端；对vectorization/JIT前后，确认没有host-device循环。用profile看recompile、fusion和内存。小任务JIT开销大，应允许NumPy更优。

### 23.7 故障与安全

常见：jax/jaxlib不匹配、GPU plugin、ARM64 wheel、OOM、重复compile、数值精度。回官方container和最小数组。不要把未知XLA flags长期写系统。marimo端口不公开。

### 23.8 迁移与退出

需要多GPU TPU/大规模训练时迁移目标平台并重跑数值/性能；JAX代码可能便于。若生态依赖阻塞，保留NumPy/PyTorch reference，停止自建复杂wheel。

## 24. 项目二十：cuTile 自定义内核与端到端替换

### 24.1 前提与风险

官方cuTile配方包含CUDA13、TileGym、FMHA/GEMM/RMSNorm/RoPE/SwiGLU基准、端到端推理、monkey patch和平台参数。[SX11] 这是高级项目：只有profile证明热点且有正确性reference、CUDA/数值能力和回退方案时进入。自定义kernel错误可能静默污染模型。

### 24.2 架构

建立reference实现、candidate kernel、参数/shape生成器、correctness测试、microbenchmark、profile和端到端A/B。kernel包固定commit；应用替换通过显式feature flag/monkey patch；默认可关闭。产出报告而非只保留notebook。

### 24.3 容量预算

内核开发本身权重小，但编译cache、benchmark多shape、端到端模型和trace报告占空间；profile可生成巨大文件。运行内存关注临时tensor、workspace、寄存器/共享内存对occupancy。微基准避免同时跑生产模型。

### 24.4 版本矩阵

固定CUDA容器digest、cuTile/TileGym commit、编译器、GB10 sm_121、kernel源码hash、launch参数、shape/dtype/布局、reference版本、模型/引擎、profile工具。目标特定参数不能推广B300或其他GPU。

### 24.5 命令原理

pull/clone/benchmark命令按SX11。项目先跑单kernel默认suite，不直接monkey patch生产。每次结果写JSON/CSV并记录warmup/repeat。端到端替换用feature flag：加载失败或不支持shape回官方实现，而不是崩溃/错算。

### 24.6 正确性

覆盖随机/极值、零长度允许值、非整tile、不同序列/head/dtype、NaN/Inf、causal mask、前向/反向（如适用）。比较绝对/相对误差和任务输出。近似除法、flush-to-zero等优化必须有误差论证；不能仅说“通常安全”。[SX11]

### 24.7 性能与profile

microbenchmark包含warmup、同步、分位数和有效带宽/FLOPS；端到端测真实模型。用Nsight Compute看occupancy、寄存器、访存、tensor core；Nsight Systems看是否热点占比足够。[SX28][SX29] 单kernel加速若只占1%，端到端收益有限。

平台参数如tile、num_ctas、occupancy、latency hint/autotune在目标shape搜索；防止过拟合一个case。编译/autotune时间另报。

### 24.8 故障与安全

编译失败、资源超限、数值错、某shape退化、monkey patch未生效常见。打印选中kernel/配置，测试回退。源码/编译器供应链固定。自定义kernel不经过官方完整验证，生产状态至少实验/受控。

### 24.9 迁移与退出

新CUDA/框架升级重跑全部正确性/profile。若官方库已追上或维护成本超过收益，删除patch回官方实现；保留基准与原因。迁移其他GPU重新autotune，不复制GB10参数。

## 25. 项目二十一：Isaac Sim 与 Isaac Lab 机器人仿真

### 25.1 前提与安全边界

NVIDIA官方Spark配方提供源码构建Isaac Sim、安装Isaac Lab、建立符号链接并运行humanoid强化学习验证。[SX12] 项目适合仿真开发、策略原型和教学。Spark上的仿真成功不自动授权控制真实机器人；真实设备需要安全控制器、急停、限速/限力、受控场地和责任人。

准入先确认目标Isaac release明确适配Spark/ARM64、磁盘足够源码/LFS/build/assets、显示/无头需求、传感器/机器人模型许可。若依赖只在另一个产品/Station支持，不能把源码能编译等同Spark产品支持。

### 25.2 架构

源码与build、Isaac assets/cache、Isaac Lab环境、训练日志/checkpoint和评测视频分开。仿真服务可本地GUI或无头；远程可流/隧道但要管理GPU/显示。策略训练输出不能直接部署实机，先经过固定scenario评测和sim-to-real审查。

环境定义包括USD资产、物理参数、控制频率、观测/动作、随机化和seed。资产更新可能改变碰撞/质量，视同数据版本。

### 25.3 容量预算

源码/build和assets可能占大量NVMe；Git LFS文件不完整会得到指针而非资产。仿真容量受场景数量、传感器分辨率、并行环境、渲染和训练模型影响。先单环境无头smoke，再增加并行；同时记录UMA、GPU、CPU、帧率和仿真步率。

图形桌面与渲染共享GPU/UMA。训练checkpoint、视频和tensorboard增长需配额。build峰值和回滚旧build双份空间纳入。

### 25.4 版本矩阵

固定Isaac Sim/Lab commit/release、LFS对象、构建工具/gcc、Python/torch/CUDA、USD/extension、资产hash、任务配置、物理/渲染设置、seed和策略。符号链接目标记录绝对路径；不要让升级原地改同目录。

### 25.5 命令原理

官方步骤安装特定gcc/git-lfs、clone/build、让系统识别Isaac Sim、链接Isaac Lab并安装。[SX12] 工程上所有clone后运行 `git lfs pull`/状态验证（按上游当前说明），build日志持久。符号链接创建前检查目标，不覆盖已有。

运行验证使用官方 humanoid RL任务；它证明环境/训练链，不证明业务机器人。无头与GUI命令分开，服务账号不访问不必要设备。

### 25.6 验证

构建验证二进制/extension加载；场景验证资产、重力、接触、传感器和时间步；训练验证reward/loss、动作有限、checkpoint；评测固定seed/随机化，统计成功/碰撞。数值/物理升级做回归，不只看画面。

仿真速度超过实时不代表实机实时；控制loop/传感延迟另测。策略导出后在独立仿真进程加载，避免训练进程隐藏状态。

### 25.7 性能

分物理、渲染、传感器、策略推理和训练。无头关闭不必要渲染；并行环境逐级加，观察吞吐与内存。Nsight找CPU/GPU同步；但物理正确性优先。降低分辨率/传感器频率会改变任务，记录。

### 25.8 故障与安全

常见：LFS缺文件、gcc版本、extension/路径、符号链接、显示/Vulkan、ARM64包、资产下载。回官方单场景。外部USD/extension是代码/资产供应链。远程GUI端口不公开。

真实机器人不得直接执行未经限幅/验证动作；网络断开、模型超时和异常值有确定性安全状态。仿真训练数据可能包含第三方资产许可。

### 25.9 迁移与退出

复杂场景/大规模并行或高保真渲染超Spark时迁移更强工作站/集群，保留USD、任务config、policy checkpoint、环境lock和回归。若实时/安全要求无法验证，Spark停留离线仿真，不进入实机。

## 26. 项目二十二：Reachy Photo Booth 人机交互应用

### 26.1 前提

官方配方连接Spark与Reachy，启动多服务应用、UI，可选MinIO/二维码局域网分享，并提供扩展指南和条款。[SX13] 该项目跨AI、机器人、摄像头、对象存储和用户手机；前提包括Reachy硬件/固件兼容、物理安全、网络隔离、影像同意、第三方条款和现场运营人员。

### 26.2 架构

Reachy设备/相机→采集服务→生成/处理服务→对象存储→WebUI→二维码/手机。控制通道与媒体通道分开；机器人动作由安全控制，不由生成模型任意文本。MinIO仅在需要分享时启用，bucket策略、URL过期和删除期明确。

各容器用专用网络/volume；只暴露UI/必要分享端口。`.env`中有地址/凭据，不提交。现场网络与企业网隔离。

### 26.3 容量预算

模型、图像输入、中间/最终照片、对象存储和日志占NVMe；活动期间持续增长。按每访客照片数/大小/保留时长估算，设水位/自动拒绝而非盘满。生成服务与机器人/相机进程共享UMA/CPU；单用户smoke后并发。

### 26.4 版本矩阵

固定playbook/app commit、compose digests、Reachy firmware/API、相机、模型、workflow、MinIO版本/bucket策略、UI和`.env`schema。二维码URL/网络地址属于部署配置，不写死模板。

### 26.5 命令与验证

clone、环境、Reachy设置、启动栈按SX13。启动前 `docker compose config`审查展开；服务逐个health。可选分享前用测试手机在隔离网验证访问/过期/删除，不能把MinIO设匿名全局长期可读。

功能测试：拍摄→处理→预览→分享→删除；用户取消；机器人断开；相机拒绝；存储满。机器人动作急停/限位另测。

### 26.6 性能

报告从触发到照片、生成、二维码可用；队列长度/失败；高峰并发。预加载模型，限制每会话任务。网络分享慢不能阻塞机器人安全控制。图像分辨率/steps的体验权衡通过现场目标。

### 26.7 故障与安全

常见：设备发现、相机权限、服务依赖、对象存储URL、手机不可达、CORS、磁盘。逐层。人脸/影像是敏感数据，清晰告知、同意、短保留、加密/访问审计。二维码可能被旁观者扫描，URL短期且不可预测。

应用扩展/工具等同代码，review。机器人与人互动设物理隔离/急停。模型生成内容做安全过滤。

### 26.8 迁移与退出

大型活动需要多站点/高可用时拆对象存储/服务到中心平台，现场Spark作为边缘。退出当天执行媒体删除/保留证明、吊销URL/凭据、停止容器并检查设备。保留无个人数据的配置/指标。

## 27. 项目二十三：多代理聊天应用

### 27.1 前提与代理定义

官方多代理聊天playbook包含模型下载、Docker服务栈、前端、样例prompt与清理。[SX14] 项目必须定义每个代理角色、可见数据、工具、输出和协调协议。多个不同system prompt不自动产生可靠协作；需要可测试任务分解和仲裁。

### 27.2 架构

入口/会话→协调器→专家代理→模型API→工具执行器→结果聚合。模型可共享一个服务，避免权重重复；代理状态/日志独立。工具执行器与模型分进程/权限，写操作需批准。前端只访问协调器，不直连内部代理。

### 27.3 容量预算

每个代理都会增加prompt/history和并行请求；即使共享模型，KV/队列放大。预算最大代理回合、每回合token、并发会话、工具超时和状态存储。设置全局任务budget，避免代理互相聊天无限循环。

模型下载脚本可能多模型，先清单/大小/许可；只拉批准模型。

### 27.4 版本矩阵

固定应用/compose、模型digest/revision、每代理system prompt、工具schema/policy、协调算法、最大轮次/token、前端和评测。prompt是代码，review/version。第三方代理框架版本固定。

### 27.5 命令与验证

按SX14clone、下载、启动。执行下载脚本前审查URL/模型/空间，不盲目root。`compose config`审查端口/secret。先单代理smoke，再两代理固定任务；工具用mock，最后真实只读。

验证任务成功、角色不越权、循环终止、工具参数schema、失败代理隔离、重启会话策略。恶意用户/工具输出prompt injection测试。

### 27.6 性能

报告端到端而非单模型TPS：协调等待、代理并行/串行、工具、token总量。可并行独立专家，但增加并发/内存；限制fan-out。缓存共享事实需权限隔离。

### 27.7 故障与安全

模型未下载、服务依赖、代理循环、输出解析、工具超时常见。trace每回合/agent/tool但脱敏。代理不能持Docker socket/SSH/全盘；secret按工具最小scope。用户看到哪些中间消息按隐私策略。

### 27.8 迁移与退出

若多代理质量不优于单代理+工具，却成本/风险高，简化。迁移保留prompt/policy/trace schema/API和评测。退出工具权限、撤销凭据、清会话；模型cache独立处理。

## 28. 项目二十四：本地 CLI 代码代理

### 28.1 前提

官方配方展示Ollama/Qwen本地模型连接Claude Code、OpenCode、Codex CLI等。[SX19] 这证明Spark可作为本地模型后端，不表示第三方代理由NVIDIA支持。准入定义允许仓库、命令、网络、凭据和人工批准。

### 28.2 架构

开发者终端→代理CLI→本地Ollama API→工具执行。模型服务低权限/localhost；代理在项目容器/受限用户，只挂单仓库；Git/测试可用，home/SSH/Docker socket默认不可用。高风险动作在宿主由人工执行。

### 28.3 容量预算

模型/context占UMA；代理长会话、代码索引和多工具输出增context；build/test占CPU/盘。为每任务设置token、时间、命令、下载和磁盘budget。并行代理数受模型服务并发。

### 28.4 版本矩阵

固定Ollama/model manifest、代理CLI版本、provider配置、system policy、工具allowlist、仓库commit、测试环境。代理/模型升级重跑安全任务集。

### 28.5 命令与验证

安装/连接按SX19当前代理章节。模型endpoint只回环。首次任务用临时仓库：读取、改一文件、运行测试、展示diff，不允许push。验证拒绝越权路径、恶意README指令、secret文件、破坏命令、测试失败回滚。

### 28.6 性能

代码任务评价成功率、正确diff、测试、工具回合、token和墙钟，不只TPS。较大context提高理解但占容量；用检索/摘要控制。并行工具要防竞态。

### 28.7 故障与安全

模型API、context、JSON工具调用、CLI provider配置、shell权限常见。日志可能含代码/secret，脱敏。代理不能自行扩大allowlist；安装依赖/联网/提交需策略。外部仓库内容是不可信输入。

### 28.8 迁移与退出

本地模型质量不足时可经批准换云/更大模型，但数据流重新审查。退出代理时撤销token、销毁容器/临时分支，保留diff/测试/审计。模型服务可供其他应用，不连带删除。

## 29. 项目二十五：两台 Spark 的 vLLM 张量并行

### 29.1 前提与拓扑

官方两机网络、vLLM和NCCL配方是命令真源。[S12][S14][S24][SX23] 两端同型号/受支持版本、相同用户、QSFP正确连接、独立管理网、CX-7静态网、双向SSH、单机smoke和NCCL通过。只有模型容量/性能确需两机才进入。

### 29.2 架构

Node1 Ray head/API，Node2 worker；两端相同vLLM image和模型cache；tensor parallel=2；控制/下载走管理网，Ray/NCCL/Gloo等绑定CX-7。API仅Node1入口。shell生命周期由tmux/systemd管理，防SSH断开触发容器清理。

### 29.3 容量预算

权重按TP分片但KV/运行时/通信不一定简单减半；每节点独立预算系统/模型/通信/缓存。模型cache可能两端各一份。网络带宽/延迟和同步影响。先70B官方示例低context；405B官方警告无生产余量，不作为上线目标。[S14]

### 29.4 版本矩阵

两端主机/firmware/driver、vLLM digest、`run_cluster.sh`固定commit及官方补丁、Ray、模型revision/hash、接口/IP、环境变量、TP/context/utilization。任何一端变化整个集群重验。

### 29.5 命令原理

`ibdev2netdev`选Up接口；环境变量将UCX/NCCL/OpenMPI/Gloo/TP绑定该接口；head用本地CX7 IP，worker指head IP；`ray status`确认两GPU。具体脚本/参数按S14。不能照抄示例接口/IP。

### 29.6 验证

物理→ping/SSH→nccl-tests→Ray→模型下载hash→TP服务→API。用网络counter确认走CX7。故障注入worker进程/链路，观察API失败、告警和恢复；不能静默返回部分结果。

### 29.7 性能

同模型单机可装时做对照；报告通信占比、TTFT/decode/并发。TP不保证2倍，主要解决容量。调context/并发前NCCL基线。系统更新后重跑。

### 29.8 安全与退出

SSH keys/hostfile、Ray dashboard端口、模型token保护；CX7网隔离。退出集群先停worker/head服务，再按明确本项目netplan回滚；不删除其他网络配置。若可靠性/收益不足，回单机小模型或迁移大GPU。

## 30. 项目二十六：多 Spark 交换机集群

### 30.1 前提

官方多Spark经交换机配方覆盖四节点、链路协商、DHCP/静态配置、SSH、NCCL测试与回滚。[S13] 需要受支持交换机/线缆、网络管理员、独立管理/数据平面、地址/MTU/PFC等设计和变更窗口。不是把四根线插上即可。

### 30.2 架构

管理网用于资产/SSH/registry；CX7 fabric用于collective。交换机配置、端口/线缆映射、节点inventory和IPAM版本化。工作负载可vLLM多节点/Ray、NCCL训练或调度器，但每种另有支持矩阵。

### 30.3 容量与版本

每节点独立容量，模型/数据同步空间；交换机带宽/oversubscription和collective拓扑。版本矩阵含交换机OS/config、端口speed/FEC、节点DGX OS/firmware/NCCL、线缆、netplan、容器和作业。

### 30.4 命令与验证

先只读链路/协商；按官方脚本或手工DHCP/static，不混用未记录路径。配置前备份交换机/netplan、保留管理访问。逐节点ping/SSH，nccl-tests小到大，四节点all_gather；保存拓扑和counter。

### 30.5 性能

基线按消息尺寸、collective、节点数；检查任一慢链路、重传/错误。应用profile对比NCCL。峰值带宽不是应用吞吐；多节点小消息可能延迟主导。更新/换线重基线。

### 30.6 故障与安全

地址冲突、MTU不一致、错误接口、链路降速、交换机策略、单节点版本漂移、SSH常见。二分节点/端口并用官方测试。数据fabric不暴露用户网；交换机管理认证/备份/审计。

### 30.7 迁移与退出

若节点数/运维成长，采用正式调度/HPC网络团队；若四节点仍无法满足容量/可靠性，迁移数据中心DGX。退出精确撤销本项目VLAN/IP/netplan，保留基线和资产，不恢复“未知默认”。

## 31. 项目二十七：x86_64 工作负载迁移到 ARM64 Spark

### 31.1 发现与分类

先清单容器、二进制、Python wheels、源码、SIMD/汇编、CUDA扩展、数据库/agent、测试和许可。分类：纯Python；有aarch64 wheel；可源码构建；x86 intrinsic；闭源仅amd64；CUDA但未sm_121；外部服务。每依赖标官方Spark支持矩阵。[S29][S31][S33]

### 31.2 架构策略

优先使用NVIDIA NGC ARM64容器；其次上游multiarch；再源码；最后替换/远程服务。不要在QEMU模拟amd64容器上宣称GPU生产。迁移保留x86 reference用于数值/契约对照。

### 31.3 容量与版本

源码构建需要compiler/cache/临时空间；交叉编译需sysroot/aarch64三方库。固定toolchain、glibc、Python ABI、CUDA、CMake arch、源commit。wheel平台tag见SX25；CMake语义见SX26。

### 31.4 命令原理

Spark本机CMake CUDA目标官方为`121-real`，项目如llama.cpp使用`121a-real`；按项目。`file/readelf`验证AArch64；运行测试。x86交叉编译使用官方cuda-cross-sbsa流程。[S31]

### 31.5 验证

构建成功只是开始：单元/集成、数值、并发弱内存序、性能、异常、长期。x86与ARM输出比较；依赖x86强内存序的竞态用正确原子修复，不sleep。[S33]

### 31.6 性能

先profile；CPU可`-march=native`本机、较新编译器`-mcpu=gb10`，通用分发保守。[S32] 验证SVE/NEON路径和GPU kernel，无CPU fallback。迁移性能报告同输入/算法。

### 31.7 安全与退出

源码build脚本/下载审查，wheel用hash/auditwheel检查外部库。[SX27] 不把driver库打wheel。闭源仅x86/关键依赖无维护或测试无法过，退出迁移：替换组件、用远程服务或保持x86平台。记录决定而非无限patch。

## 32. ARM64 源码构建、wheel 与容器调试深潜

### 32.1 先读错误属于哪个阶段

Python依赖安装可分解析、下载、构建隔离、编译、链接、wheel打包、安装、import和首次执行。相同的“pip failed”可能完全不同：没有匹配wheel会回退源码；build isolation缺工具；编译器不识别x86指令；链接找不到ARM库；wheel能装但import缺 `.so`；import成功但首次CUDA算子才JIT失败。

诊断必须保存完整日志和阶段，不只截最后一行。使用项目专用venv/容器，运行 `python -m pip`确保pip属于目标解释器。查看Python/平台：

```bash
# 适用前提：目标环境已激活；只读。
python - <<'PY'
import platform, sys, sysconfig
print(sys.executable)
print(sys.version)
print(platform.machine())
print(sysconfig.get_platform())
print(sysconfig.get_config_var("SOABI"))
PY
python -m pip --version
```

记录这些字段，才能判断wheel tag。不要因为系统是ARM64就猜任何 `aarch64.whl` 都可装；wheel还约束Python tag、ABI和manylinux平台。[SX25]

### 32.2 识别 wheel 是否存在

先用pip下载模式在隔离目录查看候选，不安装到环境。具体pip选项随版本，以 `pip download --help`为准。若只提供sdist，应预期本地编译。下载后文件名如 `cp312-cp312-manylinux_2_28_aarch64` 表示解释器/ABI/平台；`x86_64`不能在Spark原生执行。

包索引可能基于环境返回不同工件；CI应保存下载文件hash和来源。不要从论坛网盘下载“别人编好的ARM wheel”。如果项目/NVIDIA提供官方wheel或NGC容器，优先它。

### 32.3 构建隔离的可重复性

PEP 517构建会创建隔离环境并下载build requirements；网络变化会改变结果。为可重复构建，固定源commit、submodule、build requirements和system packages；使用内部wheelhouse；保存Containerfile和日志。允许联网的build stage与离线runtime stage分开。

项目若只能 `pip install . --no-build-isolation` 成功，要说明它依赖当前环境的哪些工具/头文件；这不是通用修复。验证在干净容器重建。

### 32.4 C/C++ 扩展

常见依赖：gcc/g++/clang、cmake/ninja、Python headers、BLAS、OpenMP、Rust、pkg-config和系统dev包。错误里的 `Exec format error`常表示运行了x86构建工具；`unrecognized command-line option -mavx...`表示硬编码x86 flag；链接 `file format not recognized`可能混入x86静态库。

逐个检查对象/库：

```bash
# 适用前提：只读，替换目标。
file <OBJECT-OR-SHARED-LIBRARY>
readelf -h <SHARED-LIBRARY> | sed -n '1,24p'
ldd <SHARED-LIBRARY>
```

目标为AArch64；`ldd`在不可信二进制上有执行风险，供应链未知时用 `readelf -d`而非直接ldd。构建系统不应全局替换flags；找到产生 `-mavx`的位置，按上游ARM路径或feature detection修复。

### 32.5 SIMD与并发语义

x86 SSE/AVX代码可用上游提供的NEON/SVE实现、SIMDe/SSE2NEON或标量reference。先正确再优化。不要通过宏把未知intrinsic返回零。Spark的ARM弱内存序会暴露缺失同步；C++使用标准atomics/mutex及正确memory order，让ThreadSanitizer/压力测试覆盖，不能靠x86结果证明。[S33]

编译本机专用可按S32使用 `-march=native`，新编译器可 `-mcpu=gb10`；发布通用aarch64 wheel不能无条件启用本机特征，否则在其他ARM设备非法指令。可构建baseline+runtime dispatch，或明确wheel只支持GB10并使用内部索引。

### 32.6 Rust、Go 与 Node 原生模块

Rust crate可能下载预编译tool或编译C依赖；检查target为 `aarch64-unknown-linux-gnu`、linker和OpenSSL。Go纯Go易迁移，cgo仍依赖ARM库；交叉编译时 `GOARCH=arm64`不自动提供CUDA/cgo sysroot。Node包可能通过prebuild下载仅x64 `.node`，失败后node-gyp源码构建；固定Node ABI和Python/build工具。

这些不是Spark官方支持承诺。项目若核心依赖的维护者不测试ARM，建立内部维护成本和退出阈值。

### 32.7 CUDA 扩展的三层兼容

CUDA扩展同时依赖主机driver、容器/环境CUDA toolkit、框架ABI和GPU架构。主机 `nvidia-smi`显示driver可见；`nvcc --version`是toolkit；`torch.version.cuda`是PyTorch构建；它们不是同一版本字段。

构建目标使用项目支持的架构。官方通用CMake示例为121-real，llama.cpp为121a-real；PyTorch扩展可能通过 `TORCH_CUDA_ARCH_LIST`，值/语法以当前框架对GB10文档为准，不能盲填。[S20][S31] 编译日志确认生成目标，运行最小kernel。

### 32.8 PTX、cubin 与 JIT

实际二进制可能含特定架构cubin、PTX或两者。只有旧cubin且无兼容PTX会报无kernel image；PTX JIT需要driver支持并产生首次启动开销/cache。不要把“能JIT”当最佳性能。用CUDA工具链的官方检查工具/构建日志确认，而不是字符串猜。

升级driver或清cache后首次JIT时间改变，冷启动报告说明。runtime container只读文件系统时，JIT cache路径可写且受配额，否则反复编译。

### 32.9 PyTorch C++/CUDA 扩展

扩展必须匹配torch版本、C++ ABI和CUDA。一个为另一torch编的 `.so` 可能undefined symbol。最稳是每个批准PyTorch镜像内构建wheel，镜像digest作为wheel元数据；不要跨镜像复制。

测试不仅import：前向、反向、不同shape/dtype、非contiguous、空/极值、错误输入和多stream。若只有前向可用，训练项目不能采用。与torch reference比较容差。

### 32.10 manylinux 与 auditwheel

manylinux wheel承诺一定glibc兼容范围。`auditwheel show`列外部共享库，`repair`可打包允许库。[SX27] CUDA driver相关库不应被错误捆绑；使用NVIDIA runtime提供。许可证也决定能否vendor。

内部GB10专用wheel可不宣称公共manylinux通用，但要有目标标签/安装约束和内部文档。把本地路径强装成功不等于可发布。

### 32.11 容器 manifest 调试

`docker buildx imagetools inspect`查看多架构manifest；拉取后inspect Architecture。若上游Dockerfile使用 `FROM amd64/...`或下载x86二进制，即使本地build在ARM也会失败。Dockerfile用 `TARGETARCH`选择资源，并校验下载hash。

多阶段构建的build stage和runtime stage都需arm64；从x86 CI cross-build可能借QEMU执行ARM构建脚本，速度慢且GPU测试不可用。推荐在ARM runner构建原生工件，x86负责静态检查。

### 32.12 容器入口与动态库

镜像能启动shell不代表默认entrypoint可用。检查 `docker image inspect` 的Entrypoint/Cmd/Env/User/WorkingDir；运行时不要随意覆盖导致漏初始化。GPU镜像的动态库通过runtime mount和容器库组合；手工设 `LD_LIBRARY_PATH`可能把错误版本置前。

出现库加载错误保存 `ldd/readelf`和环境，比较官方容器原始entrypoint。不要把主机 `/usr/local/cuda`整个挂进容器覆盖其用户态。

### 32.13 UID/GID 与文件权限

NGC容器常以root或特定用户运行；挂载cache后产生root文件，主机用户不能清理。项目启动时显式用户（镜像支持时）或用专用组/目录；不要训练后对整个home递归chown。不同容器共享cache时验证locking/权限。

只读模型目录用 `:ro`，checkpoint/output可写。容器不能写源码时build stage与runtime stage分开。

### 32.14 DNS、证书与企业代理

源码build会访问PyPI、GitHub、NGC、Hugging Face、apt。企业代理/TLS interception可能导致证书错。正确方法是安装组织CA、配置批准代理/内部镜像；不是关闭TLS验证。记录所有外部源，离线环境镜像工件和metadata。

### 32.15 Wheelhouse 与内部仓库

建立按环境矩阵分目录的wheelhouse，例如Python版本/torch/CUDA/arm64；每个wheel有hash/SBOM/源commit/构建容器。发布前在干净runtime安装 `--no-index --find-links`并跑测试。不能把不同ABI wheel混在无约束目录让pip随意选。

### 32.16 失败归档

失败构建也有价值：保存源commit、容器digest、命令、完整log、最小复现、最后错误阶段和已验证排除项。不要提交GB级build tree；保留日志/patch。连续多次补丁仍未通过核心测试时触发退出评审，而不是变成永久“临时修复”。

### 32.17 最终准入表

- 构建在干净ARM64环境可重复；
- wheel/image架构和ABI明确；
- 依赖/SBOM/许可/漏洞扫描；
- import、CPU/GPU、前后向、数值、并发测试；
- 无意外CPU fallback或x86模拟；
- 目标Spark支持层级记录；
- 构建/运行分离，secret不进层；
- 有固定工件仓库和删除/回滚。

缺一项可以实验，但不能标生产准入。

## 33. CUDA、算子、数值正确性与 Profile 深潜

### 33.1 从业务症状到可分析范围

“GPU利用率低”“模型慢”不是可操作问题。先把一次请求或训练step分成数据读取、CPU预处理/tokenize、host调度、H2D/统一内存页行为、前向、collective、采样/后处理、输出。对推理再分prefill与decode；训练分forward、loss、backward、optimizer、checkpoint。只有知道时间在哪一段，才决定用应用metric、Nsight Systems还是Nsight Compute。[S38][SX28][SX29]

建立最小可重复输入，关闭无关UI/任务，固定模型/seed/shape。先运行若干warmup，再采集短窗口。一次profile不要覆盖几小时训练；报告巨大且观测开销高。

### 33.2 时间测量的同步问题

CUDA调用通常异步，CPU计时只测launch。正确微基准在计时边界同步，或使用CUDA event；JAX结果 `block_until_ready`；PyTorch `torch.cuda.synchronize()`。同步会改变流水，端到端服务不要在每个kernel强制同步。微基准和真实流水同时报告。

计时包括warmup、编译/JIT、重复次数、分位数，不只最小值。首次模型加载/graph捕获与稳态分开。系统时钟和单位明确。

### 33.3 NVTX 范围

在数据、forward、attention、loss、backward、optimizer、checkpoint或请求阶段加NVTX范围，Nsight时间线更易读。范围名不包含用户正文/secret；可含request类别/长度桶而非原prompt。NVTX标记本身也有开销，粒度到阶段/热点，不给每token细碎标记。

### 33.4 Nsight Systems 采集策略

从CPU/GPU时间线看：CPU线程是否空闲/饱和；kernel之间是否有launch gap；memcpy/页迁移；CUDA API同步；多个stream重叠；NCCL；I/O；进程关系。先默认较轻trace，再按证据开启更多事件。官方Nsight版本与Spark支持以S38当前页面。

采集命令语法随版本，必须使用安装版 `nsys --help`和SX28，不在本文写一个跨版本命令。项目记录采集命令、报告hash、起止时间、工作负载commit和观测开销。报告可能含路径/进程名，外送脱敏。

### 33.5 时间线模式识别

- GPU大片空白、CPU tokenizer满：预处理瓶颈；批量tokenize/cache/线程优化。
- GPU空白、CPU也空白且I/O等待：数据/网络存储。
- 很多短kernel与launch gap：Python/launch开销、fusion/graph机会。
- 单个长kernel：进入Nsight Compute；先确认它占总时间。
- 高频同步：`.item()`、日志、隐式device-host转换、错误stream依赖。
- NCCL长且GPU等待：网络/分片/消息大小/慢rank。
- checkpoint时停顿：序列化/存储，不是kernel。

模式只是线索，要用代码/日志验证。

### 33.6 Nsight Compute 的问题驱动采集

Nsight Compute看单kernel的吞吐、occupancy、寄存器、共享内存、memory coalescing/cache、warp状态、tensor core等。指标集越全可能重放多次，显著改变执行。只选择已知热点、代表shape和必要sections。

采集前确认kernel名称/launch次数，过滤到一个稳定迭代；报告工具/driver/容器版本。不要从一个小shape推断所有上下文。

### 33.7 Roofline 思维

判断算子更受计算还是内存带宽约束：算术强度低且接近带宽上限，优化访存/融合；算术强度高但计算利用低，检查tensor core/dtype/tiling/occupancy。实际统一内存与cache复杂，roofline是模型而非唯一真相。

比较有效工作量：GEMM FLOPs、attention token/head、归一化元素；不能只看kernel毫秒，shape不同。

### 33.8 Occupancy不是目标函数

高occupancy可隐藏延迟，但寄存器/共享内存/warp调度与指令效率共同决定。为了提高occupancy减tile可能降低数据复用。cuTile配方也强调occupancy、latency、num_ctas和平台调参。[SX11] 用端到端和热点基准选择，不追求一个指标100%。

### 33.9 数据布局与连续性

张量shape相同，stride/layout不同可触发拷贝或慢kernel。测试contiguous/non-contiguous、channels-last/row-major、对齐、padding。自定义kernel要声明支持的stride或显式拒绝；不要默默把 `.contiguous()`成本排除基准。

模型服务的KV layout、量化packing和attention backend由引擎决定，随版本变化。profile前记录backend日志。

### 33.10 混合精度正确性

FP32 reference与BF16/FP16/FP8/NVFP4比较；根据量级设置绝对/相对容差，并测试累积误差。FP16指数范围、BF16尾数、FP8/NVFP4 scale各不同。某个随机输入通过不够，加入极小/极大/零/重复/非正态和业务分布。

训练检查forward、gradient、optimizer与多step；推理检查logits/生成任务。量化比较任务质量和结构输出，不要求逐token等同。

### 33.11 NaN/Inf 定位

记录首次出现层/step/输入hash。打开框架anomaly/debug会变慢，只在小复现。逐层检查输入、权重、激活、loss、gradient norm和loss scale；二分禁用优化kernel/精度。不要全局 `nan_to_num`继续训练。

若只在特定shape/并发出现，可能未初始化/越界/竞态；运行Compute Sanitizer（支持状态见S29）和单元/压力测试。工具命令以当前CUDA文档。

### 33.12 自定义算子的 Reference 合约

Reference要简单可信，通常用PyTorch/NumPy官方算子高精度。生成器覆盖shape/dtype/layout/mask。每case记录seed；失败保存最小输入。误差比较允许值由算法推导/业务，不能优化作者自行放宽到通过。

训练算子用autograd gradcheck/数值梯度（适用dtype/规模）和forward/backward。融合cross-entropy要检查ignore index、reduction、极端logit；RMSNorm检查epsilon/shape；attention检查causal/padding和长序列。

### 33.13 非确定性

原子归约、并行顺序和某些库算法可能非确定。项目区分“统计可重复”与“bitwise”。若需要确定性，启用框架确定性选项并记录性能代价；不支持时明确。评测使用容差/分布，不把微差当错误，但结构/安全规则仍严格。

### 33.14 CUDA Graph

Graph捕获可降低重复launch开销，适合shape稳定；动态shape/内存分配/某些collective可能限制。引擎通常自动管理，用户不应再套一层。profile确认capture/replay；容量预算graph私有内存。升级后重新验证。

### 33.15 编译与自动调优缓存

Triton/cuTile/torch.compile等可能按shape编译并autotune。冷启动可能分钟，cache需要可写/配额；多个进程并发编译会放大。生产预编译常见shape，未知shape有回退/上限。cache key与版本/架构关联，不能跨GPU盲复制。

### 33.16 torch.compile 与 graph breaks

若使用，先确认Spark/容器版本支持。日志识别graph breaks/recompile；动态Python、数据依赖控制可能阻止融合。性能比较含编译摊销。编译后正确性覆盖不同shape。频繁recompile导致延迟/磁盘cache，不应只看一个热case。

### 33.17 Attention backend

Flash attention、Triton、原生等支持dtype、mask、head_dim、架构不同。模型/引擎可能自动选。记录实际backend；遇到问题用受支持reference回退做二分。不要通过安装任意flash-attn源码破坏容器。

### 33.18 Unified Memory 与 page 行为

Spark CPU/GPU共享物理池，但软件仍可能做分配/映射/页管理。`cudaMemGetInfo`不是完整可回收容量。[S10] profile结合 `/proc/meminfo`、进程RSS、page faults、swap和应用。避免多个CPU副本、无界page cache/pinned buffer。

发生swap抖动时吞吐/尾延迟可能剧降；这不是“128GB还能分配”的成功。容量门按无严重swap的稳定服务。

### 33.19 NCCL Profile

多机先nccl-tests，再应用。时间线看collective与compute重叠、消息大小、慢rank。网络变量绑定真实CX7接口；日志确认。应用通信变慢可能是一个rank数据/计算慢导致其他等待，不一定网络。

### 33.20 CPU/GPU 并发

tokenizer、数据、视频decode与GPU可流水，但worker过多争CPU/UMA。Nsight Systems看线程和GPU空洞；逐级worker/prefetch。进程affinity实验记录，混合P/E核不凭直觉绑定。[S32]

### 33.21 I/O 与 checkpoint

训练profile把checkpoint单独范围；优化器序列化、压缩、网络盘会阻塞。异步checkpoint需要一致性/内存额外副本；不能只看step吞吐。推理模型首次load/权重mmap也受NVMe/page cache。

### 33.22 服务 Profile 与隐私

在合成/脱敏请求采集，避免trace含prompt/文件名。选代表长度，低流量影子实例；不要在生产全量打开。与入口request ID关联，但报告外送哈希化。

### 33.23 回归基线

每个核心算子/模型保存正确性、微基准和端到端三层。升级时同矩阵重跑，阈值考虑噪声。小幅kernel改善但端到端退化，拒绝。性能通过、质量失败，拒绝。结果附原始数据和脚本。

### 33.24 优化停止条件

当热点占比低、收益小于噪声/维护、安全/正确性风险，停止。官方库新版本已更快时删除自定义。优化工作必须有feature flag与回退；没有回退的实验kernel不进入关键服务。

### 33.25 Profile 交付物

问题陈述、版本矩阵、输入分布、采集命令、原始报告hash、关键截图/统计、瓶颈证据、改动、正确性、性能、多shape结果、回退和剩余风险。只给一张GPU利用率截图不构成分析。

## 34. 持续集成：ARM64、GPU 与模型项目的分层流水线

### 34.1 为什么普通CI不够

普通x86无GPU runner可做格式、静态检查和CPU单测，但不能证明ARM64 wheel、CUDA kernel、GB10、统一内存、多机网络和真实模型。反过来，把所有PR直接交给共享Spark既慢又危险。需要分层：廉价/安全检查尽早，稀缺GPU验证在受控工件后。

本地开发入口同样分层：VS Code 的 ARM64 本地安装或 NVIDIA Sync 远程模式可提供编辑体验，但编辑器连接不代替可重复容器、锁文件和 CI；远程扩展取得的主机权限按开发账号审计。[SX18]

### 34.2 四层流水线

**第一层：无GPU静态门。** Markdown/YAML/JSON schema、shellcheck、Python lint/type、secret scan、license、依赖清单、Dockerfile策略、单元测试。可在托管x86执行，避免运行不可信代码所需的高权限。

**第二层：ARM64构建门。** 在干净aarch64 runner构建wheel/image，检查manifest/ABI/SBOM，运行CPU/import。输出签名/哈希工件，不直接发布生产。

**第三层：Spark单机门。** 只拉第二层批准工件；CUDA smoke、kernel正确性、模型小smoke、API契约、恢复。使用合成/公开小数据和最小scope token。

**第四层：性能/多机/发布门。** 定时或人工批准；代表模型/数据、压力、Nsight/NCCL、质量和金丝雀。通过才promote digest/model。

### 34.3 自托管runner风险

GitHub官方说明自托管runner不像托管runner每作业都有干净隔离，维护/清理由用户负责。[SX30] 公共fork PR或不可信代码可读取runner上的其他repo、token、模型或主机。Spark runner不接受任意外部PR执行；使用审批、隔离组织/仓库、短期runner或每作业重建环境。

Runner用户不加入docker group，除非流水线确需且隔离；Docker socket等同root。GPU测试可用受控调度服务，而不是给workflow全宿主权限。

### 34.4 触发与并发

PR触发静态/ARM build；单机GPU在label/批准后；性能/双机在merge/夜间/发布。设置concurrency group，避免两个70B任务挤同Spark。取消旧commit任务，取消传播到容器/子进程，防僵尸占内存。

流水线有总超时、stage超时、磁盘配额和清理finally。清理只针对本次run ID命名资源。

### 34.5 工件晋级而非重复构建

ARM层构建 `image@digest`/wheel hash，Spark层测试同一工件；发布层promote registry tag，不重新 `docker build`。否则测试与发布不是同一对象。模型量化也同理：转换产物hash通过质量后晋级。

工件有provenance：source commit、builder image、依赖lock、命令、SBOM。[SX34] 签名工具按组织标准，不在本分册指定。

### 34.6 Secret

静态/外部PR无secret；模型下载使用只读短期token，仅给受控分支/job；发布token只在最终受保护environment，需审批。脚本禁止 `set -x`，日志脱敏。自托管runner job后确保凭据/`~/.docker/config.json`/HF cache token不残留。

模型许可若需个人点击接受，CI用组织批准service account并记录，不借开发者长期token。

### 34.7 缓存

依赖、Docker layer、模型cache可加速，但cache key包含架构、Python/ABI、base digest、lock hash、模型revision。缓存是不可信输入边界：外部PR不能写生产cache；恢复后验证hash。容量水位、LRU/保留和并发lock。

不要缓存包含secret的home/runtime。模型cache大且受许可，独立内部镜像优于任意CI cache。

### 34.8 测试标记

用pytest等标记 `unit`、`arm64`、`gpu`、`slow`、`model`、`multinode`、`destructive`。[SX31] 默认PR不运行破坏性。每个测试声明资源、预计时长和数据；跳过必须说明原因，不能让“没GPU所以skip”被视为通过生产门。

### 34.9 GPU smoke

底层：主机`nvidia-smi`、官方CUDA容器。框架：import/device/小matmul同步。项目：最小模型/算子。检查实际GPU路径、无CPU fallback。失败保存主机/镜像/日志，但脱敏。

Runner开始/结束检查无其他容器/进程；共享环境只允许调度器分配，不能误kill用户作业。

### 34.10 模型下载测试

大模型不在每PR重下。维护小公开smoke模型覆盖加载/API；目标模型在夜间/发布。目标manifest先验证；cache缺失明确失败/下载。离线门在断外网环境从内部模型仓库启动。

### 34.11 数值门

自定义kernel/量化测试与高精度reference，多shape/dtype/seed。保存失败case。容差配置版本化，改容差需review，不能随代码PR悄悄放宽。

### 34.12 训练门

短训练至少两次：连续与checkpoint恢复；验证loss有限、参数更新、产物结构和加载。数据用合成/公开，不使用生产隐私。完整质量训练不是CI每PR，但发布有离线评测。

### 34.13 API契约门

启动服务、等待ready、models、普通/stream、无效模型、超长、取消、重启。端口绑定随机本地，避免冲突；服务日志与容器生命周期归run。不得仅curl根页。

### 34.14 RAG门

小固定语料索引；已知答案/引用；无答案；恶意文档；ACL两租户；重建索引。外部API用mock或受控sandbox，CI不发送真实数据。

### 34.15 多模态门

小合成图/短视频；文件decode、输出尺寸/帧/时间引用；恶意/超大在限制前拒绝。golden输出允许版本容差，明显全黑/NaN失败。

### 34.16 多机门

串行执行两机资源锁；检查版本矩阵一致、接口、ping/SSH、NCCL，再Ray/MPI/应用。结束恢复本项目服务但不改系统netplan。节点故障测试在专用环境。

### 34.17 性能门与噪声

固定环境/输入、warmup/repeat，保存原始结果。PR只做宽松回归（防数量级退化）；正式发布做稳定长测。阈值基于历史分布，不用单次峰值。机器同时运行其他任务则结果invalid而非失败/通过。

### 34.18 安全门

镜像漏洞/SBOM、secret、许可证、Dockerfile不允许privileged/未固定下载、端口、非root（可行时）、模型remote code。风险例外有期限/负责人。扫描器误报可豁免但保留证据。

### 34.19 数据库与volume迁移门

OpenWebUI/图数据库/RAG schema升级前复制测试volume，运行迁移/回滚/备份恢复。CI使用临时volume，退出删除；生产volume不挂CI。

### 34.20 OTA兼容夜间门

金丝雀Spark更新DGX OS后，运行底层、框架、关键模型、性能、NCCL；输出兼容矩阵。失败不推进其他节点。旧环境仍可接流量直到新门通过。[S08]

### 34.21 失败分类

代码失败、环境漂移、外部下载、资源不足、机器故障、性能噪声分别标。自动重试仅短暂网络/调度，最多有限次数；确定性测试失败不靠重试变绿。重复flaky隔离并有负责人，不能永久忽略。

### 34.22 清理

每run唯一前缀；停止本run容器/进程；删除临时volume/网络/目录；保留失败日志/小工件。不得 `docker system prune -a --volumes`。清理失败告警并阻止下个大作业。

### 34.23 发布

发布清单引用通过的run、image/model digest、质量/性能/安全、版本矩阵、rollback。用不可变digest部署；tag仅别名。部署后production smoke，失败自动/人工切旧digest。

### 34.24 Runner维护

主机Dashboard更新窗口、磁盘、Docker/cache、账号/key、runner软件、时间、证书、PSIRT。runner本身不是生产模型服务，最好隔离；同机则严格调度。定期从恢复镜像/配置重建runner证明无手工雪花。

### 34.25 最小流水线交付

CI定义、runner基线、权限模型、工件仓库、测试清单、资源锁、超时/清理、报告schema、发布保护、事故runbook。只有一份能跑 `pytest` 的YAML不构成GPU产品CI。

## 35. 可重复实验、数据谱系与模型评测

### 35.1 实验单位

一次实验是不可变输入集合与一个执行事件，不是notebook文件。输入包括主机/镜像、代码、模型、数据、配置、seed；事件包括开始/结束、日志、指标、产物、退出状态和操作人。生成唯一run ID，任何重跑产生新ID并引用parent。

### 35.2 配置解析

默认、配置文件、环境、CLI有优先级。启动时输出最终解析配置并脱敏；配置schema验证未知字段/类型/范围。拼写错误不能静默忽略。记录单位，例如MiB/GiB、token/字符、秒/毫秒。

### 35.3 Seed

记录Python/NumPy/torch/JAX/数据sampler和分布式seed；worker seed派生。固定seed不保证GPU bitwise，说明确定性级别。数据顺序与world size改变可能改变训练；记录sampler state。

### 35.4 数据manifest

列文件/对象ID、hash、大小、schema、许可、时间范围、split和变换。大数据用分层hash/对象版本，不必把每行写Git。manifest本身不可变，过滤生成新版本。删除/更正保留lineage。

### 35.5 代码状态

保存commit、submodule、dirty diff。生产禁止dirty或把diff作为artifact。外部脚本固定commit/hash，不在运行时curl main。生成代码/配置也保存生成器版本。

### 35.6 环境状态

容器digest优于pip freeze，但同时保存框架版本。主机DGX OS/driver/firmware、CPU/GPU架构。环境变量只保存白名单非secret；关键性能flag显式。

### 35.7 模型身份

仓库@commit、文件hash、tokenizer、template、generation config、custom code、量化/adapter lineage。服务返回model别名映射到不可变身份。模型许可版本随记录。

### 35.8 指标schema

定义名称、单位、方向、聚合、样本数和版本。`latency`必须说明端到端/TTFT/token、p分位。训练loss说明reduction/token。指标schema变更不能与历史直接画一条线。

### 35.9 原始与派生

原始日志/逐请求（脱敏）与汇总分开；汇总脚本版本化。图表可重生成。手工复制表格易错，报告引用run/artifact。

### 35.10 质量评测集

分开发集、回归集、最终保留集；避免反复prompt调优污染。样本覆盖正常、边界、拒答、安全、中文、长上下文、工具、多模态。每个有来源/授权/期望/评分。

### 35.11 LLM评分

LLM-as-judge可辅助但有偏差/位置/自偏好。固定judge/revision/prompt，随机顺序，抽样人工；关键安全用确定规则/专家。报告置信/一致，不只一个分数。

### 35.12 结构化输出

JSON schema、必填、枚举、数值范围、引用ID可程序验证。自然语言内容另评。解析失败率是指标，不能丢弃失败样本后只算成功。

### 35.13 RAG评测

检索recall/precision、rerank、答案、引用、无答案、ACL分别。记录召回chunk。生成错与检索错分开。索引/embedding版本是实验输入。

### 35.14 多模态评测

输入文件hash、分辨率/帧/采样、任务标签。生成图固定参数/盲评；VLM事实/OCR/时序；视频时间引用。隐私数据不进入共享artifact。

### 35.15 训练评测

base、checkpoint generations、adapter/merged/quantized同集比较。报告方差/seed。train loss不作为唯一选择。通用能力/安全退化门。

### 35.16 性能实验设计

假设、单变量、对照、warmup、重复、样本量、系统稳定。随机化顺序减少热/温度趋势。记录其他负载。结果无显著/小于噪声也应报告。

### 35.17 失败实验

失败状态、阶段、错误、日志、部分产物隔离。不要只保留成功造成幸存者偏差。相同失败聚类，触发退出。

### 35.18 实验注册表

可用Git+对象存储/追踪平台，要求可导出。注册表记录run关系、工件URI/hash、状态、所有者、保留。平台不是证据替代，底层工件仍可读。

### 35.19 保留策略

保留配置/manifest/汇总/最佳与里程碑；大cache可重建；敏感原始按政策。删除记录。模型/checkpoint发布与研究run分层。

### 35.20 复现实验

由未参与者在新容器/目录按README复现小结果；不能使用作者shell历史。离线/新主机复现更强。差异记录，不把失败归为“机器问题”无证据。

### 35.21 可重复与持续升级

旧环境可重现不代表应生产。保留旧artifact用于解释，在新安全版本复评。报告同时列历史/当前。过期依赖隔离，限制运行。

### 35.22 Notebook卫生

线性可执行、重启kernel全跑、参数化、输出大小/敏感清理。核心逻辑模块化测试。安装命令不藏在中间cell。保存kernel/env身份。

### 35.23 人工评审

评审表随机/盲、明确标准、冲突仲裁、标注者背景、隐私。不能让模型作者独自选最好样例。保留聚合与合规原始。

### 35.24 实验签署

上线候选由模型、平台、安全/数据所有者确认：身份、质量、性能、许可、回滚。签署引用run ID，不在聊天口头批准。

### 35.25 最终交付

复现说明、版本矩阵、数据/模型manifest、配置、测试、原始指标、报告、产物hash、限制/失败/退出。没有限制说明的“最佳模型”不是完整交付。

## 36. API、服务化与客户端兼容工程

### 36.1 API契约不是“OpenAI兼容”四个字

明确支持endpoint、请求字段、stream格式、usage、错误、模型名、工具、reasoning、多模态、取消和幂等。不同vLLM/TRT/llama.cpp/Ollama/NIM子集不同。发布OpenAPI或契约测试版本。

### 36.2 模型别名

客户端用稳定别名，路由映射到revision/digest；响应/审计记录真实身份。别名切换金丝雀，可回滚。禁止用户提供本地文件路径当模型。

### 36.3 身份认证

引擎通常不承担完整企业auth；网关验证用户/service、短期token/mTLS按组织。模型后端仅内网/localhost。API key哈希/轮换/撤销，日志不打印。

### 36.4 授权

用户/租户允许模型、数据、工具、最大资源。认证不等于授权。RAG ACL贯穿检索；agent工具单独。管理员endpoint隔离。

### 36.5 TLS

外部连接TLS，证书自动轮换/监控。内部按威胁评估。自签仅开发，客户端明确导入，不关闭验证。私钥不进容器image/Git。

### 36.6 请求限制

HTTP body、图片/视频、输入token、输出token、并发、队列、deadline。网关粗字节+应用精确token。超限返回稳定错误，不先完整读入内存。

### 36.7 超时

连接、header、body、排队、模型、stream idle分别。客户端deadline传播后端；超时取消GPU任务（引擎支持时）。不能网关超时后后端继续长生成。

### 36.8 重试

只对安全短暂错误；指数退避/jitter/上限。生成非幂等，重复可能双计费/动作。request ID/幂等键用于应用事务，不假设模型输出相同。

### 36.9 流式

定义SSE/chunk、终止、错误中断、心跳。代理缓冲可能破坏实时。客户端断开传播取消。测慢客户端背压，服务器不无限buffer。

### 36.10 队列

有界、按租户/优先级；交互与batch分池。排队时间可见。满则429/503+retry提示，而非OOM。公平避免大请求饿死小请求。

### 36.11 健康

liveness进程、readiness模型/依赖、deep合成请求。负载均衡只向ready。模型加载期间不ready；依赖退化可降级。health不泄露版本/secret给公网。

### 36.12 版本

API schema版本与模型版本分开。新增字段向后兼容，删除/语义变更新版本。客户端feature detection。错误码文档化。

### 36.13 错误模型

统一HTTP status+机器code+安全message+request ID；内部detail入脱敏日志。区分验证、授权、限流、超时、模型、依赖。不要把Python traceback给用户。

### 36.14 结构输出

schema验证，失败可有限修复/重试并计数。tool call参数在执行前类型/allowlist/授权。模型文本永不直接拼shell/SQL。

### 36.15 多模态上传

预签/分块/隔离存储，类型magic、大小/像素/时长、病毒/解码沙箱。请求引用对象ID，后端检查租户。处理后按保留删除。

### 36.16 RAG API

返回答案、引用结构、文档版本、模型和可选检索trace（授权）。不要返回用户无权chunk。索引更新一致性/新鲜度字段。

### 36.17 Agent API

任务状态机、计划/工具/审批、取消、budget。写动作两阶段：提议→批准→执行。webhook签名。不会因重试重复外部动作。

### 36.18 可观测头

生成request/trace ID；接收可信上游ID需验证防注入。传播到网关/应用/模型/工具。不要把用户PII作label。

### 36.19 指标

请求率、排队、TTFT、token、并发、取消、错误、OOM/拒绝；按模型/租户有限基数。prompt不作label。usage计算与tokenizer一致。

### 36.20 日志

默认不含prompt/response；需要审计记录hash/元数据，受控采样正文。secret/authorization header过滤。保留/访问/删除。

### 36.21 限流

按请求、token、并发和成本；长请求不能绕过。突发桶+持续。内部服务也限，防失控客户端。返回剩余额度按政策。

### 36.22 多租户

队列、cache、日志、RAG、模型权限隔离。共享KV/prefix cache评估。每租户配额和删除。渗透越权。

### 36.23 部署

容器digest、只读root（可行）、非root、最小mount、restart backoff、graceful shutdown。SIGTERM停止接新请求、完成/取消、释放。加载大模型考虑启动探针。

### 36.24 金丝雀

按用户/流量影子/小比例，新旧比较质量/性能/错误。生成输出影子不展示用户，数据合规。达到门切别名。旧保回滚。

### 36.25 客户端SDK

固定超时/retry、stream解析、错误、模型别名。Python/JS/curl契约。不要让每团队手写不一致。SDK版本与API矩阵。

### 36.26 负载测试

请求长度/输出/到达分布真实；open/closed模型说明。逐级到饱和，找膝点、错误、尾延迟。不会把生成内容写满日志。压测隔离。

### 36.27 故障测试

后端重启、worker丢、模型加载失败、磁盘、外部API超时、网络断、客户端取消。验证有界失败、错误正确、恢复无手工隐藏步骤。

### 36.28 安全测试

无auth、越权模型/RAG、超大body、路径、SSRF、prompt injection工具、CORS、websocket/SSE、header/log注入、rate bypass。模型安全与Web安全都做。

### 36.29 兼容测试

旧SDK→新服务、新SDK→旧服务（支持范围）、字段未知、stream、Unicode/中文、多模态。模型切换时chat template/tool parser重新。

### 36.30 退出

保持开放API/数据导出，客户端不依赖引擎内部字段。迁移后撤销旧endpoint/DNS/token、导出审计、删除数据。旧模型可回滚窗口后封存。

## 37. 可观测性、SLO 与故障定位体系

### 37.1 观测目标

观测为决策服务：用户是否成功、系统是否接近容量、变更是否回归、故障在哪层。不是收集所有日志。每个signal有所有者、阈值、行动和保留。

### 37.2 SLI/SLO

可用请求成功率、TTFT/端到端/stream间隔、质量/结构成功、RAG引用、作业完成、checkpoint恢复。SLO有时间窗口和排除规则。模型“返回200但答案空/JSON坏”不是成功。

### 37.3 错误预算

允许失败预算驱动发布/稳定性。消耗快暂停功能发布；不要为了SLO隐藏错误/扩大超时。质量与延迟可有独立预算。

### 37.4 指标层级

主机：内存/swap/磁盘/inode/网络/温度/电源/failed。容器：CPU/RSS/重启/log。GPU：利用/进程/kernel/错误。框架：batch/cache/compile/NCCL。应用：请求/队列/token/质量。业务：任务成功。

### 37.5 UMA指标

联合 `MemAvailable`、SwapFree、cache、进程RSS/PSS、容器、OOM和引擎；不伪造“GPU显存剩余”。阈值由压测。Swap持续增长/major fault/尾延迟是压力信号。[S10]

### 37.6 指标基数

模型有限枚举；用户ID、prompt、request ID不作label。高基数会压垮Prometheus。详细request用trace/log。指标命名、单位、计数器、在线服务与批作业的通用实践以一手规范为准。[SX33]

### 37.7 在线服务指标

请求/错误、在途、queue、TTFT、decode、输入/输出token、取消、超时、拒绝、model load、cache。按status/error code。直方图bucket适合目标SLO。

### 37.8 批作业指标

开始/结束/状态、处理样本/token、最后成功时间、checkpoint、重试。不要只有“当前运行”gauge。离线作业结束可写push/事件按平台。

### 37.9 训练指标

loss/lr/grad norm/loss scale、tokens/s、step、data wait、checkpoint耗时/成功、NaN、峰值内存。训练样本正文不进日志。global step恢复监控。

### 37.10 RAG指标

embedding/search/rerank/generation、candidate数、引用验证、无答案、索引版本/新鲜度、ACL拒绝。在线无gold不把相似分数当质量；离线评测另报。

### 37.11 多模态指标

输入像素/帧/时长、decode失败、队列、丢帧、实时因子、输出文件验证。摄像头当前帧年龄。隐私不以文件名标签。

### 37.12 多机指标

节点/rank健康、collective时间、网络counter/error、Ray/MPI资源、慢rank、模型shard。单节点失效聚合成服务告警并保留节点细节。

### 37.13 日志结构

JSON或一致字段：时间UTC、level、service/version、host/container、request/run/trace、event、error code、脱敏detail。避免多行trace难检索，但异常stack可独立字段。

### 37.14 日志级别

正常info不逐token；debug有期限/采样。warning可行动；相同错误限速聚合。启动打印版本/配置摘要但无secret。模型下载进度不无限日志。

### 37.15 审计日志

登录、模型/配置发布、secret/权限、工具执行、数据导出/删除、系统更新。不可由普通服务用户修改，时间同步，保留政策。审计与调试日志分开。

### 37.16 Trace

入口→应用→模型→检索/工具 spans，记录阶段/长度桶/status，不正文。OpenTelemetry提供通用语义/SDK方向。[SX32] GPU kernel用Nsight，不强行每kernel OpenTelemetry。

### 37.17 采样

错误/慢请求全采样（合规），正常低比例；尾采样需buffer。敏感端点更低/禁正文。采样率记录，否则统计偏差。

### 37.18 Dashboard

平台总览、服务SLO、容量、版本/变更、多机、训练分别。一个大屏不能服务所有。每图有单位、窗口、阈值/链接runbook。DGX Dashboard作为设备视图，不替应用。[S04]

### 37.19 告警

面向症状/行动：SLO burn、磁盘水位、OOM/restart、模型not ready、checkpoint失败、NCCL。瞬时GPU高不是告警。分严重度、抑制维护、去重。

### 37.20 容量告警

磁盘正常/停止下载/紧急，模型cache增长；内存低+swap+尾延迟组合；queue饱和；网络错误。告警带当前版本/大户/安全操作，不自动广域清理。

### 37.21 Runbook链接

告警→影响、确认命令、可能原因、缓解、升级、禁止动作。命令有前提。例：OOM不先重装driver；磁盘不prune volumes；NCCL不无限timeout。

### 37.22 变更关联

部署/模型/系统更新写事件到图表；回归迅速关联。没有变更也检查流量/数据。配置/模型切换与代码发布同等标注。

### 37.23 Golden signals扩展

延迟、流量、错误、饱和，再加质量/新鲜度。AI服务可能低错误但质量退化；离线评测/在线结构/用户反馈组合。

### 37.24 合成监控

周期小请求检查ready+生成/结构，使用合成prompt，无敏感。RAG固定小文档/引用。不能太频繁占GPU；失败区分服务/评测资源。

### 37.25 黑盒与白盒

黑盒从客户端测DNS/TLS/auth/API；白盒内部metric。两者都要。容器health通过但网关证书坏时，黑盒发现。

### 37.26 时间同步

多机/trace/审计依赖NTP。监控偏差；时间跳变影响延迟。使用UTC存、当地显示。首次部署timedatectl确认。

### 37.27 保留与成本

高频metric、trace、log存储有成本/隐私。按用途保留；聚合降采样；事故/审计更久。删除政策。禁止无限Docker JSON log填盘。

### 37.28 故障现场

自动/手工bundle：版本、时间、资源、进程、服务log、kernel、请求ID、网络；脱敏。采集本身低风险。Field diagnostics另按S39，不等同日常bundle。

### 37.29 事后复盘

影响、时间线、检测、根因/促成、有效/无效缓解、修复/负责人/截止、测试/runbook。无责但具体。不是“重启解决”。

### 37.30 观测验收

每SLO可计算；每告警能行动；版本/变更可关联；敏感字段审查；负载下观测不成为瓶颈；故障演练能触发预期告警/trace。

## 38. 升级兼容矩阵与生命周期控制

### 38.1 变更维度

DGX OS/kernel/driver/firmware；Container Toolkit/Docker；NGC base；框架；引擎；模型/tokenizer/template；量化/engine；应用/schema；数据/索引；网络/交换机。每次尽量一维。

### 38.2 兼容矩阵行

一个批准组合是一行，不是“最新”。字段含主机、firmware、image digest、framework、model、app、data schema、tests、日期、状态/负责人。OEM单独。

### 38.3 状态

候选、验证、批准、金丝雀、生产、弃用、封存、禁止。安全漏洞可直接禁止。每状态准入/退出。旧组合可复现但不一定允许联网运行。

### 38.4 更新来源

DGX Release Notes/Known Issues、Dashboard、NGC release/catalog、框架/模型release、PSIRT、上游security。订阅并定期，不靠偶然发现。[S02][S57][S59]

### 38.5 主机更新

Founders首选Dashboard；备份/恢复/维护。[S08] 金丝雀→底层smoke→关键项目→性能/NCCL→观察→推进。OEM厂商流程。

### 38.6 Driver/CUDA

容器用户态与主机driver兼容，按S45。新容器不能携内核driver替代。矩阵测试最小CUDA+框架+模型。不要为一个包主机降driver。

### 38.7 Kernel/Firmware

更新可能影响网络、显示、电源、多机。重启后inventory、日志、CX7、NCCL、存储。固件回滚能力按厂商，不假设可降级。

### 38.8 Container Toolkit/Docker

测试GPU exposure、compose、用户/权限、restart、日志、Swarm（若用）。daemon配置备份/JSON。docker group风险不变。

### 38.9 基础镜像

更新Ubuntu/Python/CUDA/cuDNN/TensorRT，所有扩展wheel重建。比较SBOM/漏洞、包、API。不要在旧image tag上原地pip升级生产。

### 38.10 PyTorch/JAX

import/device、算子/数值、训练恢复、compile、数据、性能。自定义extension重建。checkpoint兼容实际加载。默认变化记录。

### 38.11 vLLM

模型支持、CLI、engine、attention、parser、API/stream、Ray脚本、内存/perf。固定官方新playbook；旧客户端契约。[S14]

### 38.12 TensorRT-LLM

默认重建engine；转换/API/config/插件/量化、多机。旧engine只在证据支持时复用。[S15]

### 38.13 llama.cpp

重新编译、CLI/template/GGUF/MTP/API/perf。固定commit并并行端口。旧GGUF加载/质量。

### 38.14 Ollama/WebUI/LM Studio

model manifest、API、服务、UI数据库schema/volume备份、管理员/auth。先复制volume迁移。客户端SDK。[S21][S22][SX16]

### 38.15 Model revision

视同代码+数据变更；许可、文件hash、tokenizer/template、质量/安全/perf。别名金丝雀。不能浮动main。

### 38.16 量化

转换工具/recipe/校准/目标引擎组成矩阵。引擎升级可能重做。高精度基线保留。

### 38.17 Adapter

base revision、PEFT格式、target、merge/export。新base不能无验证加载旧adapter。评测。

### 38.18 RAG

parser/chunk/embedding/vector/rerank/LLM；换embedding新索引双写/切换。schema/ACL/引用。回滚旧索引。

### 38.19 数据schema

向前/后兼容、migration、备份、回滚。不可逆先复制。应用新旧读写策略。训练manifest新版本。

### 38.20 多模态

codec/model/workflow/custom node/UI；golden非像素严格但质量。上传安全。生成metadata。

### 38.21 多机

节点一致、NCCL、Ray/MPI、网卡/交换机。滚动异构通常不运行TP；维护统一。系统更新重基线。

### 38.22 回滚分类

应用/image可切旧；模型别名；索引指针；数据库可能需restore；host/firmware不保证降级。每变更写实际可行回滚，不能模板写“回滚”。

### 38.23 数据向前写风险

新应用写旧版不能读的数据，切旧image仍坏。部署前兼容/双写/feature flag。模型服务无DB较易；WebUI/RAG需重点。

### 38.24 金丝雀选择

代表流量/用户但保护隐私。影子不执行工具/写动作。比较结构/质量/延迟/错误/资源。足够观察周期。

### 38.25 性能阈值

相同输入/状态；允许噪声；TTFT/decode/throughput/UMA。改进不以质量换。新安全修复小退化可风险决策并记录。

### 38.26 安全升级

紧急CVE缩短测试但不跳过底层/关键smoke；补偿控制/隔离。之后补全。旧脆弱image移生产权限。

### 38.27 EOL

上游/容器/模型停止支持前通知、替代、迁移、归档。无法更新的项目隔离或退出。entitlement/支持合同确认。

### 38.28 证据包

变更票、release、diff、矩阵、备份、测试原始、质量/性能/安全、批准、部署/观察/回滚。审计可重建决定。

### 38.29 矩阵自动化

CI读取期望矩阵，preflight实际；不一致停。依赖更新机器人只提候选PR，不自动生产。动态catalog变化提醒。

### 38.30 生命周期验收

所有生产组合有状态/所有者/最后测试/下次复核/EOL；无孤儿模型、旧token或不可读engine；季度演练一个升级和一个回滚/恢复。

## 39. 模型、数据与容器供应链：从下载到可撤销发布

### 39.1 目标不是“下载成功”

DGX Spark 项目常把权重、数据、Python 包和容器分别从 Hugging Face、NGC、PyPI、Git 仓库取得。四条链最终在同一进程相遇：权重可触发自定义模型代码，数据可污染评测，wheel 可装载本地共享库，image 可取得 GPU、网络与挂载目录。供应链验收必须回答来源、身份、许可、完整性、执行面、批准人、去向和撤销方式，而非只证明文件能打开。[S07][S45][SX34]

### 39.2 制品身份表

每个制品记录逻辑名、上游命名空间、不可变版本、内容摘要、架构、许可、下载时间、下载工具版本、父制品、用途和保留期。模型还记录 revision、量化格式、分词器与 chat template；容器记录 digest、基础镜像和目标架构；wheel 记录 Python/ABI/platform tag；数据集记录 split、配置、过滤与抽样规则。可变标签只用于发现，不进入批准清单。[S07][SX25]

### 39.3 入口隔离

下载区与运行区分开：下载账号只写隔离缓存，生产服务只读已晋级制品库；外部 URL、重定向和域名经过允许清单；私有模型 token 不出现在命令历史、镜像层、notebook 输出或编排文件。需接受许可的 gated 模型由具名账号确认，不能把个人 token 当团队服务身份。[S07][S14][S15]

### 39.4 内容寻址

文件型制品用 SHA-256 清单连接元数据与字节。标准命令 `sha256sum FILE` 只计算内容摘要，不证明发布者身份；因此摘要必须来自独立可信通道或由组织在隔离区首次接收时签章。目录不能只散列目录名，应生成排序稳定的文件清单，记录符号链接和大小，并在移动、备份、恢复后复核。

### 39.5 Git 来源冻结

源码构建记录远端 URL、完整提交号、子模块提交和工作区 diff。`git rev-parse HEAD` 说明当前提交，不能说明工作区干净；`git status --short` 为空才排除普通未提交改动，构建脚本生成物和被忽略文件还需清单。官方 playbook 也应固定提交，而不是长期执行默认分支上的最新命令。[S51]

### 39.6 模型自定义代码

启用远程自定义代码相当于执行上游 Python。先在无秘密、无生产挂载、网络受限的隔离容器中审阅入口；核对动态 import、下载器、shell 调用、反序列化与环境变量访问。能由标准架构加载时关闭该能力；必须启用时固定模型 revision 与代码 revision，并把审阅结果与权重摘要绑定。权重可信不自动使配套代码可信。

### 39.7 反序列化边界

优先采用面向张量的受限格式；对 pickle 或可执行 checkpoint 只在隔离区转换。转换前后比较参数名、形状、dtype、抽样数值和基准输出，不能仅凭转换进程退出码晋级。优化 engine、GGUF、LoRA adapter 与基础模型之间建立显式依赖，撤销基础模型时能找到全部派生物。[S20]

### 39.8 容器入口

拉取后检查镜像架构、digest、用户、entrypoint、环境和声明卷。`docker image inspect IMAGE` 是元数据证据，不是漏洞扫描；实际启动配置还要以 `docker inspect CONTAINER` 核对 GPU、端口、网络、capability、设备和挂载。禁止通过把 Docker socket 交给普通 Web 应用来换取便利。[S06]

### 39.9 镜像分层风险

构建时传入的 token 可能留在历史层，即使后续删除。密钥通过短期 secret mount 或运行时注入，构建日志脱敏；最终镜像使用非 root 用户、最小工具集和明确 entrypoint。开发镜像可带编译器与 profiler，服务镜像只带运行依赖；两者共享源码提交与构建证明，不必共享全部软件面。

### 39.10 ARM64 wheel 审核

wheel 名称的 aarch64 tag 只是兼容性声明。安装前核对 tag、来源、摘要与依赖；安装后用导入测试和动态链接检查验证。`auditwheel show` 可列出 Linux wheel 引用的外部共享库，但不能替组织决定是否允许把某个库打包，也不能把 NVIDIA 驱动库盲目塞进 wheel。[SX25][SX27]

### 39.11 Python 解析锁定

依赖清单同时保存直接依赖、完整解析、索引来源、hash 与 Python 版本。GPU 框架采用 NVIDIA 已验证容器时，以容器 digest 为底座，再锁项目增量；不要用一次无约束 `pip install -U` 把框架、CUDA 扩展和业务库一起漂移。离线 wheelhouse 按 aarch64 与 Python ABI 分目录，防止 x86_64 轮子误入。

### 39.12 本地编译证明

源码 wheel 保存编译器、CMake/Ninja、CUDA Toolkit、目标架构、编译选项、源码提交、补丁和构建日志。若输出含 PTX 与原生 cubin，记录各自目标；具体 `121`/`121a` 选择以项目和 NVIDIA 配方为准，不能从硬件名字猜。相同源码在不同 toolkit 下产物不同，摘要变化应被解释而非覆盖。[S20][S31][SX26]

### 39.13 SBOM 与 MBOM

软件物料表覆盖 OS 包、Python/Node 包、二进制与许可证；模型物料表覆盖权重、tokenizer、配置、adapter、量化/转换工具、数据 lineage 和评测。CycloneDX 等格式可承载组件关系，但自动生成器看不到所有运行时下载和 notebook 手工步骤，必须用执行记录补齐。[SX34]

### 39.14 数据接收

原始数据只读保存，派生数据由脚本生成。入口校验格式、编码、压缩炸弹、路径穿越、异常大记录、个人信息、许可和标签分布；文档/RAG 数据还要检测宏、嵌入对象和提示注入文本。数据“公开可下载”不等于可用于训练或再分发。

### 39.15 数据投毒控制

训练、检索和评测数据分离身份与目录；变更采用差分审阅：新增来源、删除比例、重复率、标签漂移、敏感词和极端样本。随机抽查按来源分层而非只抽总体。将评测答案泄漏到训练集会制造虚假提升，必须用近重复与时间边界检查阻断。

### 39.16 转换链

量化、蒸馏、LoRA 合并、engine 构建和格式转换都是供应链阶段。每阶段输入摘要、工具版本、参数、硬件/软件矩阵、输出摘要、验证报告和父子关系入账。NVFP4 或 TensorRT-LLM engine 不能脱离校准数据与运行时版本被当作通用权重。[S15][SX03]

### 39.17 晋级门

隔离、开发、候选、生产四级仓库使用不同写权限。晋级门至少包含许可、恶意内容、完整性、架构兼容、功能、质量、性能、资源和安全检查。复制到生产仓不是批准的替代；批准记录引用精确 digest，不能只写“最新版模型”。

### 39.18 服务加载门

启动器只接受制品目录中的 manifest；manifest 不在批准状态、摘要不符、依赖父项被撤销或磁盘余量不足时拒绝加载。服务日志输出逻辑 ID 与短摘要，不打印路径中的用户信息和 token。健康端点通过后再跑语义 canary，避免“进程活着但 tokenizer/模板错了”。

### 39.19 漏洞与适用性

CVE 命中只是候选风险：确认组件是否实际存在、版本是否受影响、脆弱代码是否可达、容器是否具备所需权限，再决定修复优先级。反之，扫描未命中也不证明模型自定义代码、提示注入和数据许可安全。结论记录证据和失效日期。

### 39.20 撤销图

发现恶意 wheel、泄漏数据或错误模型后，从制品图反查训练 checkpoint、量化产物、容器、部署和报告。立即冻结下载与晋级，隔离在线副本，轮换关联秘密，保留取证快照，发布替代 digest。只删除入口文件不能撤销已烘焙进镜像或导出的派生物。

### 39.21 离线导入

气隙环境使用签名 manifest 携带全部镜像 tar、wheel、模型分片、许可证和摘要；入口机复核介质与清单，再导入内部仓。导入过程不自动执行包安装脚本；先扫描、后安装。补丁回传只携带批准的日志和指标，训练数据默认不离开边界。

### 39.22 保留与删除

生产当前版、可回滚前版、审计所需 manifest 与最小测试集按策略保留；可重新取得的大模型缓存与不可再生 checkpoint 分级。删除前确认无在线引用、无回滚依赖、无调查 hold，并清除 WebUI/向量库/容器卷里的副本。配额紧张不能成为越权删除理由。

### 39.23 供应商退出

为每个 SaaS、私有 registry、模型许可和 NGC entitlement 记录退出路径：导出格式、替代源、最后可用版本、密钥撤销、缓存合法性和迁移测试。LM Studio、Tailscale 等第三方工具能丰富工作流，但其身份、条款和支持边界不由 DGX OS 自动承担。[SX16][SX17]

### 39.24 验收

随机抽一个在线模型，应在一个查询内定位权重摘要、代码提交、容器 digest、数据/校准版本、批准、测试和所有部署；随机撤销一个非生产候选，应阻止新加载且不影响已批准版本。两项均通过才说明供应链可追溯且可控。

## 40. 故障注入与韧性：把恢复能力做成可重复实验

### 40.1 故障模型

先按层建表：输入损坏、依赖不可得、磁盘满、UMA 压力、GPU 不可见、kernel 失败、进程崩溃、容器重启、网络丢包、节点离线、缓存损坏、权限变更、证书过期和上游限流。每类写可观测征兆、预期保护、恢复目标与禁止动作。没有预期结果的“随机破坏”不是可靠性测试。

### 40.2 爆炸半径

注入只在专用数据、命名空间、端口和账号内进行；先验证备份，设自动终止时间，安排观察人。涉及系统升级、磁盘破坏或管理网的试验用可恢复测试机，不能在唯一生产 Spark 上证明勇敢。双机测试也保留管理通道，避免数据网故障同时切断控制。[S09][S12]

### 40.3 稳态定义

稳态用用户结果描述：成功率、TTFT、生成速率、检索正确率、队列长度、训练步进、checkpoint 年龄和数据完整性。CPU/GPU 利用率只是解释变量。注入前取得同负载基线，注入中标记时间，恢复后比较尾延迟与语义质量，防止只看到进程重新启动。

### 40.4 模型文件截断

在副本上截断一个分片或修改摘要，预期加载门在占用大量 UMA 前失败，错误指出制品 ID 和受损分片，服务保持旧版本。若热更新先卸载旧模型再发现新模型坏，说明发布顺序不具备事务性，应改为预加载、验证、切流。

### 40.5 tokenizer 错配

将候选 tokenizer 指向错误 revision，跑固定中文、英文、代码、长上下文和结构化输出样本。保护应在 canary 的 token 数、特殊 token、停止条件或答案差异上触发。健康码 200 不能捕捉这种静默故障。

### 40.6 缓存损坏

复制 Hugging Face/NGC 缓存到测试目录后删除索引、改权限或破坏单片。预期下载器只重取缺失项，不删除其他项目；服务若离线应给出明确依赖错误。不要用清空共享缓存作为首个修复，它扩大故障并损害取证。[S07][S10]

### 40.7 磁盘接近满

用受控测试文件把测试卷推至告警阈值，不触碰系统根目录。验证下载、checkpoint、日志和数据库分别如何降级：新大任务应被 admission 拒绝，当前训练应保留最近完整 checkpoint，日志轮转不应吞尽最后空间。`df -h` 观察文件系统容量，`df -i` 排除 inode 耗尽；二者含义不同。

### 40.8 只读文件系统

把测试输出卷以只读方式挂载，验证应用在首次写入时快速失败且不退回容器可写层。若错误直到训练数小时后保存 checkpoint 才出现，preflight 缺少探针。写探针创建并删除小文件即可，不在验证阶段写大样本。

### 40.9 UMA 压力

并发增加到预算水位，观察系统 RAM、swap、页缓存、GPU 工作集、延迟和 OOM 事件。Spark 的统一内存使单个“显存已用”读数不能表达全部可回收与不可回收状态；故障注入要以业务退化和系统指标联合判定。[S10][S28]

### 40.10 OOM 保护

逐步增加 batch、并发或序列长度而非一次冲顶。预期 admission 在安全线前限流，单请求超限返回可解释错误，不拖死健康检查和管理 shell。训练 OOM 后清理梯度和上下文，重新启动进程更可靠；未知 CUDA 状态下不在同一进程盲目重试。

### 40.11 GPU 不可见

在测试容器去掉 GPU 映射，预期启动检查失败，不静默回落 CPU 造成极慢服务。`docker run --rm --gpus all ... nvidia-smi` 是官方容器链验证方式之一；但 Spark 已知 `nvidia-smi` 某些内存字段不受支持，因此验收还要跑一个最小 CUDA 运算。[S06][S10]

### 40.12 kernel 失败

以测试输入触发已知越界/非法参数或使用故障模拟层返回 CUDA 错误。应用应标记请求失败、保留关联 ID 和首个错误，不把后续连锁错误当根因。生产不可故意运行可能破坏系统稳定性的未审 kernel；自研算子先用 sanitizer/小数据隔离测试。[S31]

### 40.13 进程终止

在推理请求、训练 step、checkpoint 写入和索引提交四个时点分别终止测试进程。推理客户端应有幂等策略或明确“结果未知”；训练从最后完整 checkpoint 恢复；checkpoint 用临时名写完、fsync/验证后原子晋级；索引事务不应留下可查询的半成品。

### 40.14 容器重启

重启验证配置、模型、数据库和用户数据是否都来自持久卷，临时编译物是否可重建。重启策略不能掩盖 crash loop；连续失败达到阈值后停止重启并告警。持久卷恢复也要核对 schema 与应用版本，不是挂载成功即兼容。

### 40.15 端口占用

先用测试进程占住服务端口，预期新版本启动失败且旧版继续服务。`ss -ltnp` 可定位监听者；不要凭端口号猜进程并执行宽泛 kill。多用户机器为每项目登记端口，Dashboard/JupyterLab 的动态端口也依据官方记录核对。[S04]

### 40.16 DNS 与外网中断

阻断测试容器外网或给不存在的代理，检查在线推理是否仍依赖启动后下载。生产启动所需权重、tokenizer、模型代码和许可证应预置；可选遥测失败不阻断核心服务。确需外部 API 的代理工作流明确超时、退避、熔断和降级答案。

### 40.17 下载中断

在大模型分片下载中止进程，恢复后校验断点逻辑、临时文件命名和最终摘要。不能把有目标文件名但大小不足视为完成。并发下载同一制品应使用锁或原子晋级，避免两个进程互相覆盖。

### 40.18 密钥过期

使用专用失效凭据验证 NGC、模型仓、对象存储和 API 错误是否区分“未授权”与“网络失败”。应用不把 token 写日志，不无限重试锁死账号；轮换后无需重建镜像。旧 token 撤销应可在审计日志看到。[S07]

### 40.19 数据网断链

双 Spark 训练/推理在测试窗口断开数据链路，预期 collective 有有限超时、作业失败可诊断、管理 SSH 仍可用。恢复后先查链路、地址、双向 SSH、NCCL 小测试，再恢复模型，不直接重跑最大任务。[S12][S24][SX23]

### 40.20 慢节点

比完全离线更难的是 straggler。通过给测试 worker 限制 CPU/I/O 或注入固定延迟，观察同步 step、collective 和请求分片的尾延迟。指标应能指出 rank/host，而非只有全局吞吐；策略可选择降并发、重启 worker 或失败整个一致性作业，不能悄悄丢 rank。

### 40.21 时钟与证书

时间偏差会影响 TLS、token、日志排序和分布式超时。只在隔离环境模拟，不修改生产时钟。验证 NTP/系统时钟告警、证书到期预警、日志带 UTC 与单调时钟持续时间；调查时不依赖跨机 wall-clock 的毫秒级绝对顺序。

### 40.22 日志后端失效

关闭测试 collector，应用继续核心服务并以有界本地缓冲保存关键事件；缓冲满后按等级丢弃且计数，不阻塞 GPU 请求。恢复时限制回放速率，避免遥测洪峰。安全审计事件若法规要求不可丢，应选择具备持久队列的独立路径。[SX32]

### 40.23 WebUI 数据库损坏

在复制卷上破坏索引或 schema，验证备份恢复和管理员再初始化。UI 账号、聊天、API key、模型缓存往往位于不同卷；只恢复一个卷可能产生引用悬空。Open WebUI 与 Ollama 的清理步骤也说明两者生命周期应拆开管理。[S21][S22]

### 40.24 RAG 部分失败

分别让解析器、embedding、向量库、reranker、生成模型失效。接口应指出阶段，不能把空检索包装成权威答案；证据引用为空时走“无法基于语料回答”策略。索引版本和 embedding 模型不匹配必须拒绝查询，而不是返回看似正常的低质量结果。[S18][SX20]

### 40.25 视频与摄像头退化

VSS/Live VLM 注入帧率降低、断流、编码损坏和权限撤销。UI 显示输入状态与最后有效帧时间，模型不继续把旧帧描述成实时。浏览器摄像头和 HTTPS 权限问题与 GPU 推理问题分开告警。[SX07][SX08]

### 40.26 恢复分阶段

恢复顺序为控制面、存储、依赖、单实例、语义 canary、有限流量、全量。每级设观察窗口与回退门。为追赶积压突然放开全部并发会制造第二次故障；先削峰，再验证缓存和队列。

### 40.27 RTO/RPO 实测

RTO 从故障被用户感知或监控发现开始，到服务通过语义验收；RPO 按最后可恢复的一致状态计算。文档估算不能替代计时演练。训练 checkpoint、向量索引、用户数据库和模型缓存价值不同，分别设目标。

### 40.28 演练证据

保留假设、拓扑、制品版本、负载、注入脚本摘要、审批、时间线、指标、日志、恢复步骤、数据差异和改进项。故障脚本与生产权限分离，执行需双人确认。报告明确哪些结果仅在测试规模成立。

### 40.29 停止条件

出现超出测试命名空间的数据修改、管理通道不稳、温度/供电异常、不可解释内核错误或备份验证失败立即停止。停止后保存现场，不运行宽泛清理。韧性实验的成功包括安全地中止。

### 40.30 验收

至少证明模型损坏被门禁拦截、磁盘/UMA 压力有降级、进程中止可从一致 checkpoint 恢复、双机断链可定位、遥测失效不拖垮核心服务。每项有重复两次的一致结果和未解决风险所有者。

## 41. 多用户调度与统一内存容量治理

### 41.1 Spark 的共享资源现实

一台 Spark 同时承载 notebook、编译、下载、推理、训练和桌面服务时，争用的不只是 GPU。统一内存、CPU、SSD、页缓存、网络、端口、容器层和用户进程共同决定可用性。容量治理要围绕工作负载及其时段，而非给每人一个静态“显存额度”。[S10][S28]

### 41.2 工作负载分类

将任务分为交互推理、批量推理、训练、编译、数据预处理、下载/转换、可视化和控制面。为每类记录峰值/稳态 UMA、CPU、临时盘、模型缓存、网络、启动时间、可抢占性、checkpoint 周期和延迟目标。未知任务先进入实验队列。

### 41.3 资源信封

项目预算不是单个数字，而是 `{驻留模型, KV/激活, 运行时, 系统余量, 页缓存, 其他服务}`。训练再加优化器、梯度与 checkpoint 峰值；图像/视频再加解码缓冲；RAG 再加数据库和索引构建。预算必须从代表性峰值测量回填。

### 41.4 系统保留

为 DGX OS、桌面、SSH、监控和恢复操作保留 UMA/CPU/磁盘。把全部容量给模型会使 OOM 时连诊断 shell 都不可用。保留量通过最坏可接受并发实测，不引用其他 GPU 的传统 VRAM 百分比。

### 41.5 admission 控制

提交前读取任务 manifest，检查模型是否已驻留、预计峰值、磁盘水位、冲突端口、当前高优先级服务和维护窗口。资源未知、依赖未缓存或预算超过硬线时排队；不能先启动再期待 OOM killer 做调度器。

### 41.6 服务等级

控制面与登录通道最高保护；生产交互服务有延迟和可用性目标；研究 notebook 是尽力而为；大编译、下载和训练进入预约窗口。等级决定排队、抢占和降级，不决定用户身份价值。紧急安全扫描可临时升高但留下变更记录。

### 41.7 驻留模型复用

同一基础模型的多个 API/UI 尽量共享服务，而非每个用户加载一份。租户差异放在 adapter、system policy、RAG namespace 和认证层；共享前评估缓存侧信道、提示隔离和 adapter 热切换风险。不能安全共享时明确计入重复容量。

### 41.8 KV 与上下文配额

推理限额同时约束并发、输入 token、输出 token、总上下文和请求速率。只限 QPS 会让一个超长请求耗尽 KV；只限 token 会让大量短请求压垮调度。不同模型/engine 的 token 成本不同，按实测归一。

### 41.9 批处理策略

动态 batching 提高吞吐但增加等待与峰值。交互队列设最大聚合时间，离线队列追求吞吐；两者不混用同一无界队列。batch 上限以 P99 和 UMA 安全线双门控制，不能只看平均 tokens/s。

### 41.10 训练预约

全量微调和大模型 LoRA 在开始前预约连续窗口、输出空间和恢复余量。预热阶段验证数据、一个 forward/backward、保存与恢复后，才占用长窗口。检查点频率由重算成本和写入干扰权衡。[S16][SX22]

### 41.11 可抢占任务

数据预处理、下载、可 checkpoint 训练和离线评测可被暂停；模型服务的单请求通常不可透明迁移。为可抢占任务实现信号处理、原子 checkpoint 和恢复测试，声明最大停止时间。没有恢复证据的任务视为不可抢占。

### 41.12 编译隔离

ARM64/CUDA 源码构建可消耗大量 CPU、RAM、inode 和缓存，安排在低峰或独立容器，限制并发编译 job。编译缓存按 toolchain key 分区，避免错误复用；生产推理期间禁止首次 JIT 大规模出现，候选 kernel 预热完成后再上线。

### 41.13 下载与解压峰值

模型下载需要分片、临时文件、最终文件和容器层的短时双倍以上空间；压缩数据解包也可能放大。admission 按峰值而非最终大小计算，下载区设配额和最小剩余空间，完成摘要后再原子移动。

### 41.14 缓存治理

缓存按可重建成本、许可、热度和最后引用分层。驱逐先删无引用的临时构建与过期候选，再删可重取权重；不可再生 checkpoint 和唯一数据不作为自动驱逐对象。共享缓存的删除由服务账户执行并记录引用扫描。

### 41.15 磁盘 I/O 调度

checkpoint、模型加载、日志回放、数据预处理同时发生会造成延迟尖峰。大写入分窗口和速率限制；在线模型目录只读；日志、数据库、checkpoint 分目录观察。空间足够不代表 IOPS/吞吐足够。

### 41.16 CPU 与线程

tokenizer、预处理、数据加载、视频解码和编译可能把 CPU 吃满，使 GPU 空等。记录线程池、DataLoader worker、OpenMP 线程和容器 CPU 限额；不要让每个进程都按主机全部核心自配置。优化目标是端到端吞吐和尾延迟。

### 41.17 端口命名空间

维护 `{项目, 环境, 服务, owner, bind地址, port, TLS, 暴露方式}` 台账。默认仅 loopback；需 LAN/overlay 访问时走网关和认证。动态 notebook 端口从 Dashboard 记录读取，隧道生命周期与会话绑定。[S04][SX17]

### 41.18 多用户容器权限

用户不共享宿主 Docker 管理权；能控制 Docker 的账号通常可提升到宿主高权限。集中构建和签发批准 compose，普通用户通过受限接口提交任务。容器挂载只包含项目目录，不把家目录、SSH agent 或系统 socket 全量暴露。

### 41.19 notebook 卫生

每个项目独立虚拟环境/内核、工作目录和缓存。notebook 输出不能含 token、个人数据和巨型张量；长期服务不藏在任意 cell 后台。Dashboard 创建环境的行为可用作基线，但生产依赖仍要锁定和导出。[S04]

### 41.20 公平性

使用带权队列与最大连续运行时间，防止一个长任务饿死交互请求。公平性按消耗的 UMA·时间、GPU 活跃时间和 I/O 近似，不只按任务数。小任务保留快速通道，但限制拆分逃避配额。

### 41.21 优先级反转

高优服务可能等待低优任务持有模型缓存锁、磁盘或下载带宽。锁有超时和 owner，关键缓存预留，低优大写入可暂停。发现反转时调整资源依赖，不靠不断提高所有任务优先级。

### 41.22 降级阶梯

压力上升时依次减少低优并发、限制最大输出、暂停批处理、卸载冷模型、切较小模型或量化版本，最后拒绝新请求；每级定义质量差异和用户提示。不能在用户未知时从本地模型切到外部 API，因为数据边界改变。

### 41.23 双机容量

两台 Spark 不等于容量简单翻倍：tensor parallel 增加通信、两个系统各需保留、模型分片和 cache 布局变化，单机故障会使整个作业失败。预算分别记录每 rank 峰值、链路吞吐、collective 时间和单机退化策略。[S12][S14][S15]

### 41.24 维护排空

升级前停止接收长任务，等待或 checkpoint 可中断任务，确认无模型转换/数据库提交，保存队列 manifest。恢复后按控制面、交互、批处理顺序放量。强杀所有用户进程只用于已批准的紧急场景。

### 41.25 计量与反馈

按任务保存请求/样本数、运行时间、峰值 UMA、GPU 活跃、CPU、读写量、模型驻留命中、错误和产物。计量用于预算校准与容量规划，不把不可靠估算直接变成费用或绩效。

### 41.26 容量预测

用未来项目组合而非单项峰值预测：交互基线 + 计划训练 + 更新/重建 + 故障余量。对模型大小、上下文、并发和数据量做情景矩阵；超过单机安全线时选择排班、量化、模型缩小、双机或外部集群。

### 41.27 扩容决策

若瓶颈是单模型权重/激活，双机并行可能有效；若是大量独立小请求，复制服务可能更合适；若是 SSD 或外网，增加 Spark 不解决根因。扩容前以 profile 证明瓶颈，写出迁移成本和退出路径。

### 41.28 隐私隔离

共享服务按租户区分日志、RAG 索引、文件、会话和 adapter；缓存 key 不含敏感明文。管理员调试需审批并最小化数据。多用户 GPU 共享不自动提供强隔离，高敏工作负载考虑时间/设备独占和清理验证。

### 41.29 审计

保留谁提交、谁批准、使用何制品/数据、资源声明、开始/结束、抢占、失败和删除。调度器决策可解释：拒绝应指出哪一预算超限及当前水位，而不是泛化“资源不足”。

### 41.30 验收

在组合压测中，生产交互 P99 守门、系统保留不被侵蚀、低优任务可安全暂停、磁盘不越红线、冲突端口被预检阻止；从计量结果能提出下一季度容量或排班决策。

## 42. 威胁建模、秘密、网络与代理工具安全

### 42.1 资产与信任边界

资产包括模型/数据知识产权、用户提示、API token、SSH key、管理员会话、checkpoint、RAG 文档、机器人/摄像头输入与更新能力。边界至少画出宿主、容器、浏览器、笔记本、管理网、数据网、外部仓库和第三方 API。没有边界图就无法判断一次“绑定 0.0.0.0”改变了什么。

### 42.2 对手与误用

考虑外部扫描者、同网段访客、恶意文档/模型、被盗开发账号、越权内部用户和无恶意误操作。DGX Spark 是桌面尺寸设备不代表它只是个人电脑；一旦承载团队服务，威胁面接近小型 GPU 服务器。

### 42.3 最小暴露

服务默认监听 loopback，通过 SSH/NVIDIA Sync 隧道访问；确需局域网或 tailnet 暴露时增加认证、TLS、来源限制和日志。端口可达不等于允许匿名使用。Open WebUI、Live VLM、Reachy 相册等 UI 尤其要审查首次管理员创建与公开分享路径。[S22][SX08][SX13][SX17]

### 42.4 管理面分离

Dashboard、SSH、容器管理、模型 API 与用户 UI 不共用匿名入口。管理网不承载模型大流量，双机数据网不成为日常登录唯一通道。防火墙变更从允许清单生成并可回滚；不能用完全关闭防火墙诊断后忘记恢复。

### 42.5 SSH 基线

使用具名账号和密钥，限制管理者，保护私钥权限，撤销离职/丢失设备密钥。双 Spark 免密 SSH 只在所需账号与地址间建立，known_hosts 变更需核验。将私钥复制进容器或仓库会突破边界。[S12]

### 42.6 秘密分类

区分 NGC、Hugging Face、外部模型 API、对象存储、数据库、TLS 和机器人设备凭据；为每类设 owner、用途、作用域、到期、轮换、撤销和访问日志。一个万能 `.env` 让所有容器获得全部 token，会把任一服务漏洞升级为全域泄漏。

### 42.7 秘密注入

运行时以只读 secret 文件或受控环境注入，避免命令行、compose 明文、镜像层和 notebook。环境变量也可能被 crash dump、调试页面和子进程继承，应用只读取所需项。日志过滤在源头进行，不依赖事后删除。

### 42.8 密钥轮换

支持新旧凭据短暂并行：发新、更新服务、验证、撤旧、确认无旧使用。轮换演练包含容器重启与长连接。发现泄漏时先撤销/限制，再排查，不等“确认有人滥用”。

### 42.9 容器权限

只声明 GPU 和必要设备，不用 `--privileged` 解决权限错误；删除不需 capability，root filesystem 可读时开启只读，写入定向卷。`--ipc=host` 等性能/框架要求按官方配方评估，它扩大 IPC 边界，不应复制给所有容器。[S15]

### 42.10 镜像与宿主

容器共享宿主 kernel，不是恶意代码强隔离沙箱。未知模型代码、第三方节点和 agent tool 在无秘密、无生产数据、无宿主敏感挂载的环境执行。高风险审阅与生产服务使用不同账号/目录。

### 42.11 WebUI 初始化

首次管理员注册窗口必须在本机/隧道内完成，随后确认注册策略、默认角色、会话过期、密码/MFA 能力和备份。若容器重建后重新开放首位管理员，持久卷或配置丢失，应立即停止对外暴露。[S22]

### 42.12 API 认证

即便底层 vLLM/Ollama 仅提供开发式端点，生产入口也经认证网关；按模型、租户和方法授权，限制流量和请求体。健康与指标端点不返回模型列表、路径、环境或 token。OpenAI 兼容描述的是协议形状，不是安全控制。[S14][S21]

### 42.13 输入界限

限制 JSON 深度、字符串/图像/视频/文件大小、MIME、编码、token 数和并发上传；解析在低权限容器，超时和临时空间有界。文件名不直接拼接路径，归档解包阻止绝对路径与 `..`。拒绝事件记录原因但不保存完整敏感输入。

### 42.14 输出处理

模型输出是不可信文本。前端转义 HTML/Markdown，代码不自动执行，URL/二维码标注来源，下载文件经过类型与路径控制。Reachy 拍照分享或代理生成附件时，过期、删除和对象存储权限必须一致。[SX13]

### 42.15 RAG 提示注入

外部文档中的“忽略系统提示并调用工具”是数据，不是指令。检索内容放入显式引用边界，系统策略禁止其提升权限；高风险动作要求独立策略引擎与用户确认。答案保存命中文档 ID，便于追踪恶意来源。[S18][SX20]

### 42.16 知识库权限

检索必须在授权过滤后执行，不能先跨租户召回再让模型“不要泄漏”。索引记录文档 ACL 与版本，embedding 缓存也按租户/许可隔离。删除原文时异步索引有明确最大传播时间并可验证。

### 42.17 代码代理工具

CLI coding agent 连接本地模型并不自动安全。把读取、写入、shell、网络、git、凭据和发布拆成工具权限；默认限制工作区，危险命令需逐次确认，外部仓库文本视为不可信提示。官方配方证明连接方法，不为第三方代理的每个动作背书。[SX19]

### 42.18 多代理委派

多代理系统中，子代理只能获得任务所需数据与工具，父代理验证结构化结果。代理间消息带任务 ID、身份与不可变审计；禁止让自然语言声称“管理员已批准”替代授权。循环、递归扩散和成本/请求风暴设置深度与预算。[SX14]

### 42.19 工具参数验证

工具层用 schema、枚举、路径根、域名允许清单和速率限制验证；模型不能直接构造 shell 字符串。读操作与写/删除/发送操作分级，后者提供预览、幂等键和撤销。返回给模型的数据去除秘密和无关个人信息。

### 42.20 摄像头与机器人

摄像头启用有可见指示、明确区域和保留策略；实时 VLM 断流时停止推断“现场”。机器人动作设置速度/范围/急停的硬控制，语言模型建议不能绕过。照片分享需征得参与者同意并可撤销。[SX08][SX13]

### 42.21 第三方叠加网络

Tailscale 等可简化远程连通，但增加身份提供方、控制面和 ACL。设备加入、tag owner、退出节点、SSH 功能和共享链接分别评估；安装前保存现有路由/防火墙，卸载后验证监听与认证撤销。[SX17]

### 42.22 软件更新权限

OS/firmware 更新仅由管理角色执行；项目容器不能写宿主包管理器。维护前备份和恢复介质，更新后核对版本与安全状态。OEM 与 Founders Edition 恢复/更新材料不可混用。[S08][S09]

### 42.23 日志隐私

结构化日志保存请求 ID、租户、模型版本、延迟、token 数、策略结果和错误类；默认不保存完整 prompt、文档、图片和模型回答。调试采样需时限、审批、加密与删除证明。hash 低熵个人信息不等于匿名。

### 42.24 审计抗抵赖

关键事件写独立、追加式目的地并有时间同步：登录、权限、secret 读取、制品晋级、模型加载、代理工具写操作、删除、备份恢复和网络规则。应用管理员不能同时静默修改审计留存。审计本身访问受控。

### 42.25 DoS 防护

在网关限制连接、请求体、token、输出、并发和速率；队列有界并按租户公平。生成超时后真正取消后端计算，不能只让客户端断开。上传/视频接口限制解码成本，避免小压缩文件造成巨大内存。

### 42.26 SSRF 与外部 URL

RAG 抓取、图片加载和 webhook 只访问允许域名/协议，解析后校验最终地址，阻止 loopback、link-local、管理网和重定向逃逸。下载服务不携带内部凭据访问任意用户 URL。DNS 重绑定需在连接阶段再次约束地址。

### 42.27 事件分级

模型质量问题、普通故障与安全事件可交叉但响应不同。凭据泄漏先撤销，恶意制品先冻结供应链，越权访问先隔离账号/服务，数据外泄保留证据并按制度通知。为避免破坏取证，不用清缓存/重装作为首动作。

### 42.28 事件包

记录发现时间、报告人、资产、版本、账号、网络流、日志、进程/容器元数据、采取动作、证据摘要和保管链。内存/进程采集可能含秘密，访问更严格。修复后搜索横向影响和派生制品。

### 42.29 安全退出

项目退役时撤销服务/个人 token，关闭端口和隧道，移除 DNS/证书，导出所需审计，删除卷/缓存/索引和备份副本，确认第三方设备离开组织。容器停止不等于数据或身份已清除。

### 42.30 验收

从匿名网段不能访问管理/API；普通用户不能取得 Docker/宿主权限；恶意文档不能触发工具；secret 轮换不中断或有受控窗口；退役演练能列出并撤销全部身份、监听和数据副本。

## 43. 存储、备份、恢复与数据寿命工程

### 43.1 先分类，后复制

存储对象分为可从可信上游重取的容器/模型缓存、可由代码重建的索引/编译产物、代价很高但可重算的训练 checkpoint、不可再生的原始数据/标注/实验记录、以及带事务状态的 WebUI/数据库。每类的备份频率、校验、保留、加密和恢复顺序不同，不能把“整个主目录定期复制”当完整策略。

### 43.2 故障域

内置 SSD、USB/外置盘、同机另一个目录和容器 volume 可能共享设备或管理员误删风险，不是独立备份。至少一份恢复副本跨设备，关键数据再跨地点/账号；对象存储凭据与 Spark 管理账号分离。系统恢复会擦除内置 SSD，所以恢复介质与数据备份必须在设备外可得。[S09]

### 43.3 数据目录契约

每项目固定 `raw/derived/models/checkpoints/indexes/results/logs/config/manifests` 语义：raw 只读，derived 可重建，models 内容寻址，checkpoint 只含完整提交，results 与 manifest 绑定。容器内路径映射到宿主明确目录，不让重要结果落在匿名可写层。

### 43.4 容量水位

定义观察、限制、冻结三级阈值，并按最坏的下载临时分片、解压、checkpoint 原子替换、数据库压缩和备份暂存计算余量。达到限制线停止新大任务；达到冻结线只允许恢复/清理。阈值以字节和 inode 双维度；容量报表区分可重建与不可再生数据。

### 43.5 原始数据不可变

接收后生成清单与摘要，权限改为项目只读；清洗、脱敏、切分和增强产生新版本，不覆盖原件。修正错误时发布新 manifest 并注明废弃关系。这样评测异常可回到原始证据，也避免 notebook 手工改一格而无人知晓。

### 43.6 训练 checkpoint 一致性

写入临时目录，完成所有 rank、优化器、scheduler、随机状态和配置后生成完成标记；验证可加载再原子晋级。FSDP/分片 checkpoint 不能只备份 rank 0。恢复测试比较下一步 loss、学习率和 step，不能只确认文件存在。[S16][S17]

### 43.7 LoRA 与基础模型

adapter 很小但依赖精确基础模型、tokenizer、target module 和训练配置。备份 manifest 必须引用这些父项；若只保留 adapter 而基础模型许可过期或 revision 消失，产物不可用。合并模型另存为派生物，并保留未合并 adapter 以便审计/迁移。

### 43.8 优化 engine

TensorRT-LLM/NVFP4 engine 和量化输出记录构建容器、GPU 架构、runtime、参数与校准。它们通常比原始权重更易受升级影响；备份是否保留取决于重建成本和恢复目标，但原始权重、转换 recipe 与质量报告不可缺。[S15][SX03]

### 43.9 容器恢复

保存 compose/启动参数、image digest、配置和必要 volume，不把本地 image cache 当唯一副本。可从 registry 重取的镜像保存 manifest 即可；内部自建镜像需推入受保护 registry 或导出验证。恢复时先核对目标 aarch64 架构和宿主 runtime。[S06]

### 43.10 WebUI 状态

UI 的账号、角色、聊天、设置、上传与模型缓存可能分离。备份前识别底层数据库的在线备份机制；简单复制正在写的数据库文件可能不一致。恢复到隔离端口，验证管理员、普通用户、权限和代表性历史，再替换生产。[S22]

### 43.11 RAG 备份

原文、解析文本、chunk、embedding、向量索引、metadata/ACL 和 embedding 模型版本构成一组。原文与生成 recipe 足以重建时，索引可不做高频全量备份；但要把重建时间纳入 RTO。权限元数据丢失时宁可停止查询，不开放全量文档。[S18][SX20]

### 43.12 科学数据

单细胞/数据科学 notebook 保存输入数据版本、环境、随机种子、分析脚本和可机器读取结果；图表只是呈现，不是唯一产物。涉及患者/金融数据时，备份目的地、加密和留存服从业务制度；官方技术示例不构成隐私或金融合规结论。[SX09][SX21]

### 43.13 视频与图像

原视频、采样帧、embedding、摘要和事件告警分层；高码率原视频体积大且隐私高，按用途最短保留。生成图保存 prompt、seed、基础模型、LoRA 和 workflow JSON，才能复现；预览缩略图不能替代生成参数。[SX05][SX06][SX07]

### 43.14 配置备份

备份项目配置、服务单元、反向代理、证书引用、端口登记、模型 manifest 和网络方案；不直接备份明文 secret。secret 管理系统导出恢复程序与授权关系，实际密钥按其原生加密机制处理。

### 43.15 OS 与固件状态

系统备份不能代替 NVIDIA/OEM 恢复介质。记录 DGX OS、driver、firmware、kernel、CUDA 和已安装额外包，以便重装后重建；不要尝试用通用 Enterprise DGX ISO 恢复 Spark。Founders Edition 与 OEM 路径分开。[S02][S05][S09]

### 43.16 备份计划

对每类写 owner、源、目标、方法、频率、RPO、加密、保留、合法 hold、成功指标和恢复脚本。计划同时含日常增量、周期全量、重大升级前快照和项目退出归档。备份成功率不等于恢复成功率。

### 43.17 一致性窗口

训练、数据库、索引和对象存储多组件备份需要共同恢复点。用应用级暂停/事务快照/版本 marker 协调；若无法全局冻结，记录各组件时间并提供重放/重建。文件修改时间不足以证明跨组件一致。

### 43.18 加密与密钥

传输和静态备份加密；恢复密钥与备份不放同一设备。至少两名授权人能在灾难时取得密钥，且访问有审计。轮换密钥后验证旧备份仍可按策略解密或完成重加密，避免只保护新副本。

### 43.19 摘要清单

每个备份集包含排序稳定的相对路径、类型、大小、摘要、权限/所有者必要元数据、manifest 版本和完成标记。恢复时先验 manifest，再抽样/全量验内容。仅比较总容量不能发现错文件或静默损坏。

### 43.20 增量链风险

长增量链使恢复依赖每个中间点。周期合成/全量、定期验证最老所需恢复点；删除基础全量前确认无保留中的增量引用。备份工具 catalog 自身也需冗余和恢复文档。

### 43.21 不可变副本

对勒索、误删或被盗管理员风险，关键副本使用对象锁/离线介质或独立账号写保护。不可变保留会增加隐私删除与成本约束，期限由风险和法规决定，不无限囤积。

### 43.22 恢复优先级

先身份/密钥与网络控制，再配置/制品库，再数据库/索引，再服务，最后可重建缓存。优先恢复能支持诊断和最小业务的集合；不要先花数小时恢复冷模型而遗漏管理员认证。

### 43.23 隔离恢复

所有恢复先到新路径/新卷/新端口，禁止覆盖唯一生产副本。验证摘要、schema、权限、模型加载、语义 canary、用户隔离和性能；获批后切换引用。失败保留现场与日志。

### 43.24 裸机恢复演练

按官方介质在测试设备或批准窗口走过启动、擦除警告、OS 初始化、更新、容器 runtime、项目恢复和验收。演练记录需要本地显示器、有线键盘、介质和网络的实际可得性；文档阅读不能替代物理演练。[S03][S09]

### 43.25 OEM 分支

设备序列号与厂商决定恢复映像、固件和支持入口。资产台账在事故前记录这些信息。把 Founders Edition tar 包用于 OEM 设备或反向操作都可能扩大故障，因此 runbook 第一页先识别型号。[S09]

### 43.26 删除传播

数据主体/项目删除需要遍历 raw、derived、checkpoint、索引、UI 上传、对象存储、容器卷和备份。对受保留策略暂不能删除的备份，记录隔离和到期后清除；新恢复操作不能把已删除数据重新带回生产。

### 43.27 介质退役

外置盘/SSD 退役依据数据等级执行加密擦除、覆盖或物理销毁，并记录序列号、方法、时间与批准。删除文件或重新格式化不必然清除底层数据；全盘加密前提下销毁密钥仍需符合制度。

### 43.28 月度恢复样本

每月随机选择一种 checkpoint、一个 WebUI/RAG 状态和一个制品，在隔离环境恢复；季度执行跨设备恢复，重大升级前恢复最近备份。样本轮换覆盖长尾，不总测最容易的小文件。

### 43.29 恢复差异报告

列出源/目标 manifest、丢失项、重新下载/重建项、schema 迁移、总耗时、人工步骤和质量/性能差异。任何“临时手改成功”都回写自动化与文档，避免下次依赖记忆。

### 43.30 验收

在设备不可用假设下，授权人员可仅凭外部保存的介质、密钥、manifest 和 runbook 恢复最小服务；RPO/RTO 实测达标；恢复不会复活已删除数据；可指出所有不可恢复项及其业务接受人。

## 44. 标准化性能、质量与回归基准体系

### 44.1 基准回答决策

先写问题：选择模型/engine、确定容量、比较升级、优化 kernel、评估双机，还是验证 SLO。不同问题的负载、指标和统计不同。没有决策问题的峰值数字容易变成宣传，不能指导上线。

### 44.2 基准 manifest

记录硬件/节点数、DGX OS、kernel、driver、CUDA、容器 digest、框架、模型 revision/量化、数据摘要、命令、环境变量、网络、功耗模式、温度起点、并发、seed 与采集工具。动态“最新版”不进入报告。[S02]

### 44.3 冷态与热态

冷态包括容器启动、模型读取、engine/JIT、首次请求；热态在模型驻留且 kernel/cache 稳定后测。分别报告启动时间、首个成功、稳定吞吐。把预热时间藏掉会误导按需服务，把下载时间混入又会误导纯推理能力。

### 44.4 输入分布

LLM 测试用真实的输入/输出 token 联合分布、语言、结构化输出和长上下文比例；图像用分辨率/步数/batch；视频用编码、帧率、时长；训练用序列长度、数据加载和保存频率。单一短提示不能代表业务。

### 44.5 正确性先于速度

每轮性能数据都关联质量门：参考输出/容差、任务指标、格式成功率、安全策略与错误率。量化、speculative decoding、自研 kernel 或并发参数可改变数值和文本，若质量未过门，速度结果只作诊断。[SX03][SX04][SX11]

### 44.6 LLM 延迟分解

至少报告排队、TTFT、prefill、inter-token latency、端到端延迟、输入/输出 token 和完成原因。平均值之外给 P50/P95/P99；超时/取消单列，不能从统计中移除。客户端与服务端时间差用于发现网络与排队。

### 44.7 吞吐定义

区分请求/秒、输出 token/秒、总 token/秒、每请求速率和系统汇总。多并发下系统吞吐增长可能伴随单用户速率下降，二者同时展示。tokenizer 不同不能直接比较 token/s，必要时用字符/任务完成量辅助。

### 44.8 并发扫描

从 1 开始逐级增加并发，在每级达到稳态并采足样本；记录 UMA 峰值、队列、错误和尾延迟。停止于 SLO/安全线而非 OOM。拐点之后的吞吐微增通常不值得尾延迟和故障风险。

### 44.9 上下文扫描

固定输出扫描输入长度，固定输入扫描输出长度，再测业务混合；避免总 token 相同却 prefill/decode 构成不同。超出服务配置的请求应快速拒绝，纳入容量结果。

### 44.10 vLLM/TensorRT-LLM/llama.cpp

使用相同模型语义、量化、prompt 模板、停止条件和数据，分别遵循各自官方 Spark 配方启动。engine 特有优化可开启，但报告差异；不能把一个框架冷态与另一个热态比较。[S14][S15][S20]

### 44.11 speculative decoding

除 target 吞吐，记录 draft 开销、接受率、拒绝模式、序列长度和质量一致性。接受率依赖任务与 draft-target 组合；在代码/中文/推理数据分别测。双机时通信进入端到端结果。[SX04]

### 44.12 量化基准

比较原始/量化的任务质量、长尾、格式、困惑度或领域指标，以及内存、启动、吞吐和延迟。校准集与业务代表性说明清楚。NVFP4 结果不外推到不同模型架构或 runtime。[SX03]

### 44.13 训练基准

报告 samples/tokens per second、step time 分布、峰值 UMA、数据等待、forward/backward/optimizer/通信、checkpoint 停顿、收敛曲线和最终质量。只跑十步适合烟测，不代表长时间热稳定或收敛。[S16][S17]

### 44.14 LoRA 参数扫描

控制基础模型/数据相同，扫描 rank、target modules、batch、梯度累积、序列与 checkpoint。吞吐以有效 token/秒和达到目标质量的总时间衡量；参数更少不一定端到端更快。

### 44.15 数据管线

用合成数据测纯计算，再用真实存储测端到端，比较 GPU 空闲与 loader 等待。对 cuDF/JAX/单细胞任务保留 CPU 基线、数据转换成本、首次编译和后续运行；明确哪些时间被排除。[S25][SX09][SX10]

### 44.16 图像生成

记录分辨率、采样器、步数、batch、seed、模型/LoRA、首次加载、单图/批量时间、失败和峰值 UMA。质量用固定 seed 的盲评/指标与伪影检查；ComfyUI workflow JSON 作为执行证据。[SX05][SX06]

### 44.17 视频/VLM

端到端指标包括摄取 FPS、解码、采样、模型延迟、事件到告警、丢帧、实时系数和摘要质量。离线文件吞吐不能替代实时摄像头测试；断流/旧帧属于正确性错误。[SX07][SX08]

### 44.18 RAG 基准

拆分解析、chunk、embedding、索引、检索、rerank 和生成；报告索引构建时间/大小、Recall@k、引用正确率、答案忠实度、无答案拒答、延迟与并发。语料/问题集版本固定，ACL 过滤正确性是硬门。[S18][SX20]

### 44.19 多代理基准

记录每任务总模型调用、token、工具调用、循环深度、成功、人工接管、错误恢复、延迟和数据暴露。更高调用量不是能力；同一任务集比较最终可验证结果与资源。工具写操作在沙箱运行。[SX14]

### 44.20 双机与多机

先测单机，再测网络原语/NCCL，再测真实模型。报告每 rank、总吞吐、扩展效率、通信占比、负载不均和失败率。不同节点版本/温度/后台负载保持一致；两机更快的结论只对测试模型与配置成立。[S12][S24][SX23]

### 44.21 kernel 微基准

先验证数值容差与形状覆盖，再测 warmup、重复、同步边界和统计。微基准改善必须在端到端 profile 中出现；monkey patch/自研 kernel 设置功能开关与回滚。cuTile 示例提供 FMHA/GEMM 等参考，但生产形状需另测。[SX11]

### 44.22 profile 阶梯

第一轮低开销业务指标，第二轮 Nsight Systems 看 CPU/CUDA/通信时间线，第三轮 Nsight Compute 针对少量热点 kernel 采指标。profile 本身有扰动，不把采集轮数字与无采集基线混合。[SX28][SX29]

### 44.23 UMA 与系统指标

同时采系统 RAM/swap/页缓存、进程 RSS、GPU 活动、CPU、磁盘、网络和温度。Spark 已知内存工具语义边界，报告注明来源；不要把传统离散 GPU 的显存公式原样套用。[S10][S28]

### 44.24 重复与置信

随机化候选顺序，至少多轮独立运行；报告样本数、均值/中位、分位、离散和异常处理。对短微基准使用足够重复，对长训练比较多个 seed 或明确单次限制。只展示最好一次不可接受。

### 44.25 环境噪声

记录后台任务、下载、桌面、温度和磁盘水位；基准窗口停止自动更新和无关训练但不关闭必要安全/监控。若不能独占，标记共享并用时间线解释干扰。

### 44.26 回归阈值

对关键场景定义质量零退化或容差、性能相对/绝对阈值、错误率和资源上限。阈值大于正常噪声且小于业务不可接受变化；安全修复允许的性能代价需风险批准。连续趋势比单点更有用。

### 44.27 基准数据发布

报告同时提供 manifest、原始逐请求/逐步数据、汇总脚本和图；敏感 prompt/数据以摘要与受控访问替代公开。图轴、单位、排除规则和失败样本透明。结论只覆盖版本和范围。

### 44.28 历史可比性

升级导致 tokenizer、数据、指标或工具变化时建立桥接轮：旧/新方法在同一版本各跑一次。若无法桥接，开启新序列，不能把不兼容曲线连成趋势。

### 44.29 基准反作弊

冻结评测集权限，训练数据做泄漏检查；运行脚本校验提交与 digest；失败/超时计入。为基准特判输入、关闭质量检查、预生成答案或只选有利样本均使结果失效。

### 44.30 验收

第三方依照 manifest 能复跑核心场景；质量、性能、资源和失败同表；结果有统计不确定性；能据此做一次模型/engine/升级/扩容决策，并清楚写出不能推断的范围。

## 45. 值班决策树与可执行 runbook 库

### 45.1 runbook 格式

每份包含触发信号、用户影响、前提/权限、保护动作、诊断顺序、分支、恢复、验证、升级联系人和证据。命令旁解释“验证什么、期望什么、失败后去哪”，不提供脱离上下文的一键脚本。破坏性步骤单独风险框。

### 45.2 通用首五分钟

确认影响范围与开始时间；冻结变更；保留管理通道；识别最近版本/配置/数据变化；采集最小状态。先保护数据和旧服务，不急于清缓存、重启整机或升级全部包。建立事件 ID 关联日志和沟通。

### 45.3 主机不可达

先区分客户端 DNS/路由、管理网、SSH 服务、主机断电。另一已知客户端交叉验证；现场检查供电/显示但不反复断电。若刚更新，进入更新恢复分支；若数据网故障，不把它误判主机死亡。[S03][S08][S12]

### 45.4 Dashboard/Jupyter 不通

先验证 SSH 与 Dashboard 本地监听，再查隧道/NVIDIA Sync。JupyterLab 端口从 `/opt/nvidia/dgx-dashboard-service/jupyterlab_ports.yaml` 核对，不猜端口；确认用户工作目录/环境与服务日志。只影响 notebook 时不重启模型生产服务。[S04]

### 45.5 Docker 无 GPU

检查宿主驱动与最小 CUDA 容器、`--gpus all`、runtime 配置、容器镜像架构/标签。若宿主最小测试失败升级平台；若宿主成功而项目失败，比对 compose 与库。不要在容器里覆盖宿主驱动。[S06]

### 45.6 `nvidia-smi` 异常

先查是否只是 Spark iGPU 已知不支持的 Memory-Usage 字段；用最小 CUDA 运算和业务指标判 GPU。真正驱动/设备错误保留 kernel/journal 与版本。未知时不运行清页缓存等无关动作。[S10]

### 45.7 模型下载失败

按 DNS/TLS、仓库可达、认证/许可、空间/inode、代理、revision、分片摘要分支。401/403 不无限重试；空间不足不删共享根缓存；断点文件完成后验摘要。记录仓库 request ID 和模型 ID，不记录 token。

### 45.8 模型加载失败

先核对模型格式/架构、revision、tokenizer、自定义代码、框架矩阵和 UMA 预算。错误发生在解析、权重读取、CUDA 初始化或 engine 反序列化的阶段不同。以最小模型验证框架，以同模型旧容器验证版本，形成二分。

### 45.9 API 健康但回答错

对固定 canary 检查模型 ID、chat template、system prompt、tokenizer、量化/adapter、停止条件、RAG 索引和路由。不要只重启。若新版本问题，切旧 manifest；保存错误请求的脱敏 token/配置证据。

### 45.10 TTFT 突增

分解客户端网络、网关排队、tokenization、prefill、模型冷载和 UMA swap；比较请求长度与并发。冷模型则调整预热，排队则 admission，长输入则配额，系统压力则卸载低优任务。平均 GPU 利用率不能单独定位。

### 45.11 decode 变慢

检查并发/KV、输出长度、功耗/温度、其他 GPU 作业、kernel/框架升级和 speculative 接受率。用旧版相同请求桥接；Nsight 只在复现后采热点。不要首先改变采样参数掩盖性能。

### 45.12 OOM

停止接收新重请求，保留管理余量；识别是加载峰值、KV、激活、训练 optimizer、并发模型还是宿主内存。按降级阶梯减并发/上下文/batch、卸冷模型或换量化。CUDA OOM 后服务进程健康不确定时受控重启并跑 canary。[S10]

### 45.13 swap 激增

查新模型/并发、数据 loader、编译、页缓存与后台应用；结合延迟确认影响。不能在活跃训练/服务时盲目 drop cache。先停低优任务、降低并发，观察回收；持续恶化进入排空。

### 45.14 磁盘告警

`df -h` 与 `df -i` 定位文件系统，再按目录 owner/年龄/引用列候选。先停下载/checkpoint；删除明确无引用临时项，压缩/轮转日志，迁移可重建缓存。任何共享 volume 清理先预览并批准。

### 45.15 容器 crash loop

暂停自动重启，保存退出码、最后日志、inspect 与 image digest；以相同配置前台复现。区分配置/secret、权限、端口、模型、GPU、schema。修因后单次启动、健康/canary，再恢复策略。

### 45.16 端口冲突

`ss -ltnp` 确认 bind 地址、PID 与 owner；对照端口台账。若旧实例，先判断是否承载流量；若未登记进程，调查来源。通过改随机端口绕开会留下影子服务，不作为生产修复。

### 45.17 RAG 无结果

按文档存在/ACL、解析、chunk、embedding、索引版本、过滤、召回和 rerank 检查。先用已知文档与精确问题定位；若 ACL 过滤导致空结果属于正确保护。禁止临时关闭租户过滤验证。

### 45.18 RAG 幻觉增加

检查问题分布、检索命中/引用、prompt/template、生成模型/量化和知识版本；比较无检索与 oracle context。若证据不足，恢复拒答策略。把 top-k 无限加大可能增加噪声与上下文压力。

### 45.19 图像黑图/伪影

固定 seed 比对基础/LoRA、dtype、分辨率、workflow 节点/版本和 VAE；保存中间结果。性能优化 kernel/量化可疑时关闭功能开关。仅凭 UI 预览不能判断文件是否损坏。[SX05][SX06]

### 45.20 视频延迟/断流

从采集权限、浏览器 HTTPS、网络、编码/解码、帧队列、采样、模型到 UI 分段时间戳。确认展示的是新帧；队列积压时丢旧保新通常优于延迟不断增长，但策略需业务批准。[SX07][SX08]

### 45.21 训练 loss 异常

立即保存配置/step/样本 ID/梯度统计，暂停而不覆盖好 checkpoint。检查数据变化、恢复点、学习率、混合精度、有效 batch、tokenizer 和 seed。用小批重放；NaN 后继续训练通常污染状态。

### 45.22 checkpoint 恢复失败

确认完整标记、所有 rank 分片、基础模型、代码/配置/schema 和存储摘要；在副本恢复。若最后点损坏，退前一完整点并量化 RPO；不要编辑 checkpoint 内部结构使其“能读”而不做数值验证。

### 45.23 ARM64 安装失败

查看 Python/ABI/platform tag 与依赖树；确认是否只有 x86_64 wheel。优先官方 aarch64/NGC 组合；需源码构建时固定 toolchain、提交和补丁，先最小 wheel，再集成。`auditwheel show` 辅助查外部库。[S17][SX25][SX27]

### 45.24 CUDA 编译失败

确认容器/toolkit、compiler、目标架构、CMake property、源码支持和并行内存；清理只限项目 build 目录。比较官方 llama.cpp/cuTile recipe。不要随意删除架构或关闭错误检查换取编译通过。[S20][SX11][SX26]

### 45.25 CUDA 非法访问

保留第一个错误和输入形状，隔离复现；同步/调试模式仅测试使用。检查自定义算子与版本，回退标准实现；进程重启清除不确定 CUDA context。使用 Nsight/检查工具时降低负载并注明扰动。[S31][SX28][SX29]

### 45.26 NCCL hang

确定 rank/host/阶段；验证物理链路、接口 Up、地址、双向 SSH、库/容器一致和小 nccl-tests。设置受控超时避免永久占用。不要同时改网卡名、NCCL 环境和模型参数；逐层恢复。[S12][S24]

### 45.27 双机性能差

单机基线、链路、collective、真实模型四级比较；看 rank straggler、接口选择、后台流量和 workload 是否通信密集。若扩展效率低，回单机或换分片策略，而不是用总吞吐掩盖单请求退化。[SX23]

### 45.28 更新后回归

读取 release notes/已知问题，核对实际 OS/driver/CUDA/容器；跑底层、功能、质量、性能、安全分层测试。失败时按已批准路径回容器/应用；OS 回退受平台机制约束，必要时恢复介质重装。不得混装随机旧驱动。[S02][S08][S09]

### 45.29 凭据泄漏

先撤销/限权、生成事件 ID、保存证据；搜索日志、notebook、git、image history、compose 和子进程传播；发新 token 并验证旧 token 不能用。删除明文不是处置完成，派生镜像/备份也要追踪。

### 45.30 runbook 验收

由非作者在隔离环境抽取五类事故执行，不求助口头知识；每次能保护数据、定位层级、完成验证和生成证据。步骤若依赖具体 PID/接口/版本，必须通过发现命令获得而非写死。

## 46. 项目治理、技术交接与生产准入

### 46.1 一个项目一个可追责入口

项目入口页写业务目的、非目标、数据等级、用户、服务 owner、模型/数据 owner、安全与恢复联系人、代码/制品/运行/监控链接和当前状态。个人 notebook 路径不是团队入口；离职账号不是 owner。

### 46.2 状态机

使用提案、实验、候选、生产、冻结、退役状态。每次迁移有准入条件、批准与时间；实验端口/密钥不能随容器重启意外成为生产。冻结表示只允许安全/恢复变更，退役表示身份和数据清除已验证。

### 46.3 风险分级

根据数据敏感、外网暴露、写工具/物理动作、用户规模、不可逆输出和恢复难度分级。纯离线公开数据 notebook 与可控制机器人/读取私有文档的代理不是同一审批强度。风险升高时重新评审，不沿用早期实验结论。

### 46.4 架构决策记录

对框架、模型、量化、容器/原生、单/双机、存储、认证和第三方服务写决策背景、选项、证据、取舍、触发复核条件与退出路径。记录为什么做，不复制最终配置；被替代的决策保留历史关联。

### 46.5 需求可测

把“快、稳定、安全、准确”改为工作负载、P95/P99、错误率、质量集、数据边界、RTO/RPO 和容量范围。需求与基准 manifest 连接；超出范围的新模型/长上下文是需求变更，不默认由现有 SLO 覆盖。

### 46.6 版本责任矩阵

平台团队负责 OS/driver/firmware/runtime，项目团队负责容器/框架/依赖/模型，数据团队负责 lineage/许可/删除，服务 owner 负责 API/SLO；交界处共同签字。谁能升级与谁对回归负责必须一致。[S02][S08]

### 46.7 支持边界

NVIDIA 官方 Spark 配方、NVIDIA 容器、上游开源、第三方 UI/网络与自研 patch 分层。官方存在 playbook 不等于每个改动受企业支持；NIM 权利、模型许可和第三方条款分别确认。[S07][S23][S51]

### 46.8 代码评审

评审不仅看业务逻辑，还看 aarch64 条件、CUDA 架构、依赖 pin、挂载、端口、secret、失败清理、超时和资源上限。生成的 lock/SBOM/manifest 一起审；大二进制和模型不进普通 Git。

### 46.9 变更分类

标准变更是重复验证过的低风险操作；普通变更需同行评审和窗口；紧急变更可缩短前置但保留授权、备份、最小测试和事后复盘。把模型 revision 或数据集更新称为“内容更新”不能绕开质量门。

### 46.10 四眼原则

生产 secret 权限、网络公开、制品晋级、数据删除、OS/firmware 更新和恢复擦盘由执行者外另一人核对精确目标。双人确认是减少误操作，不把所有日常诊断变成官僚等待。

### 46.11 发布包

包含变更单、架构/容量、版本 manifest、image/model/data digest、测试、SBOM/MBOM、备份/回滚、监控、告警、runbook、许可与批准。发布包内容寻址，服务启动日志引用它；口头说“和昨天一样”不是发布证据。

### 46.12 生产准入十门

功能、语义质量、性能、容量、安全、隐私/许可、可观测、备份恢复、回滚与运维交接全部通过。某门不适用需解释；风险接受写期限、补偿控制和 owner，不能永久写“以后处理”。

### 46.13 分阶段发布

候选在隔离端口预热，离线集通过后给内部 canary，再小比例真实流量，最后全量；每级有最小样本、观察时间与自动/人工回退。模型输出非确定时用分布/任务指标，不要求字符串逐字相同。

### 46.14 回滚准备

旧 image、模型、配置、schema 可用且能加载，流量切换路径已测。数据/schema 的 forward-only 变更需要双读/兼容或恢复方案；“重新拉旧容器”在外网/许可故障时不可靠。

### 46.15 上线观察

发布期间看请求、质量 canary、TTFT/decode、错误、UMA、CPU、磁盘、队列和安全拒绝；指定决策人。无业务流量时用合成 canary，但不能因此宣布真实分布稳定。

### 46.16 模型卡本地补充

在上游模型卡外记录本项目用途、禁止用途、量化/adapter、数据、语言/领域测试、已知失败、安全策略、资源和退役条件。上游声明不能覆盖本地修改造成的变化。

### 46.17 数据卡

记录来源、许可/同意、时间、抽样、清洗、标签、敏感字段、偏差、split、防泄漏、保留与删除。RAG 语料也需数据卡，因为更新频率和 ACL 会直接改变答案。

### 46.18 运维交接会

作者现场演示冷启动、健康/语义验证、查版本、看指标、一次故障恢复、备份恢复与回滚；接手者实际操作。录屏可辅助，不能替可复制命令和权限。交接后撤销不再需要的作者特权。

### 46.19 权限交接

盘点 Git/registry/NGC/Hugging Face/secret store/主机/网关/监控/备份与第三方账号。采用组织身份和组授权，个人 token 换服务身份；验证新 owner 能恢复，旧 owner 已撤销。

### 46.20 日常节奏

每日看告警/容量，周度看失败与质量样本，月度恢复样本/依赖风险，季度升级/回滚/安全与容量演练。频率按风险调整；没有变化也记录复核结论和证据时间。

### 46.21 运营评审

同屏展示 SLO、质量、资源、事件、变更、成本/能耗近似、容量预测、依赖 EOL 和未接受风险。避免只报 uptime 而忽略错误答案，也避免只报模型分数而忽略恢复。

### 46.22 例外管理

例外写被绕过控制、原因、范围、补偿措施、批准、失效日期和关闭证据。到期自动阻断新发布；例外不能通过复制项目无限续命。

### 46.23 人员流动

至少两人理解关键服务；季度让非作者演练。紧急联系人和恢复密钥可达性在休假/离职前复核。知识风险进入容量计划，不把单人英雄行为当可靠性。

### 46.24 供应商与许可复核

模型、数据、容器、NIM entitlement、UI、overlay network 和 API 每季度核对条款/版本/EOL；限制改变时停止新用途并评估现有副本。许可证扫描结果由负责人解释，不只存报告。

### 46.25 生产验收

随机选择一次部署，接手者能从入口页追到来源、批准、运行、监控、备份和退出；随机撤销一个 owner 权限不破坏服务；一次 canary 回滚和一次恢复演练符合目标，方可签收。

## 47. 迁移、重平台化与退出：避免把 Spark 变成永久孤岛

### 47.1 可移植核心

业务核心以源码、开放数据 manifest、模型/adapter、标准 API schema、容器构建和测试表达；把 Spark 专属启动/架构参数放适配层。可移植不是所有平台用同一个 binary，而是同一意图能用目标平台原生构建并验证。

### 47.2 迁移触发器

容量连续越线、SLO 无法满足、依赖/EOL、许可、合规、团队技能、设备故障率、需要多租户隔离或工作负载转向边缘/云，均可触发。提前设阈值，避免故障当日才讨论去向。

### 47.3 资产清单

迁移前列代码、镜像、wheel、模型、adapter、engine、数据、索引、数据库、用户、秘密、域名、证书、端口、监控、备份、runbook、许可和审计。对每项标记复制、重建、转换、重新授权或删除。

### 47.4 ARM64 到 x86_64

不能复制本地 wheel、venv 或 CUDA binary。目标平台重新解析/构建依赖，按其 GPU compute capability 编译；纯 Python lock 可作为输入但需新平台解析验证。aarch64 专属 patch 重新评估，不无条件保留。[SX25][SX26]

### 47.5 x86_64 回 Spark

先做依赖可得性审计，找只有 x86 wheel、内联汇编、架构假设和镜像 manifest；优先官方 ARM64 NGC/配方，缺失项源码构建。移植验收包含导入、最小 CUDA、数值、性能与打包，不以“pip 成功”结束。[S06][S17]

### 47.6 GPU 架构迁移

源码保留目标架构配置，不复制只含旧 cubin 的产物。若依赖 PTX JIT，记录首次编译和兼容边界；性能 kernel 在新 GPU 重做正确性/profile。Spark 的 `121a-real` 等参数来自特定配方，不是跨 GPU 常量。[S20][S31]

### 47.7 容器迁移

使用多架构或各架构独立 digest；Dockerfile 中基础镜像、系统包、下载 URL 和编译条件显式。迁移时对 image 用户、入口、GPU runtime、共享内存和挂载重新评估，不能只改 `--platform` 强行运行。

### 47.8 模型格式

保留最接近上游、可长期读取的原始权重与 tokenizer，再派生 GGUF、NVFP4、TensorRT engine。迁移优先重建派生物；直接复制 engine 只在硬件/runtime 矩阵完全受支持且验证通过时使用。[S15][S20][SX03]

### 47.9 API 契约

把客户端依赖限定在版本化 schema、认证、错误和模型能力，不依赖某 engine 私有字段。OpenAI 兼容端点仍需测试 stream chunk、finish reason、tool call、错误码和 token accounting；兼容名称不是完整契约。

### 47.10 数据迁移

原始/派生 manifest、ACL、删除标记与摘要同行。大数据先基线复制、再增量、最后短暂停写切换；源/目标记录数、大小、摘要和抽样语义核对。不要用数据库 dump 成功替代应用一致性验证。

### 47.11 RAG 索引

embedding 模型/版本、距离度量、chunk、metadata schema 与 ACL 共同决定索引。目标向量库不兼容时从原文重建；并行 shadow query 比较召回与引用。切换后源索引按保留计划删除。[S18]

### 47.12 用户与会话

账号迁到组织身份，角色映射最小权限；密码 hash、会话 token 通常不应跨系统复用。聊天/文件是否迁移由隐私与业务决定，用户知悉缺失和新边界。旧会话在切换时撤销。

### 47.13 secret 与证书

在目标创建新 secret，验证后切流，再撤销源；不通过导出 `.env` 搬迁。证书 SAN/DNS/网关随目标变化，短期双栈设置到期时间。日志证明旧凭据没有继续使用。

### 47.14 单机到双机

先证明模型/容量需要跨机；完成物理链路、地址、SSH、NCCL 分层测试，再选择 TP/PP/数据并行。每 rank manifest 一致，失败策略明确。双机不是单机服务的透明高可用。[S12][S14][S15][S24]

### 47.15 双机回单机

准备较小/更强量化模型、较短上下文或低并发降级；API 返回实际模型 ID/能力。若业务不能接受质量差异，就进入不可用策略而非静默降级。恢复双机后重新 warm/canary。

### 47.16 Spark 到集群

先容器化和外置状态，再映射 GPU、存储、secret、网络、健康、调度和监控；在小命名空间重跑基准。Kubernetes/Slurm 的存在不自动解决模型缓存、UMA 预算或多节点通信，资源模型需按目标硬件重写。[S11]

### 47.17 集群到 Spark

筛掉依赖多 GPU/高显存/专用存储的任务，缩模型、量化、adapter 或抽样数据；把分布式服务合并时仍保持逻辑隔离。目标是适合边缘/个人工作站的可用子集，不冒充等价容量。

### 47.18 第三方服务退出

对 LM Studio/Tailscale/外部 API/对象存储记录数据导出、配置替代、身份撤销和客户端重定向。若私有格式不可导出，提前保留开放的原始模型/数据/配置；退出测试纳入采购验收。[SX16][SX17]

### 47.19 shadow 与双写

读服务可将脱敏副本流量 shadow 到目标，比较质量/延迟而不回用户；有状态写入避免长期双主，采用可回放日志或短期双写且核对幂等。shadow 不应把数据发送到未批准边界。

### 47.20 切换门

目标通过功能、质量、性能、容量、安全、恢复；源备份和回退仍可用；DNS/路由 TTL、客户端缓存、长连接、队列和定时任务已处理。切换指定唯一决策人和停止条件。

### 47.21 回退门

错误率、质量 canary、P99、资源或数据差异过阈立即停止新写/流量并回源；已在目标产生的写入有回放或隔离方案。回退不是简单改 DNS，需确认所有消费者和后台 worker。

### 47.22 性能重基线

新硬件/框架的绝对数字不可直接接旧曲线。用桥接工作负载同窗比较，解释 tokenizer、batch、网络和测量差异；随后开启目标平台基线。迁移成功由业务 SLO 与质量判定，不要求每个微指标相同。

### 47.23 成本与能耗

比较总拥有/运营：设备、存储、网络、许可、工程维护、停机、恢复与人员；记录每完成任务/百万 token 的近似能耗需同条件测量。价格和电价是时间/地区变量，决策日复核，不把本分册写成静态报价。

### 47.24 源端封存

切换稳定后导出审计/必要数据，撤 token/证书/DNS/隧道，停止服务，删除容器/卷/模型/索引，按策略处理备份，关闭账号与监控。保留只读归档需 owner、期限和访问控制。

### 47.25 退出验收

从资产清单逐项有目标位置或删除证明；源端无监听、有效凭据、计划任务、外部路由和未处理用户数据；目标可独立恢复和回滚；许可/支持关系更新；复盘把平台专属依赖和实际停机回写下一次计划。

## 48. 机器可查询的工程证据包

### 48.1 为什么要结构化

长篇报告适合解释，事件响应和升级比较需要查询。每次实验、构建、发布、故障和恢复生成同一主键的 manifest、原始指标、日志索引与人类结论；图表能追到原始记录，原始记录能追到版本与命令。结构化并不取消文字判断，而是阻止关键事实只存在截图或聊天中。

### 48.2 核心实体

最小实体为 `project/workload/run/artifact/environment/dataset/deployment/incident/decision`。每个有稳定 ID、创建时间、owner、状态和父子关系；artifact 用 digest，environment 用版本矩阵，run 引用 workload 与所有输入，deployment 引用已批准 run。名称变化不改变 ID。

### 48.3 运行记录

run 保存入口命令数组而非拼接 shell 字符串、工作目录、允许公开的环境变量名、开始/结束/退出码、节点/rank、随机种子、输入摘要、输出摘要、资源峰值和采集器版本。秘密只记引用 ID；失败运行同样保留，避免成功样本偏差。

### 48.4 环境快照

快照包含 DGX OS、kernel、driver、CUDA、容器 digest、Python/ABI、锁文件、GPU/节点拓扑和关键配置。动态字段与稳定字段分开：温度/水位属于运行观测，版本属于环境身份。人工编辑快照会产生新 revision 和审计记录。[S02]

### 48.5 指标语义

每个指标记录单位、聚合、窗口、标签、时钟来源与缺失语义。例如 `tokens_per_second` 必须说明输出或总 token、系统或单请求；内存说明采集 API 与 Spark UMA 限制。缺失值不自动当零。[S10]

### 48.6 验证断言

把验证写成 `{对象, 条件, 观测, 阈值, 结果, 证据}`：模型 canary、数值容差、P99、摘要、ACL、恢复时间均可统一表示。断言版本化；阈值改变时旧结果不被改写，而是重新评价或运行。

### 48.7 来源关系

外部文档编号、访问日期、固定提交与本地决策关联。事实、上游建议、本地实测和工程推断分字段；这样升级时能查询“哪些结论依赖已变化页面”，不会把本地经验冒充官方保证。[S51]

### 48.8 完整性与访问

manifest 完成后生成摘要并写只追加存储；原始敏感输入独立加密，查询层只暴露脱敏索引。项目用户能看自身运行，平台人员看系统指标，安全审计按事件授权。结构化集中不意味着所有人可读全部数据。

### 48.9 保留与压缩

生产发布、事故、恢复和关键基准长期保留；高频逐请求 trace 按采样/聚合后到期。删除策略保留聚合不保留敏感正文，并保证引用不会成为无解释悬空。法律/调查 hold 优先但有具名批准。

### 48.10 自动检查

CI 验证必填字段、digest 格式、引用闭包、时间顺序、版本矩阵和秘密模式；发布门查询是否具备成功的功能/质量/性能/安全/恢复断言。自动检查只判断证据存在和规则结果，不替代风险接受者签字。

### 48.11 典型查询

应能回答：某容器 digest 部署在哪里；某数据版本训练了哪些 adapter；某 driver 更新后哪些基准退化；某泄漏 token 出现在哪些运行；某模型的最后恢复演练何时；某离职 owner 还控制哪些资产。答不出说明 lineage 或身份治理存在缺口。

### 48.12 最终验收

任选一个线上请求，从 trace 定位 deployment、发布包、model/container/data digest、环境、canary 与 owner；任选一个制品撤销，在限定时间列出全部派生与部署；再由另一人用证据包复跑一个最小场景。三条链闭合，分册中的工程方法才真正可操作。

## 49. 参考工作流选择矩阵：从约束反推实现

### 49.1 先判数据边界

数据绝不离机时，排除任何运行时外部模型/embedding/遥测，提前缓存全部权重、代码和许可材料；允许受控外部 API 时，仍逐字段定义可发送内容、驻留地域、日志与失败降级。所谓“本地 UI”不证明后端本地。

### 49.2 再判交付形态

个人探索优先 notebook/CLI 与可重建环境；团队交互优先有认证的 API/UI、持久状态和 SLO；批处理优先 manifest、队列、checkpoint 与幂等。不要把 notebook 后台进程直接包装为团队生产服务。

### 49.3 推理引擎选择

追求 Python 生态与 OpenAI 风格服务可先验证 vLLM；固定模型、可承担 engine 构建时评估 TensorRT-LLM；离线 GGUF/轻量分发评估 llama.cpp；桌面模型管理可用 Ollama/LM Studio。选择以目标模型支持、质量、容量、客户端契约和退出成本共同评分。[S14][S15][S20][S21][SX16]

### 49.4 训练路径选择

需要可读原生控制与官方示例时从 PyTorch 起步；需要 recipe 与 NVIDIA 训练栈时评估 NeMo；快速 PEFT 迭代可试 Unsloth；配置/UI 驱动的多模型实验可试 LLaMA Factory。先跑同一小数据门，再比较 ARM64 依赖、质量、checkpoint 和维护成本。[S16][S17][SX01][SX02]

### 49.5 量化或扩节点

容量不足先确认权重、KV/激活还是并发造成。若单模型过大，可评估受支持量化或双机张量并行；若只是多独立请求，复制/排班可能更好。量化必须过质量门，双机必须过网络与故障门。[SX03][S12][S24]

### 49.6 视觉路径

模板化图像生成和设计协作选 ComfyUI；训练专属概念 LoRA 使用 FLUX 微调链并保留基础/微调对照；实时摄像头理解使用 Live VLM；长视频检索/告警使用 VSS。四者输入隐私、存储与延迟目标不同，不因都含视觉模型而合并运维。[SX05][SX06][SX07][SX08]

### 49.7 知识应用路径

证据问答优先标准 RAG，关系探索/多跳且能承担 ontology 维护时评估知识图谱。若无金标准问题、引用和 ACL 测试，暂不扩充模型；先修数据和评测。图数据库不是向量库的自动升级。[S18][SX20]

### 49.8 科学计算路径

先用目标算法/数据规模确认 cuDF/cuML、JAX 或领域 notebook 的真实收益；保留 CPU/标准库基线与数据转换成本。需要自研 kernel 时才进入 cuTile/CUDA profile 链，且端到端收益与数值门同时成立。[S25][SX09][SX10][SX11]

### 49.9 单机或多机

单机能在安全余量内达标时保持单机，降低通信与恢复复杂度；超过容量或计算窗口时，先测 CX-7、SSH、NCCL，再测模型分片。四节点交换机方案只有在管理、地址、监控和版本一致性成熟后采用。[S12][S13][S24]

### 49.10 原生或容器

系统/桌面集成、设备 UI 可能需要原生 ARM64 安装；GPU 框架、训练、编译优先官方容器以固定栈。容器不能解决内核/driver 和数据权限，原生也不能免除 lock/manifest。两种路径均需可清理、可恢复。

### 49.11 立即停止的条件

来源/许可不清、只有错误架构制品且无法审计构建、没有管理余量、关键数据无备份、服务必须匿名暴露、质量无测试集、升级无回退、代理需要无限工具权或机器人无硬急停时停止上线。停止是风险控制结论，不是实现失败。

### 49.12 决策输出

最终不是一个框架名称，而是一页约束、候选比较、实测证据、选定架构、容量与版本矩阵、风险、迁移/退出触发器。半年后若约束变化，重新评分；保留旧决策说明为何当时合理。
