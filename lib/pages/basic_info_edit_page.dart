import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../settings.dart';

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
  late String selectedIcon = widget.a.info['icon'] ?? '';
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
    final info = widget.a.info;
    final p = paletteOf(context);
    final channelText = info['channel'] ?? '';
    final effectiveSource = selectedIcon == defaultLogoIconKey
        ? ''
        : (selectedIcon.isNotEmpty ? selectedIcon : channelText);
    final channelBrand = resolveBrandName(channelText);
    final iconLabel = selectedIcon == defaultLogoIconKey
        ? '默认图标'
        : selectedIcon.isNotEmpty
        ? selectedIcon
        : (channelBrand != null ? '跟随渠道（$channelBrand）' : '默认图标');
    final activeIconKey = selectedIcon.isNotEmpty
        ? selectedIcon
        : (channelBrand ?? defaultLogoIconKey);
    return FormBuilder(
      key: form,
      child: PageBody('编辑基本信息', [
        group([
          field(
            'company',
            '公司名称',
            Icons.business,
            initial: widget.a.company,
            required: true,
          ),
          field('role', '岗位名称', Icons.work_outline, initial: widget.a.role),
          field('city', '城市', Icons.place_outlined, initial: widget.a.city),
          ListTile(
            leading: const Icon(Icons.layers_outlined),
            title: const Text(
              '类型',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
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
            title: const Text(
              '求职批次',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: Text('$batch  ›'),
            onTap: () async {
              final s = await pickBatch(context, ref, batch);
              if (mounted && s != null) setState(() => batch = s);
            },
          ),
          ListTile(
            leading: Logo(widget.a.company, source: effectiveSource, size: 36),
            title: const Text(
              '岗位图标',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              iconLabel,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
            trailing: Text('选择  ›', style: TextStyle(color: p.textSecondary)),
            onTap: () async {
              final picked = await pickBrandIcon(
                context,
                companyName: widget.a.company,
                currentIcon: activeIconKey,
              );
              if (picked != null && mounted) {
                setState(() => selectedIcon = picked);
              }
            },
          ),
        ]),
        gap,
        group([
          field(
            'channel',
            '投递渠道',
            Icons.send_outlined,
            initial: info['channel'],
          ),
          field('link', '岗位链接', Icons.link, initial: info['link']),
          field(
            'resume',
            '简历版本',
            Icons.description_outlined,
            initial: info['resume'],
          ),
        ]),
        primary(
          '保存修改',
          busy
              ? null
              : () async {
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
                    if (selectedIcon.isNotEmpty) 'icon': selectedIcon,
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
                },
        ),
      ]),
    );
  }
}
