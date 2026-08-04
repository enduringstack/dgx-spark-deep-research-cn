# DGX Spark 硬件系统工程验证手册：扩展来源

> 访问日期：2026-08-04（Asia/Shanghai）。<br>
> `H01`–`H24` 沿用 [sources-hardware.md](sources-hardware.md)，本文件只登记验证手册新增的 `HX01`–`HX13`。<br>
> 来源等级：A1 为标准组织、NVIDIA、Linux 内核或工具项目的正式规范/文档；A2 为上述组织的解释性技术资料。组件与工具的一般能力不自动证明 DGX Spark 已实现全部可选功能。

## [HX01] USB Power Delivery Compliance Test Specification

- 标题：**USB Power Delivery Compliance Test Specification**
- URL：https://www.usb.org/document-library/usb-power-delivery-compliance-test-specification-0
- 发布信息：USB-IF，Revision Q3 2026，2026-05-31
- 来源等级：A1
- 支持的验证主张：正式 PD 验证需要区分物理层、协议层与电源层；普通功率计或操作系统日志不足以替代合规分析仪。手册据此将“原装适配器身份/协商观察”与“USB-IF 合规认证”严格分开。

## [HX02] USB Type-C 与 PD 测试索引

- 标题：**USB Type-C® and USB Power Delivery Testing Index**
- URL：https://www.usb.org/usbc
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：USB-IF 列出 Type-C 功能、互操作、线缆和 PD CTS 的不同测试套件与批准设备；协议分析仪、供电测试仪和互操作测试各自回答不同问题。

## [HX03] USB PD 240W 与认证标识说明

- 标题：**USB Charger (USB Power Delivery)**
- URL：https://www.usb.org/usb-charger-pd
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：USB Type-C/PD 的扩展功率范围可到 240W，合规和认证标识需对应测试/Integrators List；这不构成使用任意 240W 适配器替换 DGX Spark 原装电源的许可，后者仍受 H07/H08 的整机要求约束。

## [HX04] NVM Express SMART、错误与耐久解释

- 标题：**Features for Error Reporting, SMART, Log Pages, Failures and Management Capabilities in NVMe Architectures**
- URL：https://nvmexpress.org/resource/features-for-error-reporting-smart-log-pages-failures-and-management-capabilities-in-nvme-architectures/
- 访问日期：2026-08-04
- 来源等级：A2（标准组织解释材料）
- 支持的验证主张：Critical Warning、media/data integrity errors、unsafe shutdowns、power-on hours、Percentage Used、available spares、persistent event/telemetry 是不同字段；单一“健康百分比”不能替代完整基线与趋势。

## [HX05] NVMe Base Specification 2.0a

- 标题：**NVM Express Base Specification, Revision 2.0a**
- URL：https://nvmexpress.org/wp-content/uploads/NVMe-NVM-Express-2.0a-2021.07.26-Ratified.pdf
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：SMART/Health Information Log 的标准字段语义；Percentage Used 是厂商特定耐久估计，不能被当成精确寿命倒计时。新控制器可能实现更新规范，现场应记录实际 identify/log 支持。

## [HX06] linux-nvme/nvme-cli

- 标题：**NVMe management command line interface**
- URL：https://github.com/linux-nvme/nvme-cli
- 访问日期：2026-08-04
- 来源等级：A1（Linux NVMe 官方工具项目）
- 支持的验证主张：`nvme list`、`id-ctrl`、`smart-log`、错误/日志读取与 JSON 输出可用于可重复盘点；破坏性 format/sanitize 命令不属于常规验收，必须隔离并单独授权。

## [HX07] fio 文档

- 标题：**fio — Flexible I/O tester documentation**
- URL：https://fio.readthedocs.io/en/latest/fio_doc.html
- 访问日期：2026-08-04
- 来源等级：A1（项目正式文档）
- 支持的验证主张：I/O 结果依赖 engine、block size、iodepth、numjobs、direct、runtime、ramp、读写混合、文件大小和输出格式；不记录 job file 的“顺序读速度”不可复现。写测试具有数据破坏和磨损风险。

