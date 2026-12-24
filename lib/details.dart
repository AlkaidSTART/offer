import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'discovery.dart';
import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

class Timeline extends ConsumerStatefulWidget {
  final Application a;
  const Timeline(this.a, {super.key});
  @override
  ConsumerState<Timeline> createState() => _TimelineState();
}

class _TimelineState extends ConsumerState<Timeline> {
  late Application current = widget.a;

  Future<void> editBasics() async {
    final updated = await pushPage<Application>(
      context,
      BasicInfoEditPage(current),
    );
    if (!mounted || updated == null) return;
    setState(() => current = updated);
    notice(context, '已更新基本信息');
  }

  Future<void> editCompanyColor() async {
    final opts = ref.read(settings);
    final currentColor = companyColorFor(current.company, opts).toARGB32();
    final picked = await pickCompanyColor(
      context,
      current.company,
      currentColor,
    );
    if (picked == null) return;
    final colors = Map<String, dynamic>.from(opts['companyColors'] ?? {});
    colors[current.company] = picked;
    await ref.read(settings.notifier).put('companyColors', colors);
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final a = current;
    final latestScheduled = a.scheduledAt;

    return PageBody('投递详情', [
      identity(
        a.company,
        a.role,
        [a.city, a.batch, a.jobType].where((v) => v.isNotEmpty).join(' · '),
        onAvatarTap: editCompanyColor,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '编辑基本信息',
              icon: Icon(Icons.edit_outlined, color: p.textSecondary, size: 21),
              onPressed: () {
                Haptics.tick();
                editBasics();
              },
            ),
          ],
        ),
      ),
      if (latestScheduled != null) ...[
        gap,
        Glass(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3.5, color: p.stageInterview),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          color: p.stageInterview,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                a.status,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${formatRelativeTime(latestScheduled)} · 改期请手动更新系统日历',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        pill(
                          '加日历',
                          () async {
                            if (kIsWeb) {
                              notice(context, '请在 Android 或 iOS 客户端添加日程');
                              return;
                            }
                            try {
                              await Add2Calendar.addEvent2Cal(
                                Event(
                                  title: '${a.company} ${a.role} ${a.status}',
                                  startDate: latestScheduled,
                                  endDate: latestScheduled.add(
                                    const Duration(hours: 1),
                                  ),
                                ),
                              );
                              Haptics.success();
                            } catch (_) {
                              Haptics.error();
                              if (context.mounted) {
                                notice(context, '无法打开系统日历，面试记录已保留');
                              }
                            }
                          },
                          selected: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      section(
        '投递时间线',
        dotColor: stageColorOf(p, a.stage),
        trailing: MiniTag('${a.events.length} 条节点'),
      ),
      group([
        for (final (i, e) in a.events.indexed)
          Builder(
            builder: (context) {
              final nodeStage = e['stage'] ?? a.stage;
              final nodeColor = statusColorFromIndex(
                p,
                int.tryParse(e['color'] ?? ''),
                nodeStage,
              );
              final note = (e['note'] ?? '').trim();
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == 0 ? nodeColor : p.cardTop,
                              border: Border.all(
                                color: nodeColor,
                                width: i == 0 ? 2 : 2.2,
                              ),
                            ),
                          ),
                          if (i != a.events.length - 1)
                            Container(
                              width: 2,
                              height: note.isNotEmpty ? 46 : 26,
                              margin: const EdgeInsets.only(top: 4),
                              color: nodeColor.withValues(alpha: 0.30),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                e['status'] ?? '',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: i == 0 ? p.textPrimary : p.textSecondary,
                                ),
                              ),
                              if (i == 0) MiniTag('当前', fg: nodeColor, bg: nodeColor.withValues(alpha: 0.12)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            e['time'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textTertiary,
                            ),
                          ),
                          if (note.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: p.track,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                note,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (a.events.length > 1)
                      IconButton(
                        tooltip: '删除此节点',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: p.textTertiary,
                        ),
                        onPressed: () async {
                          final ok = await confirmDialog(
                            context,
                            title: '删除时间线节点',
                            message: '确定删除「${e['status']}」这条记录吗？',
                            confirmLabel: '删除',
                            destructive: true,
                          );
                          if (!ok || !mounted) return;
                          final next = a.removeEventAt(i);
                          await ref.read(board.notifier).save(next, a);
                          setState(() => current = next);
                          Haptics.warning();
                        },
                      ),
                  ],
                ),
              ).enterHorizontal(index: i);
            },
          ),
      ]),
      gap,
      group([
        setting(
          Icons.description_outlined,
          '岗位快照',
          (a.info['link'] ?? '').isNotEmpty ? '含原链接' : '',
          () => pushPage(context, SnapshotPage(a)),
        ),
        setting(
          Icons.edit_note_rounded,
          '编辑基本信息',
          '',
          editBasics,
        ),
      ]),
      const SizedBox(height: 22),
      PressScale(
        scale: 0.97,
        haptic: true,
        child: FilledButton.icon(
          icon: const Icon(Icons.update_rounded, size: 20),
          onPressed: () => Navigator.pop(context, ('edit', a)),
          label: const Text('更新进度'),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.archive_outlined, size: 18),
              label: const Text('归档投递'),
              onPressed: () async {
                Haptics.warning();
                final archived = a.toggleArchive();
                await ref.read(board.notifier).save(archived, a);
                if (context.mounted) Navigator.pop(context, ('archived', archived));
              },
            ),
          ),
          Expanded(
            child: OutlinedButton.icon(
              icon: Icon(Icons.delete_outline, size: 18, color: p.danger),
              label: Text('移入回收站', style: TextStyle(color: p.danger)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.danger.withValues(alpha: 0.35)),
              ),
              onPressed: () async {
                Haptics.warning();
                final trashed = a.recycle();
                await ref.read(board.notifier).save(trashed, a);
                if (context.mounted) Navigator.pop(context, ('trashed', trashed));
              },
            ),
          ),
        ],
      ),
    ]);
  }
}

