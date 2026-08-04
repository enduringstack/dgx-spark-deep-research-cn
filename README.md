# NVIDIA DGX Spark 深度研究

这是一份面向 AI 开发者、研究团队、技术管理者与采购决策者的中文 DGX Spark 深度研究。报告覆盖硬件架构、软件栈、模型工作流、多机扩展、生态伙伴、竞品、部署运维、成本与风险，并把官方事实、推导结论与第三方实测严格分开。

主文档：[DGX_SPARK_DEEP_RESEARCH.md](DGX_SPARK_DEEP_RESEARCH.md)。

主文档体积较大；如果 GitHub 网页端未完整渲染，可按分编阅读：

- [总论与研究方法](research/editorial.md)
- [硬件、架构与性能边界](research/hardware.md)
- [硬件系统工程验证手册](research/hardware-validation-fieldbook.md)
- [NVIDIA GPU 架构演进](research/nvidia-gpu-architecture-evolution.md)
- [NVIDIA GPU 代表规格参考](research/nvidia-gpu-specifications-reference.md)
- [NVIDIA GPU 内存系统](research/nvidia-memory-systems.md)
- [NVIDIA GPU 服务器与机柜系统](research/nvidia-server-rack-systems.md)
- [PCIe、NVLink、CXL 与 GPUDirect 端到端数据路径](research/nvidia-pcie-nvlink-cxl-data-path.md)
- [RDMA、InfiniBand、RoCE、ConnectX 与 BlueField](research/nvidia-rdma-infiniband-roce.md)
- [NCCL 端到端指南](research/nvidia-nccl-end-to-end.md)
- [软件栈、开发运维与工作流](research/software.md)
- [软件参考工作流深潜](research/software-reference-workflows.md)
- [生态、市场、竞品与伙伴](research/ecosystem.md)
- [生态案例与区域决策手册](research/ecosystem-casebook.md)
- [第三方基准与性能争议审计](research/benchmarks.md)
- [部署、运维、安全与可靠性](research/operations.md)
- [典型场景蓝图](research/scenarios.md)
- [计算、基准、术语与 FAQ 附录](research/appendices.md)
- [全部参考来源与证据账本](research/references.md)

## 研究时间基线

- 资料检索截止：2026-08-04（Asia/Shanghai）
- “30 万字”采用严格口径：主文档不少于 300,000 个 Unicode 汉字字符；Markdown 标记、英文链接、代码与标点不计入这条汉字验收线
- 主要事实来源：NVIDIA 官方产品页、DGX Spark User Guide、Release Notes、NVIDIA 官方 GitHub 与 OEM/开源项目一手资料
- 动态信息（价格、版本、供货、兼容性）均要求标注查询日期；读者在采购或升级前应再次核验

## 阅读约定

- **[官方事实]**：可由产品页、正式文档、发布说明或厂商原始资料直接支持。
- **[可复现推导]**：依据公开规格进行的计算或工程判断，给出假设与方法。
- **[第三方实测]**：来自可追溯的独立测试；不自动外推到所有固件、环境或负载。
- **[社区经验]**：来自论坛、Issue 或个人实践，只作为故障线索和候选做法。
- **[待验证]**：现有公开证据不足，不将其写成确定事实。

## 仓库结构

- `DGX_SPARK_DEEP_RESEARCH.md`：最终合并版长文
- `research/`：分主题原稿与逐条来源账本
- `scripts/`：合并与质量检查工具

重新生成与验收：

```bash
bash scripts/assemble_report.sh
bash scripts/check_report.sh
bash scripts/audit_citations.sh
perl scripts/check_duplicates.pl
```

## 免责声明

本文不是 NVIDIA 或任何 OEM 的官方说明，不构成采购、投资或合规建议。文中的性能、容量与成本结论受模型、精度、框架、固件、散热、网络、地区价格和时间影响。
