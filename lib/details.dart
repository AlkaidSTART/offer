import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass.dart';
import 'model.dart';

Future<String?> input(
  BuildContext c,
  String title,
  String initial,
  String hint,
) {
  var value = initial;
  return showDialog<String>(
    context: c,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('取消')),
        TextButton(
          onPressed: () => Navigator.pop(c, value.trim()),
          child: const Text('保存'),
        ),
      ],
    ),
  );
}

class PageBody extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const PageBody(this.title, this.children, {super.key});
  @override
  Widget build(BuildContext context) => Surface(
    ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
      children: [back(), heading(title), ...children],
    ),
  );
}

Widget identity(String name, String role, String city) => group([
  ListTile(
    leading: Logo(name),
    title: Text(
      name,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
    subtitle: Text([role, city].where((s) => s.isNotEmpty).join(' · ')),
  ),
]);

class Timeline extends ConsumerWidget {
  final Application a;
  const Timeline(this.a, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody('投递详情', [
    identity(a.company, a.role, a.city),
    if (!kIsWeb && a.events.first['scheduled'] != null)
      ListTile(
        leading: const Icon(Icons.event_outlined),
        title: Text(a.time),
        trailing: pill('添加到系统日历', () async {
          final start = DateTime.parse(a.events.first['scheduled']!);
          try {
            await Add2Calendar.addEvent2Cal(
              Event(
                title: '${a.company} ${a.role} ${a.status}',
                startDate: start,
                endDate: start.add(const Duration(hours: 1)),
              ),
            );
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('无法打开系统日历，面试记录已保留')));
            }
          }
        }),
      ),
    section('投递时间线'),
    group([
      for (final e in a.events)
        ListTile(
          leading: const Icon(Icons.circle, size: 13, color: green),
          title: Text(e['status']!),
          subtitle: Text(
            [e['time']!, e['note']!].where((s) => s.isNotEmpty).join(' · '),
          ),
        ),
    ]),
    const SizedBox(height: 24),
    FilledButton(
      onPressed: () => Navigator.pop(context, true),
      child: const Text('更新进度'),
    ),
    TextButton.icon(
      icon: const Icon(Icons.archive_outlined),
      label: const Text('归档投递'),
      onPressed: () async {
        await ref.read(board.notifier).save(a.toggleArchive(), a);
        if (context.mounted) Navigator.pop(context, false);
      },
    ),
  ]);
}