class BasicInfoEditPage extends ConsumerStatefulWidget {
  final Application a;
  const BasicInfoEditPage(this.a, {super.key});
  @override
  ConsumerState<BasicInfoEditPage> createState() => _BasicInfoEditState();
}

class _BasicInfoEditState extends ConsumerState<BasicInfoEditPage> {
  final form = GlobalKey<FormBuilderState>();
  late String batch = widget.a.batch;
  late String type = widget.a.info['type'] ?? '未设置';
  bool busy = false;

  Widget field(
    String name,
    String label,
    IconData icon, {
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
        prefixIcon: Icon(icon),
        labelText: required ? '$label *' : label,
        border: InputBorder.none,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final opts = ref.watch(settings);
    final info = widget.a.info;
    return FormBuilder(
      key: form,
      child: PageBody('编辑基本信息', [
        group([
          field('company', '公司名称', Icons.business, initial: widget.a.company, required: true),
          field('role', '岗位名称', Icons.work_outline, initial: widget.a.role),
          field('city', '城市', Icons.place_outlined, initial: widget.a.city),
          ListTile(
            leading: const Icon(Icons.layers_outlined),
            title: const Text('类型', style: TextStyle(fontWeight: FontWeight.w600)),
            trailing: Text('$type  ›'),
            onTap: () async {
              final s = await choose(
                context,
                '类型',
                ['校招', '实习', '社招', '未设置'],
                type,
              );
              if (mounted && s != null) setState(() => type = s);
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined),
            title: const Text('求职批次', style: TextStyle(fontWeight: FontWeight.w600)),
            trailing: Text('$batch  ›'),
            onTap: () async {
              final s = await choose(context, '求职批次', batchNames(opts), batch);
              if (mounted && s != null) setState(() => batch = s);
            },
          ),
        ]),
        gap,
        group([
          field('channel', '投递渠道', Icons.send_outlined, initial: info['channel']),
          field('link', '岗位链接', Icons.link, initial: info['link']),
          field('resume', '简历版本', Icons.description_outlined, initial: info['resume']),
        ]),
        primary('保存修改', busy ? null : () async {
          if (!form.currentState!.saveAndValidate()) {
            Haptics.error();
            return;
          }
          setState(() => busy = true);
          final v = form.currentState!.value;
          String read(String k) => (v[k] as String? ?? '').trim();
          final nextInfo = {
            ...info,
            'type': type,
            'channel': read('channel'),
            'link': read('link'),
            'resume': read('resume'),
          };
          final updated = widget.a.editBasics(
            company: read('company'),
            role: read('role'),
            city: read('city'),
            batch: batch,
            info: nextInfo,
          );
          await ref.read(board.notifier).save(updated, widget.a);
          Haptics.success();
          if (context.mounted) Navigator.pop(context, updated);
        }),
      ]),
    );
  }
}

class EditPage extends ConsumerStatefulWidget {
  final Application? old;
  final Job? job;
  final String? target;
  final String? presetCompany;
  final String? presetLink;
  final String batch;
  const EditPage({
    super.key,
    this.old,
    this.job,
    this.target,
    this.presetCompany,
    this.presetLink,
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
  late String batch = widget.old?.batch ?? widget.batch;
  String result = '待反馈';
  String reason = '主动退出';
  bool busy = false;
  String? chosen;
  int? companyColor;
  late final ValueNotifier<String> liveCompany = ValueNotifier(
    widget.old?.company ?? widget.job?.$1 ?? widget.presetCompany ?? '',
  );
  late String type =
      widget.old?.info['type'] ?? widget.job?.$4 ?? '未设置';
  bool calendar = false;

  @override
  void dispose() {
    liveCompany.dispose();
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
    ValueChanged<String?>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    child: FormBuilderTextField(
      name: name,
      initialValue: initial,
      onChanged: onChanged,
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
      constraints: const BoxConstraints(maxWidth: 130),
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
    final old = widget.old;
    final description = job == null ? null : briefs[job.$1];
    final nextCompany = read('company');
    final nextRole = read('role');
    final nextCity = read('city');
    final nextInfo = {
      ...?old?.info,
      if (old == null) 'date': recorded.toLocal().toString().substring(0, 10),
      'type': type,
      'channel': read('channel'),
      'resume': read('resume'),
      'link': read('link'),
      if (description != null) ...{
        'duties': description.$1,
        'requirements': description.$2,
      },
    };
    final defaultRound = old?.stage == '面试中'
        ? old!.status.replaceAll(RegExp('待反馈|已安排|通过'), '')
        : '一面';
    final progressChanged =
        old == null ||
        widget.target != null ||
        stage != old.stage ||
        chosen != null ||
        result != '待反馈' ||
        reason != '主动退出' ||
        read('note').isNotEmpty ||
        scheduled != null ||
        (stage == '面试中' && read('round') != defaultRound);
    final item = old == null
        ? Application(
            nextCompany,
            nextRole,
            nextCity,
            batch,
            [entry],
            info: nextInfo,
          )
        : (progressChanged
                  ? old.update(entry)
                  : old)
              .editBasics(
                company: nextCompany,
                role: nextRole,
                city: nextCity,
                batch: batch,
                info: nextInfo,
              );
    try {
      await ref.read(board.notifier).save(item, widget.old);
      if (companyColor != null && item.company.isNotEmpty) {
        final opts = ref.read(settings);
        final colors = Map<String, dynamic>.from(opts['companyColors'] ?? {});
        colors[item.company] = companyColor;
        await ref.read(settings.notifier).put('companyColors', colors);
      }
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
        notice(context, '保存失败，请重试');
      }
    }
  }

  List<(String, DateTime)> quickTimes() {
    final now = DateTime.now();
    DateTime at(int addDays, int hour) =>
        DateTime(now.year, now.month, now.day + addDays, hour, 0);
    final daysToMon = (DateTime.monday - now.weekday + 7) % 7;
    return [
      ('明天 10:00', at(1, 10)),
      ('明天 14:00', at(1, 14)),
      ('后天 10:00', at(2, 10)),
      ('下周一 14:00', at(daysToMon == 0 ? 7 : daysToMon, 14)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final opts = ref.watch(settings);
    final names = statuses(opts)
        .where((s) => s['off'] != true && s['group'] == stage)
        .map((s) => s['name'] as String)
        .toList();
    final old = widget.old;
    final job = widget.job;
    final initialCompany = old?.company ?? job?.$1 ?? widget.presetCompany;
    final initialRole = old?.role ?? job?.$2;
    final initialCity = old?.city ?? job?.$3;
    final initialChannel = old?.info['channel'];
    final initialResume = old?.info['resume'];
    final initialLink =
        old?.info['link'] ??
        widget.presetLink ??
        (job == null ? '' : sources[job.$1]);
    final currentCompany = liveCompany.value;
    final effectiveCompanyColor = companyColor != null
        ? Color(companyColor!)
        : companyColorFor(currentCompany, opts);

    Future<void> chooseCompanyColor() async {
      final name = liveCompany.value;
      final picked = await pickCompanyColor(
        context,
        name,
        (companyColor != null
                ? Color(companyColor!)
                : companyColorFor(name, opts))
            .toARGB32(),
      );
      if (picked != null && mounted) {
        setState(() => companyColor = picked);
        if (old != null && name.isNotEmpty) {
          final colors = Map<String, dynamic>.from(opts['companyColors'] ?? {});
          colors[name] = picked;
          await ref.read(settings.notifier).put('companyColors', colors);
        }
      }
    }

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

    final defaultRound = old?.stage == '面试中'
        ? old!.status.replaceAll(RegExp('待反馈|已安排|通过'), '')
        : '一面';

    final basicsSection = <Widget>[
      section('基本信息', dotColor: p.stageApplied),
      if (old == null)
        ValueListenableBuilder<String>(
          valueListenable: liveCompany,
          builder: (context, companyText, _) {
            final trimmed = companyText.trim();
            final duplicateCount = trimmed.isEmpty
                ? 0
                : ref
                      .watch(board)
                      .where(
                        (a) =>
                            a.visible &&
                            a.company.toLowerCase() == trimmed.toLowerCase(),
                      )
                      .length;
            if (duplicateCount == 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: p.warningSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: p.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '已有 $duplicateCount 条「$trimmed」的记录，可继续新建',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      group([
            field(
              'company',
              '公司名称',
              initial: initialCompany,
              required: true,
              onChanged: (v) => liveCompany.value = v ?? '',
            ),
            field('role', '岗位名称', initial: initialRole),
            field('city', '城市', initial: initialCity),
            select(
              '类型',
              type,
              ['校招', '实习', '社招', '未设置'],
              (s) => type = s,
            ),
            ValueListenableBuilder<String>(
              valueListenable: liveCompany,
              builder: (context, companyText, _) => ListTile(
                leading: Logo(
                  companyText,
                  size: 38,
                  colorOverride: companyColor != null
                      ? Color(companyColor!)
                      : null,
                ),
                title: const Text(
                  '公司颜色',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '点击自定义头像底色',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                trailing: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: effectiveCompanyColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border, width: 1),
                  ),
                ),
                onTap: chooseCompanyColor,
              ),
            ),
          ])
          .animate(controller: shakeCtrl, autoPlay: false)
          .shakeX(hz: 5, amount: 7, duration: 320.ms),
      section('投递信息', dotColor: p.stageEnded),
      group([
        select('求职批次', batch, batchNames(opts), (s) => batch = s),
        if (old == null) recorded,
        field('channel', '投递渠道', initial: initialChannel),
        field('link', '岗位链接', initial: initialLink),
        field('resume', '简历版本', initial: initialResume),
      ]),
    ];

    final progressSection = <Widget>[
      section('投递进展', dotColor: stageColorOf(p, stage)),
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
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final name in names)
                    ChoiceChip(
                      label: Text(name),
                      selected: chosen == name,
                      onSelected: (v) {
                        Haptics.tap();
                        setState(() => chosen = v ? name : null);
                        if (stage == '面试中' && v) {
                          form.currentState?.fields['round']?.didChange(
                            name,
                          );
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
              initial: defaultRound,
            ),
          if (stage == '面试中' || stage == '笔试') ...[
            select(
              '结果',
              result,
              ['已安排', '待反馈', '通过', '未通过'],
              (s) => result = s,
            ),
            if (result == '已安排') ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FormBuilderDateTimePicker(
                  name: 'time',
                  locale: const Locale('zh', 'CN'),
                  decoration: const InputDecoration(
                    labelText: '预约时间',
                    prefixIcon: Icon(Icons.calendar_month),
                    border: InputBorder.none,
                  ),
                  validator: (v) => v == null ? '请选择预约时间' : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (label, dt) in quickTimes())
                      ActionChip(
                        label: Text(
                          label,
                          style: const TextStyle(fontSize: 12),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Haptics.tick();
                          form.currentState?.fields['time']?.didChange(dt);
                        },
                      ),
                  ],
                ),
              ),
            ],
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
                initial: defaultRound,
              ),
          ],
          field('note', '备注'),
        ]),
      ),
    ];

