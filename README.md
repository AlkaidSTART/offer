<div align="center">

# OfferBird

**一款面向个人求职者的开源求职进度与岗位管理应用**

本地优先 · 无需注册 · 无广告 · 无埋点 — 把每一次投递、每一场面试、每一个 Offer 都理得清清楚楚

[![Release](https://img.shields.io/github/v/release/AlkaidSTART/offerbird?include_prereleases&style=flat-square&color=1d1d1f)](https://github.com/AlkaidSTART/offerbird/releases)
[![Build & Release](https://img.shields.io/github/actions/workflow/status/AlkaidSTART/offerbird/build-release.yml?style=flat-square&label=build)](https://github.com/AlkaidSTART/offerbird/actions/workflows/build-release.yml)
[![Daily Jobs](https://img.shields.io/github/actions/workflow/status/AlkaidSTART/offerbird/collect-jobs.yml?style=flat-square&label=jobs%20sync)](https://github.com/AlkaidSTART/offerbird/actions/workflows/collect-jobs.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![License: MIT](https://img.shields.io/github/license/AlkaidSTART/offerbird?style=flat-square&color=34c759)](LICENSE)

[界面预览](#界面预览) · [支持平台与优势](#支持平台与核心优势) · [核心特性](#核心特性) · [下载与安装](#下载与安装) · [本地开发](#本地开发) · [参与贡献](#参与贡献) · [相关文档](#相关文档)

</div>

---

## 简介

校招、实习或社招期间同时投递几十家公司时，表格容易乱、群消息容易漏、笔面试时间容易记混。**OfferBird** 基于 Flutter 构建（主要面向 Android / iOS），专注解决个人求职中最核心的四个问题：

- **记下来**：只需填公司名即可快速建卡，同一家公司投多个岗位、同一岗位跨批次重投都能独立追踪。
- **跟得住**：首页实时面试倒计时 + 每条投递完整时间线，长按拖拽或点按即可推进阶段，笔面试日程一键写入系统日历。
- **看得清**：自动按批次或全部汇总漏斗转化率，笔试、面试、终面、Offer 进展一目了然。
- **带得走**：个人数据 100% 存在本机，支持 JSON 完整备份恢复和 CSV 表格迁移，换机不怕丢。

## 界面预览

> 以下均为应用实际运行截图（投递数据为示例数据，「发现」页为每日自动同步的真实公开岗位目录）。

| 概览与面试倒计时 | 我的投递看板 | 每日岗位发现 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/overview.png" width="240" alt="概览与面试倒计时" /> | <img src="docs/screenshots/applications.png" width="240" alt="我的投递看板" /> | <img src="docs/screenshots/discovery.png" width="240" alt="每日岗位发现" /> |

| 投递时间线与日历 | 求职转化漏斗 | 配置与数据管理 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/timeline.png" width="240" alt="投递时间线与日历" /> | <img src="docs/screenshots/stats.png" width="240" alt="求职转化漏斗" /> | <img src="docs/screenshots/management.png" width="240" alt="配置与数据管理" /> |

## 支持平台与核心优势

### 已支持的官方招聘与主流平台

**大厂官方招聘直达**

| <a href="https://jobs.bytedance.com/"><img src="assets/icons/bytedance.svg" width="40" height="40" alt="字节跳动" /></a> | <a href="https://careers.tencent.com/"><img src="assets/icons/wechat.svg" width="40" height="40" alt="微信" /></a> | <a href="https://join.qq.com/"><img src="assets/icons/tencent.svg" width="40" height="40" alt="腾讯" /></a> | <a href="https://zhaopin.meituan.com/"><img src="assets/icons/meituan.svg" width="40" height="40" alt="美团" /></a> | <a href="https://talent.baidu.com/"><img src="assets/icons/baidu.svg" width="40" height="40" alt="百度" /></a> | <a href="https://hr.xiaomi.com/"><img src="assets/icons/xiaomi.svg" width="40" height="40" alt="小米" /></a> | <a href="https://hr.163.com/"><img src="assets/icons/netease.svg" width="40" height="40" alt="网易" /></a> |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 字节跳动 | 微信 | 腾讯 | 美团 | 百度 | 小米 | 网易 |

**综合 / 校招招聘平台**

| <a href="https://www.zhipin.com/"><img src="assets/icons/boss.png" width="40" height="40" alt="BOSS 直聘" /></a> | <a href="https://www.liepin.com/"><img src="assets/icons/liepin.png" width="40" height="40" alt="猎聘" /></a> | <a href="https://www.zhaopin.com/"><img src="assets/icons/zhaopin.png" width="40" height="40" alt="智联招聘" /></a> | <a href="https://www.nowcoder.com/jobs/fulltime/center"><img src="assets/icons/nowcoder.png" width="40" height="40" alt="牛客" /></a> | <a href="https://www.ncss.cn/student/jobs/index.html"><img src="assets/icons/ncss.svg" width="40" height="40" alt="国家大学生就业平台" /></a> |
| :---: | :---: | :---: | :---: | :---: |
| BOSS 直聘 | 猎聘 | 智联招聘 | 牛客 | 国家大学生就业平台 |

> 此外支持自由添加**任意自定义公司与投递渠道**，自动匹配默认公司头像并可自定义主题底色。

### 我们的优势

- **一站聚合，不再多端切换**：将大厂官网（字节、腾讯/微信、美团、百度、小米、网易）与主流招聘平台（BOSS 直聘、猎聘、智联招聘、牛客、国家大学生就业平台）整合在同一入口，统一浏览、筛选、收藏并一键直达官方投递。
- **每日自动同步，永久免费无订阅**：依托 GitHub Actions 每日定时更新近 30 天有效岗位并发布至静态快照，配合双镜像回退与本地缓存，零后端成本、无付费墙、断网也能随时翻看。
- **全链路求职闭环，不止于看岗位**：相比传统招聘平台只管投递、Excel 表格难以维护，OfferBird 打通「发现岗位 → 加入待投递/已投递 → 拖拽推进阶段 → 面试倒计时与系统日历 → 漏斗复盘」全流程。
- **100% 本地优先，隐私完全可控**：无需注册登录、无广告推送、无第三方埋点，所有投递进度、面试面经与薪资记录仅存于本机，支持 JSON 完整备份与 CSV 表格导出，数据随时带走。

## 核心特性

### 1. 概览与实时面试倒计时
- **实时倒计时卡片**：自动汇总即将到来的笔试、面试与用户自定义的网申提醒，24 小时内精确到秒级跳动，并按紧急程度给予柔和视觉提示。
- **快捷悬浮菜单**：支持一键发起「新增投递」「新增面试」「自定义倒计时」。
- **多批次切换**：同时维护多个活跃求职批次（如 `2027 春招`、`日常实习`、`2026 秋招`），支持单批次或「全部批次」视图切换。

### 2. 六阶段投递看板与完整时间线
- **默认六阶段分组**：内置 `待投递`、`已投递`、`笔试`、`面试中`、`Offer`、`已结束`，支持展开/折叠与点击聚焦单阶段。
- **拖拽推进与防误触**：长按卡片拖至目标阶段弹出进展更新表单，**保存才生效，取消直接回原位**。
- **搜索与多维筛选**：按公司名、岗位名实时跨分组搜索，可叠加招聘类型筛选。
- **时间线与系统日历**：点开卡片即可查看从投递到当前的所有节点、补录或删除历史节点；移动端支持一键将预约的笔面试写入系统日历（自动预填公司、岗位、轮次与时间）。
- **归档与 30 天回收站**：已结束但需保留统计的记录可归档；误删记录进入回收站保留 30 天，到期前随时恢复。

### 3. 每日自动同步的公开岗位目录
- **无后端自动化采集**：通过 GitHub Actions（[.github/workflows/collect-jobs.yml](.github/workflows/collect-jobs.yml)）每日 12:00 与 24:00（UTC+8）运行采集脚本，将近 30 天内更新的公开岗位发布至独立的 `data` 分支。
- **双镜像与本地缓存**：客户端默认按 jsDelivr → GitHub Raw 顺序拉取增量快照并缓存至本地，离线亦可浏览。
- **推荐与细粒度偏好**：支持「推荐 / 全部」切换、城市与类型筛选、岗位收藏、独立招聘公告页，以及字节跳动、腾讯 / 微信、美团、百度、小米、网易等大厂官网与 BOSS 直聘、猎聘、智联招聘、牛客、国家大学生就业平台等快捷入口。

### 4. 求职统计漏斗与数据主权
- **可视化转化漏斗**：按「全部批次」或指定批次统计已投公司、已投岗位、累计投递与获得 Offer，展示 `已投递 → 笔试 → 面试中 → 终面 → Offer` 转化漏斗与关键转化率（`待投递` 不计入已投，归档保留统计，回收站排除）。
- **看板与状态自定义**：支持增删改排看板分组及组内状态（如一面、二面、HR 面），自定义状态可映射至统计分类，改名不影响历史统计口径。
- **JSON 备份 & CSV 迁移**：
  - **JSON 完整备份**：包含投递记录、完整时间线、批次与看板配置、收藏及未过期回收站记录。
  - **CSV 表格导出**：导出当前记录便于 Excel / Numbers 整理，自动转义 `= + - @` 前缀防范公式注入。
  - **导入前校验预览**：先解析并展示**新增项、冲突项与错误行号**，确认后再写入，避免静默覆盖。

### 5. 克制耐看的视觉与交互
- **双浅色主题**：内置 `纯白`、`暖白` 两种浅色外观，搭配低饱和多巴胺语义色与悬浮液态导航栏（`LiquidTabBar`）。
- **细节反馈**：获得 Offer 时触发庆祝彩带动画，支持可开关触感反馈（Haptics），并为支持的各大厂与招聘平台内置品牌图标（自定义公司自动使用默认公司头像，并支持自定义底色）。

## 下载与安装

前往 [**Releases**](https://github.com/AlkaidSTART/offerbird/releases) 页面获取最新构建产物：

- **Android**：下载 `.apk` 安装包直接安装（支持 Android 7.0+）。
- **iOS**：下载 `.ipa` 文件，通过签名工具（如 AltStore / SideStore / Sideloadly）或自建证书安装。
- **桌面 / Web**：支持本地通过 Flutter 编译运行于 macOS 与 Chrome。

## 隐私与安全

- **100% 本地存储**：投递记录、面试笔记、收藏与求职偏好仅保存在设备本地，无账号系统、无遥测埋点、不向任何服务器上传个人数据。
- **不存简历文件**：仅记录投递元信息与备注，降低敏感文件泄露风险。
- **安全外链与备份提示**：岗位外链仅允许 `https` 跳转；导出的 JSON / CSV 为明文个人信息，请妥善保管。

## 本地开发

### 环境要求

- Flutter `3.50.1+`（`stable`）
- Dart SDK `^3.14.0`
- Python `3.12+`（可选，仅在本地调试岗位采集脚本时需要）

### 快速启动

```bash
# 1. 克隆仓库
git clone https://github.com/AlkaidSTART/offerbird.git
cd offerbird

# 2. 安装依赖
flutter pub get

# 3. 运行应用（连接真机、模拟器，或指定 -d macos / -d chrome）
flutter run

# 4. 静态分析与测试
flutter analyze
flutter test
```

### 技术栈

| 模块 | 选型 |
| :--- | :--- |
| 框架与 UI | Flutter、`material_ui`、`flutter_svg`、`flutter_animate`、`animations`、`confetti` |
| 状态与路由 | `flutter_riverpod`、`go_router` |
| 本地持久化 | `shared_preferences` |
| 网络与数据采集 | `dio`（客户端拉取）、Python 3.12 + GitHub Actions（`data` 分支每日构建） |
| 系统集成与迁移 | `add_2_calendar`、`url_launcher`、`csv`、`file_selector`、`share_plus`、`vibration` |

### 目录结构

```text
offerbird/
├── lib/
│   ├── main.dart              # 应用入口、主题与路由配置
│   ├── model.dart             # 投递记录、批次、状态、倒计时数据模型与持久化
│   ├── catalog.dart           # 公开岗位目录拉取、双镜像回退与本地缓存
│   ├── countdown.dart         # 实时面试倒计时卡片与自定义倒计时编辑器
│   ├── discovery.dart         # 岗位详情、求职偏好与招聘公告页
│   ├── settings.dart          # 批次管理、看板自定义等设置页
│   ├── transfer.dart          # JSON 备份恢复与 CSV 导出/校验导入
│   ├── home/                  # 首页框架及四个主标签（概览 / 申请 / 发现 / 我的）
│   ├── pages/                 # 投递详情时间线、编辑页、求职统计漏斗、归档与回收站
│   └── ui/                    # 色彩令牌（palette）、表面容器、通用组件与弹窗
├── assets/                    # 品牌 SVG 图标与装饰资源
├── scripts/collect_jobs.py    # 每日公开岗位采集与清洗脚本
├── docs/                      # 产品文档、技术架构、采集规则与界面截图
├── test/                      # 单元与组件测试
└── .github/workflows/         # 自动构建发布（APK / IPA）与每日岗位采集工作流
```

<details>
<summary><strong>构建 Release 与 CI/CD 配置说明</strong></summary>

```bash
# Android Release APK
flutter build apk --release

# iOS 未签名构建
flutter build ios --release --no-codesign
```

仓库已配置 [.github/workflows/build-release.yml](.github/workflows/build-release.yml)，推送到 `main` 或手动触发时自动构建并发布 GitHub Release：
- **Android 签名 Secrets**：`ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_PASSWORD`、`ANDROID_KEY_ALIAS`
- **iOS 签名 Secrets**（未配置时自动产出未签名 IPA）：`IOS_P12_BASE64`、`IOS_P12_PASSWORD`、`IOS_PROVISION_PROFILE_BASE64`、`IOS_TEAM_ID`，可选 `IOS_EXPORT_METHOD`（默认 `ad-hoc`）

</details>

## 路线图

- [x] 多批次管理、六阶段拖拽看板与完整时间线
- [x] 实时面试倒计时与自定义网申提醒
- [x] 移动端一键写入系统日历
- [x] 每日公开岗位自动采集与增量同步（GitHub Actions + `data` 分支）
- [x] 求职转化漏斗统计、JSON 完整备份与 CSV 安全迁移
- [ ] 更多公开招聘数据源适配器与增量去重优化
- [ ] 本地结构化数据库（SQLite）迁移与大数据量检索优化
- [ ] 桌面端小组件与系统级本地通知提醒

## 参与贡献

欢迎提交 Issue 反馈问题或建议，也欢迎直接提交 Pull Request！

1. Fork 本仓库并创建特性分支（`git checkout -b feat/your-feature`）
2. 完成修改后确保通过本地检查：
   ```bash
   flutter analyze && flutter test
   ```
3. 提交规范的 Commit 并发起 Pull Request

## 相关文档

- [产品需求文档（PRD）](docs/PRD.md)
- [技术架构说明](docs/architecture.md)
- [组件复用清单](docs/components.md)
- [公开岗位采集规则](docs/collection.md)
- [候选招聘来源清单](docs/sources.md)

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
