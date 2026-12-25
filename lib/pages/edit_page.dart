import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog.dart';
import '../discovery.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../notification_sheet.dart';
import '../notifications.dart';
import '../settings.dart';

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
  late String selectedIcon = widget.old?.info['icon'] ?? '';
  late final ValueNotifier<String> liveCompany = ValueNotifier(
    widget.old?.company ?? widget.job?.$1 ?? widget.presetCompany ?? '',
  );
  late final ValueNotifier<String> liveChannel = ValueNotifier(
    _resolveInitialChannel(),
  );
  late String type = widget.old?.info['type'] ?? widget.job?.$4 ?? '未设置';
  bool calendar = false;

  String _resolveInitialChannel() {
    final existing = widget.old?.info['channel'];
    if (existing != null && existing.isNotEmpty) return existing;
    final job = widget.job;
    if (job != null) {
      final detail = ref.read(catalog).detailFor(job);
      if (detail != null && detail.platform.isNotEmpty) return detail.platform;
    }
    final preset = widget.presetCompany;
    if (preset != null && sources.containsKey(preset)) return '$preset官网';
    return '';
  }

  @override
  void initState() {
    super.initState();
    if (widget.old == null && widget.target == '面试中') {
      result = '已安排';
    }
  }

  @override
  void dispose() {
    liveCompany.dispose();
    liveChannel.dispose();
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
    final detail = job == null ? null : ref.read(catalog).detailFor(job);
    final description = job == null ? null : briefs[job.$1];
    final duties = (detail?.duties.isNotEmpty ?? false)
        ? detail!.duties
        : (description?.$1 ?? '');
    final requirements = (detail?.requirements.isNotEmpty ?? false)
        ? detail!.requirements
        : (description?.$2 ?? '');
    final nextCompany = read('company');
    final nextRole = read('role');
    final nextCity = read('city');
    final formLink = read('link');
    final effectiveLink = formLink.isNotEmpty
        ? formLink
        : (detail?.url ?? '');
    final formChannel = read('channel');
    final effectiveChannel = formChannel.isNotEmpty
        ? formChannel
        : (detail?.platform ?? '');
    final nextInfo = {
      ...?old?.info,
      if (old == null) 'date': recorded.toLocal().toString().substring(0, 10),
      'type': type,
      'channel': effectiveChannel,
      if (selectedIcon.isNotEmpty) 'icon': selectedIcon,
      'resume': read('resume'),
      'link': effectiveLink,
      if (detail != null && detail.salary.isNotEmpty) 'salary': detail.salary,
      if (duties.isNotEmpty) 'duties': duties,
      if (requirements.isNotEmpty) 'requirements': requirements,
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
        : (progressChanged ? old.update(entry) : old).editBasics(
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
    final initialChannel = _resolveInitialChannel();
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
              builder: (context, companyText, _) =>
                  ValueListenableBuilder<String>(
                    valueListenable: liveChannel,
                    builder: (context, channelText, _) {
                      final effectiveSource =
                          selectedIcon == defaultLogoIconKey
                          ? ''
                          : (selectedIcon.isNotEmpty
                                ? selectedIcon
                                : channelText);
                      final channelBrand = resolveBrandName(channelText);
                      final iconLabel = selectedIcon == defaultLogoIconKey
                          ? '默认图标'
                          : selectedIcon.isNotEmpty
                          ? selectedIcon
                          : (channelBrand != null
                                ? '跟随渠道（$channelBrand）'
                                : '默认图标');
                      final activeIconKey = selectedIcon.isNotEmpty
                          ? selectedIcon
                          : (channelBrand ?? defaultLogoIconKey);
                      return Column(
                        children: [
                          ListTile(
                            leading: Logo(
                              companyText,
                              source: effectiveSource,
                              size: 38,
                              colorOverride: companyColor != null
                                  ? Color(companyColor!)
                                  : null,
                            ),
                            title: const Text(
                              '岗位图标',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              iconLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                            trailing: Text(
                              '选择  ›',
                              style: TextStyle(color: p.textSecondary),
                            ),
                            onTap: () async {
                              final picked = await pickBrandIcon(
                                context,
                                companyName: companyText,
                                currentIcon: activeIconKey,
                                previewColor: effectiveCompanyColor,
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  selectedIcon = picked;
                                  if (picked != defaultLogoIconKey) {
                                    companyColor = null;
                                  }
                                });
                              }
                            },
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.palette_outlined,
                              color: p.textSecondary,
                            ),
                            title: const Text(
                              '默认头像底色',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '使用默认图标时生效',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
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
                        ],
                      );
                    },
                  ),
            ),
          ])
          .animate(controller: shakeCtrl, autoPlay: false)
          .shakeX(hz: 5, amount: 7, duration: 320.ms),
      section('投递信息', dotColor: p.dopamineBlue),
      group([
        ListTile(
          leading: Icon(icons['求职批次']),
          title: const Text(
            '求职批次',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text('$batch  ›', overflow: TextOverflow.ellipsis),
          ),
          onTap: () async {
            final s = await pickBatch(context, ref, batch);
            if (mounted && s != null) setState(() => batch = s);
          },
        ),
        if (old == null) recorded,
        field(
          'channel',
          '投递渠道',
          initial: initialChannel.isEmpty ? null : initialChannel,
          onChanged: (v) => liveChannel.value = v ?? '',
        ),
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
              (stage == '面试中' || stage == '笔试')) ...[
            SwitchListTile.adaptive(
              title: const Text('添加到系统日历'),
              value: calendar,
              onChanged: (v) {
                Haptics.tap();
                setState(() => calendar = v);
              },
            ),
            ListTile(
              leading: Icon(
                pushEnabledOf(opts)
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_outlined,
                color: pushEnabledOf(opts) ? p.accent : p.textSecondary,
              ),
              title: const Text(
                '本地推送提醒',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                pushEnabledOf(opts)
                    ? '保存后自动按「${formatLeadMinutesSummary(pushLeadMinutesOf(opts))}」提醒'
                    : '未开启，点此配置笔面试提醒',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              trailing: Text(
                pushEnabledOf(opts) ? '已开启  ›' : '去开启  ›',
                style: TextStyle(color: p.textSecondary),
              ),
              onTap: () => showNotificationSettingsSheet(context),
            ),
          ],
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
