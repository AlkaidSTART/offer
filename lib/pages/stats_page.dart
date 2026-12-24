import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../glass.dart';
import '../model.dart';
import '../settings.dart';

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

    Widget subMetric(String label, String value, {Color? valueColor}) =>
        Expanded(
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
                            color: offerCount > 0
                                ? p.stageOffer
                                : p.textTertiary,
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
                            builder: (context, value, _) =>
                                LinearProgressIndicator(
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
        final v = await pickBatch(context, ref, batch, includeAll: true);
        if (mounted && v != null) setState(() => batch = v);
      }, icon: Icons.expand_more_rounded),
    );
  }
}
