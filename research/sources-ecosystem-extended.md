# NVIDIA DGX Spark 生态案例与区域决策手册：扩展来源台账

> 检索与复核日期：2026-08-04（Asia/Shanghai）。本台账只收录 `research/ecosystem-casebook.md` 相对 E01–E73 新增的来源；基础硬件、价格、OEM、软件、云与既有案例证据继续引用 `research/sources-ecosystem.md`。EX 编号不是质量排名。法规、监管指引、采购规则和价格都可能变化，项目组应让法务、隐私、安全、财务与采购负责人基于实际主体、地区、数据和用途复核，本文不构成法律、医疗或金融建议。

## 一、跨行业治理与区域制度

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

## 二、平台、竞品与 OEM 运维证据

| 编号 | 证据级别 | 来源与链接 | 复核时可确认的内容 | 使用限制 |
|---|---|---|---|---|
| EX13 | P2 | [ASUS Ascent GX10 support knowledge base](https://www.asus.com/us/supportonly/gx10/helpdesk_knowledge/) | GX10 已有两、三、四机连接、OS 更新、初始设置与易失性说明等支持文章入口 | 支持文章存在不等于多机性能线性，也不等于全球同一服务等级 |
| EX14 | P2 | [ASUS Ascent GX10 warranty policy](https://www.asus.com/us/networking-iot-servers/desktop-ai-supercomputer/ultra-small-ai-supercomputers/asus-ascent-gx10/helpdesk_warranty?model2Name=ASUS-Ascent-GX10) | 保修排除、送修前移除数据、跨国保修限制、可询问延保等条款 | 页面地区与具体 SKU/合同优先；不能把通用保修页视为已购现场支持 |
| EX15 | P1/P2 | [Apple MLX](https://github.com/ml-explore/mlx) | Apple silicon 的统一内存数组框架、Python/C++/C/Swift API、动态图、训练与推理示例 | 开源能力不证明 CUDA 应用无需迁移；仓库活跃度不等于企业支持 SLA |
| EX16 | P1 | [Microsoft：Windows AI / Foundry Local FAQ](https://learn.microsoft.com/en-us/windows/ai/faq) | Foundry Local 的本地推理、OpenAI-compatible API、硬件后端选择、离线行为与 SDK 稳定性提示 | 模型目录、执行提供程序和预发布 API 随版本变化；需锁定 Windows/驱动/包版本 |
| EX17 | P1 | [AMD ROCm compatibility matrix](https://rocm.docs.amd.com/en/latest/compatibility/compatibility-matrix.html) | ROCm 对 Ryzen AI Max 300 等硬件、操作系统、驱动和框架的当期支持矩阵入口 | “列入支持”不是所有算子和第三方项目同等成熟；预览版不得当作长期支持承诺 |
| EX18 | P2 | [ASUS USA：TAA-Compliant Product Lines, Q1 2026](https://www.asus.com/us/site/assets/data/TAA-flyer_Q1_2026_Final.pdf) | 文件列出特定 GX10 型号的 TAA 声明，可作为美国公共采购候选证据之一 | 必须核对采购时最新型号、产地、合同车辆及机构要求；宣传文件不是法律裁定 |

## 三、行业风险、审计与内容来源

| 编号 | 证据级别 | 来源与链接 | 复核时可确认的内容 | 使用限制 |
|---|---|---|---|---|
| EX19 | P1 | [HHS：Guidance on HIPAA risk analysis](https://www.hhs.gov/hipaa/for-professionals/security/guidance/guidance-risk-analysis/index.html) | ePHI 的机密性、完整性、可用性风险分析覆盖所有创建、接收、维护或传输介质 | 美国 HIPAA 适用性取决于实体与关系；本地处理不替代风险分析、政策和物理控制 |
| EX20 | P1 | [HHS：Guidance on HIPAA and cloud computing](https://www.hhs.gov/hipaa/for-professionals/special-topics/health-information-technology/cloud-computing/index.html) | 云处理 ePHI 时的 BAA、风险分析、SLA、备份与恢复责任 | 说明“可用云”但不为任何云或本地设备背书；合同和配置决定风险 |
| EX21 | P1 | [FDA：Good Machine Learning Practice](https://www.fda.gov/medical-devices/software-medical-device-samd/good-machine-learning-practice-medical-device-development-guiding-principles) | 医疗器械 AI/ML 的全生命周期、代表性数据、人机团队、独立测试和监测原则 | 研究原型与医疗器械用途的监管边界需依法确认；不能用本地设备绕过临床验证 |
| EX22 | P1 | [Federal Reserve：SR 26-2 Revised Guidance on Model Risk Management](https://www.federalreserve.gov/supervisionreg/srletters/SR2602.htm) | 2026-04-17 更新并替代 SR 11-7，强调按银行模型风险、规模和复杂度实施治理、验证和控制 | 适用对象与监管机构需确认；本文只借其可审计模型治理思想，不作金融合规结论 |
| EX23 | P1 | [NIST SP 800-82 Rev.3：Guide to OT Security](https://csrc.nist.gov/pubs/sp/800/82/r3/final) | 在制造、交通、楼宇和其他 OT 中兼顾性能、可靠性、安全与网络防护的指导 | 非产品认证；OT 变更需安全评估、分区和现场测试，不得直接从实验桌面连接生产控制网 |
| EX24 | P2/标准组织 | [C2PA Specifications](https://spec.c2pa.org/specifications/) | 内容来源与修改历史的可验证凭证、实现与安全指导入口 | C2PA 提供来源信号，不判断内容真假、版权归属或使用合法性；工具兼容性需测试 |
| EX25 | P1 | [U.S. Copyright Office：Copyright and Artificial Intelligence](https://www.copyright.gov/ai/) | 数字复制、AI 生成输出可版权性和训练议题的官方报告入口 | 适用于美国版权分析且政策仍在演进；项目素材许可和地区法律仍须逐项审查 |

## 四、扩展来源的审计规则

1. **制度不是标签。** 文中出现“GDPR”“HIPAA”“AI Act”“TAA”“政府采购”时，只表示该制度进入核查清单，不表示任何方案已经合规或认证。
2. **本地不是豁免。** 单机减少一类数据传输，却增加终端物理安全、补丁、密钥、备份、离职交接与失窃风险；合规结论必须覆盖完整处理活动。
3. **新版本优先。** 例如美国银行模型风险管理已由 SR 26-2 替代 SR 11-7；Windows、ROCm、DGX OS 和 OEM 固件均应记录采购/验收时版本。
4. **厂商材料只证明声明。** OEM 支持页、兼容列表和 TAA 清单可用于形成投标证据包，但合同中的 SKU、地区、保修、响应时间与替换件承诺才是可执行边界。
5. **竞品比较保持任务等价。** MLX、ROCm、Foundry Local 与 CUDA 不是抽象“生态分数”；必须用同一数据、模型、质量门槛、上下文、并发、能耗与工程时间做 POC。
6. **案例均为原创合成决策案例。** 它们基于公开事实构造，目的在于展示决策方法，不声称对应某个真实客户、真实成交或真实收益。