## [HX08] iperf3 文档

- 标题：**iperf3 documentation / Invoking iperf3**
- URL：https://software.es.net/iperf/
- URL：https://software.es.net/iperf/invoking.html
- 访问日期：2026-08-04
- 来源等级：A1（ESnet/LBNL 项目文档）
- 支持的验证主张：iperf3 是主动 IP 网络测量工具；可记录 JSON、正向、`-R` 反向、`--bidir` 双向、并行流、绑定接口与服务器端输出；zero-copy/affinity 属显式的极端优化，必须在报告中标明。

## [HX09] Linux 网络接口统计

- 标题：**Interface statistics — The Linux Kernel documentation**
- URL：https://docs.kernel.org/networking/statistics.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：`ip -s`、rtnl、ethtool 标准组和驱动自定义统计的来源不同；错误统计可能存在端口级/主机侧范围差异；应比较负载前后增量，而非只看一次绝对值。

## [HX10] mlx5 ethtool counters

- 标题：**Ethtool counters — Linux mlx5 driver documentation**
- URL：https://docs.kernel.org/networking/device_drivers/ethernet/mellanox/mlx5/counters.html
- 访问日期：2026-08-04
- 来源等级：A1（NVIDIA/内核驱动文档）
- 支持的验证主张：mlx5 计数器按物理端口、VF/PF、优先级、流量和错误分组；某些错误递增提示 NIC、link 或网络问题，`ethtool -S` 通常比汇总接口统计更细。字段集合随驱动/固件变化，判据应基于可解释增量。

## [HX11] NVIDIA nccl-tests 与性能解释

- 标题：**NVIDIA/nccl-tests**
- URL：https://github.com/NVIDIA/nccl-tests
- 标题：**Performance reported by NCCL tests**
- URL：https://github.com/NVIDIA/nccl-tests/blob/master/doc/PERFORMANCE.md
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：多节点构建需 MPI；测试覆盖 correctness 和 performance；消息范围、迭代、warmup、datatype、rank 统计需固定；`algbw` 与按 collective 数据移动量换算的 `busbw` 不是同一列，不能直接与单口线速混读。

## [HX12] ECMA-74 与 ECMA-109

- 标题：**ECMA-74 — Measurement of Airborne Noise emitted by Information Technology and Telecommunications Equipment**
- URL：https://ecma-international.org/publications-and-standards/standards/ecma-74/
- 版本：22nd edition，2025-12
- 标题：**ECMA-109 — Declared noise emission values of information technology and telecommunications equipment**
- URL：https://ecma-international.org/publications-and-standards/standards/ecma-109/
- 版本：11th edition，2025-06
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：声功率、操作者位置声压和统计验证加数是不同量；正式声明需按规定安装、操作、环境和采样方法。普通手机声级计只能做场地内相对筛查，不能宣称复现/推翻厂商 ECMA 声学声明。

## [HX13] Linux PSI

- 标题：**PSI — Pressure Stall Information**
- URL：https://docs.kernel.org/accounting/psi.html
- 访问日期：2026-08-04
- 来源等级：A1
- 支持的验证主张：`/proc/pressure/{cpu,memory,io}` 提供因资源压力而停顿的时间比例；它比“剩余内存”更能描述 UMA 压力下任务是否实际等待，适合与延迟、swap 和 OOM 时间线关联。

## 使用限制

1. `HX` 来源定义的是工具/标准的测量语义，不保证某台 DGX Spark 的结果。
2. 手册中的默认判据优先采用“基线无新增错误、结果可重复、无非预期重启/掉盘/OOM”等相对门槛；没有官方下限时不虚构固定吞吐。
3. 需要改变供电、断链、满盘、写盘、固件、安全启动或恢复介质的实验，必须在可丢弃数据、维护窗口和现场监护条件下执行。
4. USB-IF、ECMA、NVM Express 的正式合规/声明需要合格设备与方法；本手册中的低成本筛查不能冒充认证。
