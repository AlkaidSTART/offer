import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass.dart';
import 'haptics.dart';
import 'discovery.dart';
import 'model.dart';
import 'motion.dart';

class Timeline extends ConsumerWidget {
  final Application a;
  const Timeline(this.a, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody('投递详情', [
    identity(
      a.company,
      a.role,
      [a.city, a.batch].where((v) => v.isNotEmpty).join(" · "),
    ),
    gap,
    if (a.events.first['scheduled'] != null)
      group([
        ListTile(
          title: Text(
            a.status,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(a.time),
          leading: const Icon(Icons.event_outlined),
          trailing: pill('添加到系统日历', () async {
            if (kIsWeb) {
              notice(context, '请在 Android 或 iOS 客户端添加日程');
              return;
            }
            final start = DateTime.parse(a.events.first['scheduled']!);
            try {
              await Add2Calendar.addEvent2Cal(
                Event(
                  title: '${a.company} ${a.role} ${a.status}',
                  startDate: start,
                  endDate: start.add(const Duration(hours: 1)),
                ),
              );
              Haptics.success();
            } catch (_) {
              Haptics.error();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('无法打开系统日历，面试记录已保留')),
                );
              }
            }
          }, selected: true),
        ),
      ]),
    section('投递时间线'),
    group([
      for (final (i, e) in a.events.indexed)
        ListTile(
          leading: SizedBox(
            width: 18,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: i == 0 ? 26 : 0,
                  bottom: i == a.events.length - 1 ? 26 : 0,
                  child: const VerticalDivider(
                    color: Color(0xffabceab),
                    thickness: 2,
                  ),
                ),
                CircleAvatar(
                  radius: 7,
                  backgroundColor: const Color(0xff91b681),
                  child: i == 0
                      ? null
                      : const CircleAvatar(
                          radius: 5,
                          backgroundColor: Colors.white,
                        ),
                ),
              ],
            ),
          ),
          title: Text(e['status']!),
          subtitle: Text(
            [e['time']!, e['note']!].where((s) => s.isNotEmpty).join(' · '),
          ),
        ).enterHorizontal(index: i),
    ]),
    gap,
    group([
      setting(
        Icons.description_outlined,
        '岗位快照',
        '',
        () => pushPage(context, SnapshotPage(a)),
      ),
    ]),
    const SizedBox(height: 24),
    PressScale(
      scale: 0.97,
      haptic: true,
      child: FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('更新进度'),
      ),
    ),
    TextButton.icon(
      icon: const Icon(Icons.archive_outlined),
      label: const Text('归档投递'),
      onPressed: () async {
        Haptics.warning();
        await ref.read(board.notifier).save(a.toggleArchive(), a);
        if (context.mounted) Navigator.pop(context, false);
      },
    ),
    TextButton.icon(
      icon: const Icon(Icons.delete_outline),
      label: const Text('移入回收站'),
      onPressed: () async {
        Haptics.warning();
        await ref.read(board.notifier).save(a.recycle(), a);
        if (context.mounted) Navigator.pop(context, false);
      },
    ),
  ]);
}

class EditPage extends ConsumerStatefulWidget {
  final Application? old;
  final Job? job;
  final String? target;
  final String batch;
  const EditPage({
    super.key,
    this.old,
    this.job,
    this.target,
    required this.batch,
  });
  @override
  ConsumerState<EditPage> createState() => _EditState();
}