class JobPage extends StatelessWidget {
  final Job j;
  const JobPage(this.j, {super.key});
  @override
  Widget build(BuildContext context) => PageBody('岗位详情', [
    identity(j.$1, j.$2, j.$3),
    section('基本信息'),
    group([
      ListTile(title: const Text('招聘类型'), trailing: Text(j.$4)),
      const ListTile(title: Text('数据来源'), subtitle: Text('示例岗位，仅用于预览，未连接招聘官网')),
    ]),
    const SizedBox(height: 28),
    FilledButton(
      onPressed: () => Navigator.pop(context, '待投递'),
      child: const Text('加入待投递'),
    ),
    TextButton(
      onPressed: () => Navigator.pop(context, '已投递'),
      child: const Text('记录已投递'),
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

class _EditState extends ConsumerState<EditPage> {
  final form = GlobalKey<FormBuilderState>();
  late String stage = widget.target ?? widget.old?.stage ?? '已投递';
  late String batch = widget.batch;
  String result = '待反馈';
  String reason = '主动退出';
  bool busy = false;
  Widget field(
    String name,
    String label, {
    String? initial,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: FormBuilderTextField(
      name: name,
      initialValue: initial,
      validator: (s) =>
          required && (s ?? '').trim().isEmpty ? '请输入$label' : null,
      decoration: InputDecoration(labelText: label, border: InputBorder.none),
    ),
  );
  Widget select(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> change,
  ) => ListTile(
    title: Text(label),
    trailing: Text('$value  ›'),
    onTap: () async {
      final s = await choose(context, label, options, value);
      if (mounted && s != null) setState(() => change(s));
    },
  );
  Future<void> submit() async {
    if (busy || !form.currentState!.saveAndValidate()) return;
    setState(() => busy = true);
    final values = form.currentState!.value;
    String read(String key) => (values[key] as String? ?? '').trim();
    final interview = stage == '面试中' || stage == '笔试';
    final scheduled = interview && result == '已安排'
        ? values['time'] as DateTime?
        : null;
    final now = scheduled ?? DateTime.now();
    final date =
        '${now.month}月${now.day}日 ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    final label = interview
        ? '${stage == '笔试' ? '笔试' : read('round')}${result == '已安排' ? '' : result}'
        : stage == '已结束'
        ? (reason == '未通过' ? '${read('failed')}未通过' : reason)
        : stage;
    final entry = event(
      interview && result == '未通过' ? '已结束' : stage,
      label,
      date,
      read('note'),
    );
    if (scheduled != null) entry['scheduled'] = scheduled.toIso8601String();
    entry['category'] = stage == '已结束' && reason == '未通过' ? '面试中' : stage;
    final item =
        widget.old?.update(entry) ??
        Application(read('company'), read('role'), read('city'), batch, [
          entry,
        ]);
    try {
      await ref.read(board.notifier).save(item, widget.old);
      if (mounted) Navigator.pop(context, item);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('保存失败，请重试')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final old = widget.old;
    final job = widget.job;
    return FormBuilder(
      key: form,
      child: PageBody(old == null ? '新增投递' : '更新进度', [
        if (old == null)
          group([
            field('company', '公司名称', initial: job?.$1, required: true),
            field('role', '岗位名称', initial: job?.$2),
            field('city', '城市', initial: job?.$3),
            select('求职批次', batch, batches, (s) => batch = s),
          ])
        else
          identity(old.company, old.role, old.city),
        section('投递进展'),
        group([
          select('看板分组', stage, stages, (s) => stage = s),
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
          if (stage == '已结束') ...[
            select('结束原因', reason, ['未通过', '主动退出', '岗位关闭'], (s) => reason = s),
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
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : submit,
          child: Text(old == null ? '保存' : '保存进展'),
        ),
      ]),
    );
  }
}

class Stats extends StatelessWidget {
  final List<Application> list;
  const Stats(this.list, {super.key});
  @override
  Widget build(BuildContext context) {
    final applied = list
        .where((a) => a.events.any((e) => e['stage'] != '待投递'))
        .toList();
    int count(String s) => s == '已投递'
        ? applied.length
        : applied
              .where(
                (a) => a.events.any(
                  (e) =>
                      (e['category'] ?? e['stage']) == s ||
                      e['status']!.startsWith(s),
                ),
              )
              .length;
    String rate(String stage) => applied.isEmpty
        ? '暂无数据'
        : '${(count(stage) * 100 / applied.length).toStringAsFixed(1)}%';
    return PageBody('求职统计', [
      group([
        ListTile(
          title: const Text('已投公司'),
          trailing: Text('${applied.map((a) => a.company).toSet().length} 家'),
        ),
        ListTile(title: const Text('面试邀请率'), trailing: Text(rate('面试中'))),
        ListTile(title: const Text('Offer 获取率'), trailing: Text(rate('Offer'))),
      ]),
      section('阶段分布'),
      group([
        for (final s in ['已投递', '笔试', '面试中', 'Offer'])
          ListTile(
            title: Text(s),
            subtitle: LinearProgressIndicator(
              value: applied.isEmpty ? 0 : count(s) / applied.length,
              color: green,
            ),
            trailing: Text('${count(s)}'),
          ),
      ]),
    ]);
  }
}

class ArchivePage extends ConsumerWidget {
  const ArchivePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archived = ref.watch(board).where((a) => a.archived);
    return PageBody('已归档投递', [
      const Text('已归档记录仍计入统计。'),
      if (archived.isEmpty)
        const Center(
          child: Padding(padding: EdgeInsets.all(40), child: Text('暂无归档记录')),
        ),
      for (final batch in archived.map((a) => a.batch).toSet()) ...[
        section(batch),
        group([
          for (final a in archived.where((a) => a.batch == batch))
            ListTile(
              leading: Logo(a.company),
              title: Text(a.company),
              subtitle: Text('${a.role} · ${a.status}'),
              trailing: pill(
                '取消归档',
                () => ref.read(board.notifier).save(a.toggleArchive(), a),
                selected: true,
              ),
            ),
        ]),
      ],
    ]);
  }
}
