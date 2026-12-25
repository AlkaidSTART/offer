# OfferBird 技术选型与上线标准 v1.1

对应 [PRD v1.0](PRD.md)。本文记录目标架构与发布条件。当前仓库为 Flutter 示例工程，已有移动端打包工作流，尚未完成依赖接入、数据源验证、分仓或生产验收。

## 1. 架构边界

客户端 offerbird 与公开数据仓库 offerbird-data 分开发布。客户端离线完成个人业务，公共数据发布端只生成可再分发的招聘目录。目录服务中断不影响个人库。首版无需账号、常驻应用服务器或跨设备同步。

公开站点 → 独立采集器 → 规范化与差异比较 → 版本化静态目录 → 客户端缓存 → 本机推荐

用户操作 → View → Riverpod Notifier → 业务用例 → Repository → Drift 事务 → 状态流刷新视图

按进度、发现、管理、备份划分功能目录。共享领域模型独立于 Flutter。View 负责呈现，Notifier 管理界面状态，跨表事务、统计和导入规则集中在业务用例，Repository 隔离存储与网络。参见 [Flutter 架构建议](https://docs.flutter.dev/app-architecture/recommendations)。

## 2. 技术选型

[组件复用清单](components.md) 按原型指定可直接使用的控件、插件与验证要求。优先复用已有组件，避免重复实现。

| 层 | 生产选型 | 理由与边界 |
| --- | --- | --- |
| 移动端 | Flutter stable + Dart，Android Kotlin、iOS Swift | 共享业务与组件，原生接口隔离在平台适配层。本机基线 Flutter 3.50.1，项目 Dart 约束 ^3.14.0，接入时以双端构建验证结果锁定 |
| 状态与路由 | [Riverpod](https://pub.dev/packages/flutter_riverpod) + [GoRouter](https://pub.dev/packages/go_router) | 用可替换的依赖做离线测试。三个独立导航栈保留查询、批次与滚动位置，路由只传 ID |
| 设计系统 | Flutter 官方 material_ui、cupertino_ui、ThemeExtension、[flutter_svg](https://pub.dev/packages/flutter_svg) | 集中管理色板、字体、圆角、动效。SVG 仅打包受审素材，弱设备或减少透明度时降级为实色。保留现有 material_ui。表单复用 flutter_form_builder 与 form_builder_validators |
| 存储 | Drift + SQLite，drift_dev + build_runner | 强类型查询、外键、事务、可测迁移。复杂查询和批量导入放后台 isolate，个人库和可重建的岗位缓存分文件 |
| 网络与序列化 | [Dio](https://pub.dev/packages/dio) + url_launcher + json_serializable + JSON Schema | 统一超时、取消、条件请求和错误分类。仅幂等读取有限重试，遵守 Retry-After。生成模型外加运行时边界校验 |
| 日历 | 优先使用 [add_2_calendar](https://pub.dev/packages/add_2_calendar) 调用 [Android Calendar Intent](https://developer.android.com/identity/providers/calendar-provider) 和 [iOS EventKitUI](https://developer.apple.com/documentation/EventKit/accessing-calendar-using-eventkit-and-eventkitui) | 由系统确认保存。iOS 17+ 优先免授权编辑器，旧版按可用能力提示授权或降级。无可用日历时保留记录 |
| 备份 | 版本化 JSON、csv、file_selector、share_plus | 本机交换文件，CSV 防公式注入，JSON 支持完整恢复。默认不把私人数据发到服务端 |
| 采集 | Python 3.13、uv、HTTPX、lxml、Pydantic v2、按需 Playwright | 每来源独立适配，优先结构化读取，仅在允许时启动浏览器。Pydantic 导出数据契约，Dart 端用共享样本验证 |
| 工程质量 | flutter_test、integration_test、Dart analyzer、pytest、Ruff、mypy | 覆盖业务、组件、迁移、接口和端到端流程，采集器用脱敏固定样本回归 |
| 构建与分发 | GitHub Actions、GitHub Releases、GitHub Pages | 移动端签名产物与公开 JSON 独立发布。Pages 仅为首版静态源，域名和路径可替换 |

采用开源组件时记录维护者、许可证、平台兼容性、安全公告、升级路径与替代方案。维护停滞、高危漏洞无修复或缺少关键平台支持时暂停升级或替换。开源依赖与免费托管不自带企业支持合同。版本经 CI 验证后提交 pubspec.lock 和 uv.lock，固定 Flutter、Xcode、JDK、Gradle、Python 与浏览器版本，禁止生产构建浮动跟随 latest。

## 3. 持久化与恢复

- companies、batches、applications、events、board_columns、statuses 使用稳定 UUID。applications 对公司和批次建立外键，保留独立投递 ID，同岗多次投递不加唯一限制。events 按投递 ID、发生时间、写入序排序，存储状态名、结果和统计类别快照。预约时间含原时区，业务时间统一按 UTC 存储。
- 个人库另存岗位快照、收藏、偏好和回收期限。一次事务追加事件、重算当前进度及更新快照。修改历史从事件重算，按批次与状态建索引。公共缓存只通过来源和字符串岗位 ID 关联，删除缓存不得级联删除个人数据。
- 每次数据库变更导出 schema 并提交 [Drift 迁移测试](https://drift.simonbinder.eu/migrations/tests/)。升级前生成一致性备份，测试从所有受支持旧版本升级。失败保留原库并提供恢复入口，禁止删库重建个人数据。降级前检查旧版本是否读得懂新库。
- JSON 用 schemaVersion 标识版本。读入临时区，校验大小、类型、外键、冲突及过期记录，预览后事务合并，未知高版本拒绝写入。CSV 明示有损字段，按行报错。恢复演练比较事件、快照、统计和设置。导出文件含明文个人信息，提示妥善保管并清理临时文件。
- 使用应用沙箱和系统文件保护，配置系统备份排除规则，验证卸载与换机行为。密钥如有需要仅用 Keychain 或 Android Keystore。禁止日志记录简历、备注、搜索词、原始个人文件和令牌。

## 4. 数据发布与运行

遵循[采集规则](collection.md)。建议北京时间 08:15 每日调度，允许手动补跑，按来源限制并发，运行互斥。正式接入前核实自动访问和再分发许可。外部页面、链接、社区配置按不可信输入处理，限制目标域、重定向、响应大小和执行时长。采集阶段不持有发布凭据。

manifest 包含 schemaVersion、版本、生成时间、来源最近成功时间、分片相对路径、大小和 SHA-256。先上传不可变分片并验证，再切换索引，保留上一可用版本。客户端仅从可信 HTTPS 源下载，拒绝越界路径和不兼容主版本。单来源校验失败使用旧缓存，重试不得覆盖新版本。校验和用于识别损坏，发布可信度依赖托管账户和受保护的发布流程。

采集报告按来源记录耗时、页数、条目数、异常空列表、变更量、错误类别和分片大小。连续两次失败或超过 48 小时无成功快照时创建维护告警。异常批量下架暂停该来源发布，复核后补跑。客户端显示数据时间和过期提示，无行为追踪。

[GitHub Pages 限制](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits)包括站点最大 1 GB、每月带宽软限制 100 GB。上线前核实用途条款和目标地区可达性。容量或预计月流量达 70%、访问不稳定或需要合同可用性保障时，迁移至对象存储与 CDN（建议 S3 + CloudFront）。保留相同目录契约，双端点核验后切换，失败切回旧源。70% 为项目预警值。

## 5. 交付门禁与故障处理

| 环节 | 放行要求 |
| --- | --- |
| 拉取请求 | 受保护分支与评审，格式、静态分析、单元与组件测试、迁移和契约测试通过。依赖许可证、安全公告、密钥扫描无未处置高危项。外部贡献不得读取发布密钥 |
| 数据试运行 | 首批来源逐个连续试跑三次，验证完整分页、异常空列表、限流、重试、去重和版本回退。未通过的来源在目录标为未接入 |
| 移动端候选版 | Android 与 iOS 真机覆盖 PRD 验收表、系统日历取消、断网恢复、深浅色、大字体与读屏。使用 profile 构建检查长列表滚动和玻璃特效掉帧，记录机型及结果 |
| 正式发布 | 仅受保护版本标签和审批环境允许签名。Actions 固定完整提交 SHA，默认只读，发布任务单独授权。隔离签名凭据，生成物料清单、校验文件及构建来源记录。未签名 IPA 不进入正式渠道 |
| 回退 | 数据故障切回上一份 manifest 并验证分片。客户端暂停分发，按当前数据库版本发布兼容修复包。验证恢复演练后再恢复发布 |

当前 [构建工作流](../.github/workflows/build-release.yml) 仍由 main 推送触发，存在未签名 IPA 分支，需先拆分验证与发布，并按 [GitHub Actions 安全建议](https://docs.github.com/en/actions/reference/security/secure-use) 收紧权限。以上门禁是实施目标，尚未执行。