class _EditState extends ConsumerState<EditPage>
    with SingleTickerProviderStateMixin {
  final form = GlobalKey<FormBuilderState>();
  late final AnimationController shakeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late String stage = widget.target ?? widget.old?.stage ?? '已投递';
  late String batch = widget.batch;
  String result = '待反馈';
  String reason = '主动退出';
  bool busy = false;
  String? chosen;
  late String type = widget.job?.$4 ?? '未设置';
  bool calendar = false;

  @override
  void dispose() {
    shakeCtrl.dispose();
    super.dispose();
  }
  static const icons = {
    'company': Icons.business,
    'role': Icons.work_outline,
    'city': Icons.place_outlined,
    'channel': Icons.send_outlined,
    'link': Icons.link,
    'resume': Icons.description_outlined,
    'note': Icons.edit_note,
    'round': Icons.people_outline,
    'failed': Icons.people_outline,
    '类型': Icons.layers_outlined,
    '求职批次': Icons.calendar_month_outlined,
    '看板分组': Icons.view_kanban_outlined,
    '结果': Icons.check_circle_outline,
    '结束原因': Icons.info_outline,
  };
  Widget field(
    String name,
    String label, {
    String? initial,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    child: FormBuilderTextField(
      name: name,
      initialValue: initial,
      validator: (s) =>
          required && (s ?? '').trim().isEmpty ? '请输入$label' : null,
      decoration: InputDecoration(
        prefixIcon: Icon(icons[name]),
        labelText: required ? '$label *' : label,
        border: InputBorder.none,
      ),
    ),
  );
  Widget select(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> change,
  ) => ListTile(
    leading: Icon(icons[label]),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    trailing: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: Text('$value  ›', overflow: TextOverflow.ellipsis),
    ),
    onTap: () async {
      final s = await choose(context, label, options, value);
      if (mounted && s != null) setState(() => change(s));
    },
  );
  Future<void> submit() async {
    if (busy) return;
    if (!form.currentState!.saveAndValidate()) {
      Haptics.error();
      shakeCtrl.forward(from: 0);
      return;
    }
    setState(() => busy = true);
    final values = form.currentState!.value;
    String read(String key) => (values[key] as String? ?? '').trim();
    final interview = stage == '面试中' || stage == '笔试';
    final scheduled = interview && result == '已安排'
        ? values['time'] as DateTime?
        : null;
    final recorded = values['recorded'] as DateTime? ?? DateTime.now();
    final now = scheduled ?? recorded;
    final date =
        '${now.month}月${now.day}日 ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    final label = interview
        ? '${stage == '笔试' ? '笔试' : read('round')}${result == '已安排' ? '' : result}'
        : stage == '已结束'
        ? (reason == '未通过' ? '${read('failed')}未通过' : reason)
        : chosen ?? stage;
    final entry = event(
      interview && result == '未通过' ? '已结束' : stage,
      label,
      date,
      read('note'),
    );
    if (scheduled != null) entry['scheduled'] = scheduled.toIso8601String();
    entry['category'] = stage == '已结束' && reason == '未通过' ? '面试中' : stage;
    entry['recorded'] = recorded.toIso8601String();
    final custom = statuses(ref.read(settings))
        .where((s) => s['name'] == chosen && s['group'] == stage)
        .firstOrNull;
    if (custom != null) {
      entry['category'] = custom['category'];
      entry['color'] = custom['color'].toString();
    }
    final job = widget.job;
    final description = job == null ? null : briefs[job.$1];
    final item =
        widget.old?.update(entry) ??
        Application(
          read('company'),
          read('role'),
          read('city'),
          batch,
          [entry],
          info: {
            'date': recorded.toLocal().toString().substring(0, 10),
            'type': type,
            'channel': read('channel'),
            'resume': read('resume'),
            'link': read('link'),
            if (description != null) ...{
              'duties': description.$1,
              'requirements': description.$2,
            },
          },
        );
    try {
      await ref.read(board.notifier).save(item, widget.old);
      if (calendar && scheduled != null && !kIsWeb) {
        try {
          await Add2Calendar.addEvent2Cal(
            Event(
              title: '${item.company} ${item.role} ${item.status}',
              startDate: scheduled,
              endDate: scheduled.add(const Duration(hours: 1)),
            ),
          );
        } catch (_) {
          if (mounted) notice(context, '记录已保存，无法打开日历');
        }
      }
      if (mounted) Navigator.pop(context, item);
    } catch (_) {
      Haptics.error();
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('保存失败，请重试')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final opts = ref.watch(settings);
    final names = statuses(opts)
        .where((s) => s['off'] != true && s['group'] == stage)
        .map((s) => s['name'] as String)
        .toList();
    final old = widget.old;
    final job = widget.job;
    final recorded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FormBuilderDateTimePicker(
        name: 'recorded',
        initialValue: DateTime.now(),
        locale: const Locale('zh', 'CN'),
        inputType: old == null ? InputType.date : InputType.both,
        decoration: InputDecoration(
          labelText: old == null ? '投递日期' : '记录时间',
          prefixIcon: const Icon(Icons.today),
          border: InputBorder.none,
        ),
      ),
    );
    return FormBuilder(
      key: form,
      child: PageBody(old == null ? '新增投递' : '更新进度', [
        if (old == null) ...[
          section('基本信息'),
          group([
                field('company', '公司名称', initial: job?.$1, required: true),
                field('role', '岗位名称', initial: job?.$2),
                field('city', '城市', initial: job?.$3),
                select('类型', type, ['校招', '实习', '社招', '未设置'], (s) => type = s),
              ])
              .animate(controller: shakeCtrl, autoPlay: false)
              .shakeX(hz: 5, amount: 7, duration: 320.ms),
          section('投递信息'),
          group([
            select('求职批次', batch, batchNames(opts), (s) => batch = s),
            recorded,
            field('channel', '投递渠道', initial: job == null ? '' : '发现页示例'),
            field('link', '岗位链接', initial: job == null ? '' : sources[job.$1]),
            field('resume', '简历版本'),
          ]),
        ] else
          identity(old.company, old.role, old.city),
        section('投递进展'),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: group([
            select('看板分组', stage, groupNames(opts), (s) {
              stage = s;
              chosen = null;
            }),
            if (old != null) recorded,
            if (names.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final name in names)
                      ChoiceChip(
                        label: Text(name),
                        selected: chosen == name,
                        onSelected: (v) {
                          Haptics.tap();
                          setState(() => chosen = v ? name : null);
                          if (stage == '面试中' && v) {
                            form.currentState?.fields['round']?.didChange(name);
                          }
                        },
                      ),
                  ],
                ),
              ),
            if (stage == '面试中')
              field(
                'round',
                '面试轮次',
                required: true,
                initial: old?.stage == '面试中'
                    ? old!.status.replaceAll(RegExp('待反馈|已安排|通过'), '')
                    : '一面',
              ),
            if (stage == '面试中' || stage == '笔试') ...[
              select('结果', result, [
                '已安排',
                '待反馈',
                '通过',
                '未通过',
              ], (s) => result = s),
              if (result == '已安排')
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FormBuilderDateTimePicker(
                    name: 'time',
                    locale: const Locale('zh', 'CN'),
                    decoration: const InputDecoration(
                      labelText: '预约时间',
                      suffixIcon: Icon(Icons.calendar_month),
                      border: InputBorder.none,
                    ),
                    validator: (v) => v == null ? '请选择预约时间' : null,
                  ),
                ),
            ],
            if (!kIsWeb &&
                result == '已安排' &&
                (stage == '面试中' || stage == '笔试'))
              SwitchListTile.adaptive(
                title: const Text('添加到系统日历'),
                value: calendar,
                onChanged: (v) {
                  Haptics.tap();
                  setState(() => calendar = v);
                },
              ),
            if (stage == '已结束') ...[
              select(
                '结束原因',
                reason,
                ['未通过', '主动退出', '岗位关闭'],
                (s) => reason = s,
              ),
              if (reason == '未通过')
                field(
                  'failed',
                  '面试轮次',
                  required: true,
                  initial: old?.stage == '面试中'
                      ? old!.status.replaceAll(RegExp('待反馈|已安排|通过'), '')
                      : '一面',
                ),
            ],
            field('note', '备注'),
          ]),
        ),
        const SizedBox(height: 24),
        if (old != null)
          PressScale(
            scale: 0.97,
            haptic: !busy,
            child: FilledButton(
              onPressed: busy ? null : submit,
              child: const Text('保存进展'),
            ),
          ),
      ], action: old == null ? pill('保存', submit, selected: true) : null),
    );
  }
}