    return FormBuilder(
      key: form,
      child: PageBody(
        old == null ? '新增投递' : '编辑投递',
        [
          if (old == null) ...[
            ...basicsSection,
            ...progressSection,
          ] else ...[
            ...progressSection,
            ...basicsSection,
          ],
          primary(old == null ? '保存' : '保存进展', busy ? null : submit),
        ],
        action: old == null ? pill('保存', submit, selected: true) : null,
      ),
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
    final p = paletteOf(context);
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

    final companyCount = applied.map((a) => a.company).toSet().length;
    final roleCount = applied
        .map(
          (a) => a.role.trim().isEmpty
              ? '${a.company}#${a.hashCode}'
              : '${a.company}|${a.role.trim()}',
        )
        .toSet()
        .length;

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
              (e) => ['笔试', '面试中', 'Offer'].contains(
                e['category'] ?? e['stage'],
              ),
              orElse: () => {},
            )['recorded'] ??
            '',
      );
      if (start != null && response != null && !response.isBefore(start)) {
        days.add(response.difference(start).inHours);
      }
    }

    final offerCount = count('Offer');
    final interviewCount = count('面试中');

    Widget subMetric(String label, String value, {Color? valueColor}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: valueColor ?? p.textPrimary,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );

    final funnelStages = [
      ('已投递', p.textPrimary.withValues(alpha: 0.72)),
      ('笔试', p.stageWritten),
      ('面试中', p.accent),
      ('终面', p.accentInk),
      ('Offer', p.stageOffer),
    ];

    return PageBody(
      '求职统计',
      [
        Glass(
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '累计投递',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${applied.length}',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.2,
                              color: p.textPrimary,
                              height: 1.05,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '获得 Offer',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$offerCount',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                            color: offerCount > 0 ? p.stageOffer : p.textTertiary,
                            height: 1.05,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, thickness: 0.8, color: p.divider),
                ),
                Row(
                  children: [
                    subMetric('已投公司', '$companyCount'),
                    subMetric('已投岗位', '$roleCount'),
                    subMetric(
                      '面试转化',
                      applied.isEmpty
                          ? '—'
                          : '${(100 * interviewCount / applied.length).round()}%',
                      valueColor: interviewCount > 0 ? p.accent : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (applied.isEmpty) ...[
          heroArt(Icons.bar_chart_rounded),
          Center(
            child: Text(
              '还没有已投递的数据',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              '记下投递进展后，这里会自动生成漏斗转化统计',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          ),
        ] else ...[
          section('阶段转化漏斗', dotColor: p.accent),
          group([
            for (final (s, color) in funnelStages)
              Builder(
                builder: (context) {
                  final c = count(s);
                  final ratio = applied.isEmpty ? 0.0 : c / applied.length;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 52,
                          child: Text(
                            s,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 13.5,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: ratio),
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) => LinearProgressIndicator(
                              value: value,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                              color: color,
                              backgroundColor: p.track,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 62,
                          child: Text(
                            '$c · ${(ratio * 100).round()}%',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ]),
          section('关键指标', dotColor: p.stageOffer),
          group([
            setting(Icons.edit_note_rounded, '笔试进入率', rate('笔试'), null),
            setting(Icons.event_available_rounded, '面试邀请率', rate('面试中'), null),
            setting(Icons.flag_outlined, '终面进入率', rate('终面'), null),
            setting(
              Icons.workspace_premium_outlined,
              'Offer 获取率',
              rate('Offer'),
              null,
            ),
            setting(
              Icons.schedule_rounded,
              '平均反馈时间',
              days.isEmpty
                  ? '暂无数据'
                  : '${(days.reduce((a, b) => a + b) / days.length / 24).toStringAsFixed(1)} 天',
              null,
            ),
          ]),
        ],
      ],
      subtitle: '待投递不计入统计 · 归档仍保留',
      action: pill(batch, () async {
        final v = await choose(context, '求职批次', [
          '全部批次',
          ...batchNames(ref.read(settings)),
        ], batch);
        if (mounted && v != null) setState(() => batch = v);
      }, icon: Icons.expand_more_rounded),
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
    final p = paletteOf(context);
    final trash = widget.trash;
    final rows = ref
        .watch(board)
        .where(
          (a) =>
              (trash
                  ? !a.visible && a.remaining > 0
                  : a.visible && a.archived) &&
              (a.company + a.role).toLowerCase().contains(q),
        )
        .toList();
    return PageBody(
      trash ? '回收站' : '已归档投递',
      [
        if (!trash)
          findBox(
            '搜索公司或岗位',
            (v) => setState(() => q = v.toLowerCase().trim()),
          ),
        if (rows.isEmpty) ...[
          heroArt(trash ? Icons.delete_outline : Icons.archive_outlined),
          Center(
            child: Text(
              trash ? '回收站为空' : '暂无归档记录',
              style: TextStyle(color: p.textSecondary, fontSize: 15),
            ),
          ),
        ],
        for (final batch in rows.map((a) => a.batch).toSet()) ...[
          section(batch, dotColor: trash ? p.danger : p.stageEnded),
          group([
            for (final a in rows.where((a) => a.batch == batch))
              ListTile(
                leading: Logo(a.company),
                title: Text(
                  a.company,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  "${a.role} · ${trash ? '剩余 ${a.remaining} 天' : a.status}",
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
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
      ],
      subtitle: trash ? '30 天后永久删除，可在到期前恢复。' : '已归档记录仍计入统计。',
      action: trash && rows.isNotEmpty
          ? pill('清空', () async {
              final ok = await confirmDialog(
                context,
                title: '清空回收站',
                message: '将永久删除回收站中的 ${rows.length} 条记录，且无法恢复。',
                confirmLabel: '永久删除',
                destructive: true,
              );
              if (!ok || !mounted) return;
              final keep = ref.read(board).where((a) => a.visible).toList();
              await ref.read(board.notifier).replace(keep);
              Haptics.warning();
            })
          : null,
    );
  }
}
