# OfferBird 组件复用清单

对应[原型总览](../原型/index.html)和[技术架构](architecture.md)。选型原则为官方组件优先、成熟插件补充、业务层组合。先查本表再新增控件。只在现有实现缺少明确能力时记录原因、替代方案和验证结果。页面直接使用标准控件，仅对重复的样式、语义或跨平台差异做薄封装。

## 页面与组件

| 原型 | 优先复用 | 项目负责 |
| --- | --- | --- |
| 三个主页面 | [material_ui](https://pub.dev/packages/material_ui) 的 Scaffold、NavigationBar、SearchBar、FilterChip、Badge 和 [cupertino_ui](https://pub.dev/packages/cupertino_ui) 的 CupertinoIcons、CupertinoSwitch、弹出菜单。GoRouter StatefulShellRoute.indexedStack | 统一主题、选中态、独立导航栈。直接引用 cupertino_ui 时将其声明为直接依赖 |
| 进度、看板与状态、编辑状态 | ExpansionTile、ReorderableListView、LongPressDraggable、DragTarget、showModalBottomSheet、ChoiceChip | 列内排序复用列表，跨组拖放调用进展表单，保存后才提交。提供点按替代操作 |
| 新增投递、更新进度、求职偏好、求职批次 | [flutter_form_builder](https://pub.dev/packages/flutter_form_builder)、[form_builder_validators](https://pub.dev/packages/form_builder_validators)、CupertinoDatePicker、系统日期时间选择器 | 字段联动、同岗重复提示、时间校验。普通搜索和单字段编辑直接用 TextField |
| 投递详情、岗位快照 | ListTile、ListView.separated、Divider、CircleAvatar、[add_2_calendar](https://pub.dev/packages/add_2_calendar) | 按时间排列节点，主题装饰连接线。将面试信息交给系统编辑器，取消或无法打开时仍保存进度 |
| 发现、岗位详情、招聘公告、我的收藏 | ListTile、IconButton、RefreshIndicator、[url_launcher](https://pub.dev/packages/url_launcher)、flutter_svg | 校验 HTTPS 链接、标记已投、快照与收藏。品牌标识用本地 SVG，其他公司用稳定色块 |
| 已归档投递、回收站 | 标准按钮、AlertDialog、SnackBar。确需多项侧滑操作时选 [flutter_slidable](https://pub.dev/packages/flutter_slidable) | 保留可见恢复入口，不让滑动手势和看板拖放冲突 |
| 数据导入与导出、导入预览 | [file_selector](https://pub.dev/packages/file_selector) 选择文件、[share_plus](https://pub.dev/packages/share_plus) 通过系统分享或保存、[csv](https://pub.dev/packages/csv) 解析和编码、Dart json | 管理临时文件、字段映射、冲突确认、版本校验、事务恢复。分享面板关闭不等于成功备份 |
| 求职统计 | LinearProgressIndicator、ListTile、Semantics | 阶段次数除以已投次数，零分母显示暂无数据。需要多序列趋势图时再评估 [fl_chart](https://pub.dev/packages/fl_chart) |
| 首次使用、空状态 | SafeArea、FilledButton、OutlinedButton、SVG 插图 | 复用首页布局，接入已有表单入口 |

## 液态玻璃与视觉一致性

- 用 ThemeData、CupertinoThemeData、ThemeExtension 集中配置颜色、文字和圆角。薄荷绿 #C8F1E7 搭配深青灰 #205650。标准按钮、输入框和列表优先走组件主题，不复制控件源码。
- 全应用共享一个玻璃容器。组合 ClipRRect、BackdropFilter.grouped、BackdropGroup 和 DecoratedBox，在导航与分组外层使用。重叠区域独立处理，长列表行内不用逐项模糊。低性能机型及减少透明度场景切换实色。
- 基础方案表现磨砂、透光和高光，无法精确复现光学折射。[liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer) 的 1.0 开发线依赖预览期 GPU 能力，先限定在独立样例中评估，不默认用于生产。无需自写 shader。
- 验证浅色、深色、大字体、读屏、低端 Android 与 iOS 真机滚动。对搜索栏、表单、底栏、分组卡片做组件测试与视觉回归。拖动取消不写库，打开外链失败能返回，分享取消不显示成功。

## 接入顺序与验证边界

保留 pubspec.lock 已锁定的 material_ui 1.14.0 和间接依赖 cupertino_ui 1.1.8。表单、日历和文件库随对应功能接入。备选库不预装。升级前核查各库许可证、发布维护情况、最低系统与工具链要求，并在双端 CI 编译和真机验证。

本次依赖检查命令仅解析候选组合，不修改依赖文件。通过解析不代表插件已完成平台配置或生产验收。

```sh
flutter pub add --dry-run flutter_form_builder form_builder_validators flutter_slidable file_selector share_plus csv url_launcher add_2_calendar flutter_svg go_router flutter_riverpod drift dio
```