class Stats extends ConsumerStatefulWidget {
  final String initial;
  const Stats(this.initial, {super.key});
  @override
  ConsumerState<Stats> createState() => _StatsState();
}

class _StatsState extends ConsumerState<Stats> {
  late String batch = widget.initial;
  @override
  Widget build(BuildContext context) {
    final applied = ref
        .watch(board)
        .where(
          (a) =>
              a.visible &&
              (batch == '全部批次' || batch == a.batch) &&
              a.events.any((e) => e['stage'] != '待投递'),
        )
        .toList();
    int count(String name) => name == '已投递'
        ? applied.length
        : applied
              .where(
                (a) => a.events.any(
                  (e) => name == '终面'
                      ? e['status']!.contains('终面')
                      : (e['category'] ?? e['stage']) == name,
                ),
              )
              .length;
    String rate(String name) => applied.isEmpty
        ? '暂无数据'
        : '${(100 * count(name) / applied.length).toStringAsFixed(1)}%';
    final days = <int>[];
    for (final a in applied) {
      final start = DateTime.tryParse(
        a.events.lastWhere(
              (e) => e['stage'] == '已投递',
              orElse: () => {},
            )['recorded'] ??
            '',
      );
      final response = DateTime.tryParse(
        a.events.lastWhere(
              (e) =>
                  ['笔试', '面试中', 'Offer'].contains(e['category'] ?? e['stage']),
              orElse: () => {},
            )['recorded'] ??
            '',
      );
      if (start != null && response != null && !response.isBefore(start)) {
        days.add(response.difference(start).inHours);
      }
    }
    return PageBody(
      '求职统计',
      [
        Glass(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                for (final (i, (icon, value)) in [
                  (
                    Icons.business,
                    '${applied.map((a) => a.company).toSet().length} 家公司',
                  ),
                  (Icons.layers_outlined, '${applied.length} 次投递'),
                  (
                    Icons.workspace_premium_outlined,
                    "${count('Offer')} 个 Offer",
                  ),
                ].indexed)
                  Expanded(
                    child: Column(
                      children: [
                        Icon(icon, color: const Color(0xff438d76), size: 32),
                        const SizedBox(height: 8),
                        Text(
                          value,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ).popIn(index: i),
                  ),
              ],
            ),
          ),
        ),
        section('阶段分布'),
        group([
          for (final s in ['已投递', '笔试', '面试中', '终面', 'Offer'])
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SizedBox(width: 62, child: Text(s)),
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: applied.isEmpty ? 0 : count(s) / applied.length,
                      ),
                      duration: const Duration(milliseconds: 620),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 13,
                        borderRadius: BorderRadius.circular(10),
                        color: const Color(0xff86d9bc),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text('${count(s)}', textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
        ]),
        section('关键指标'),
        group([
          setting(Icons.event_available, '面试邀请率', rate('面试中'), null),
          setting(
            Icons.workspace_premium_outlined,
            'Offer 获取率',
            rate('Offer'),
            null,
          ),
          setting(
            Icons.schedule,
            '平均反馈时间',
            days.isEmpty
                ? '暂无数据'
                : '${(days.reduce((a, b) => a + b) / days.length / 24).toStringAsFixed(1)} 天',
            null,
          ),
        ]),
      ],
      action: pill(batch, () async {
        final v = await choose(context, '求职批次', [
          '全部批次',
          ...batchNames(ref.read(settings)),
        ], batch);
        if (mounted && v != null) setState(() => batch = v);
      }, icon: Icons.expand_more),
    );
  }
}

class ArchivePage extends ConsumerStatefulWidget {
  final bool trash;
  const ArchivePage({this.trash = false, super.key});
  @override
  ConsumerState<ArchivePage> createState() => _ArchiveState();
}

class _ArchiveState extends ConsumerState<ArchivePage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final trash = widget.trash;
    final rows = ref
        .watch(board)
        .where(
          (a) =>
              (trash
                  ? !a.visible && a.remaining > 0
                  : a.visible && a.archived) &&
              (a.company + a.role).toLowerCase().contains(q),
        );
    return PageBody(trash ? '回收站' : '已归档投递', [
      if (!trash)
        findBox('搜索公司或岗位', (v) => setState(() => q = v.toLowerCase().trim())),
      if (rows.isEmpty) ...[
        heroArt(trash ? Icons.delete_outline : Icons.archive_outlined),
        Center(child: Text(trash ? '回收站为空' : '暂无归档记录')),
      ],
      for (final batch in rows.map((a) => a.batch).toSet()) ...[
        section(batch),
        group([
          for (final a in rows.where((a) => a.batch == batch))
            ListTile(
              leading: Logo(a.company),
              title: Text(a.company),
              subtitle: Text(
                "${a.role} · ${trash ? '剩余 ${a.remaining} 天' : a.status}",
              ),
              trailing: pill(
                trash ? '恢复' : '取消归档',
                () {
                  Haptics.success();
                  ref
                      .read(board.notifier)
                      .save(trash ? a.recycle() : a.toggleArchive(), a);
                },
                selected: true,
              ),
            ),
        ]),
      ],
    ], subtitle: trash ? '30 天后永久删除，可在到期前恢复。' : '已归档记录仍计入统计。');
  }
}
