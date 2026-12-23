import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'settings.dart';
import 'discovery.dart';
import 'transfer.dart';

class Welcome extends ConsumerStatefulWidget {
  final VoidCallback finish;
  const Welcome(this.finish, {super.key});
  @override
  ConsumerState<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<Welcome> {
  late String batch = ref.read(settings)['current'] ?? batches.first;
  @override
  Widget build(BuildContext context) => Surface(
    ListView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 36),
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height * .055),
        heroArt(Icons.work_outline),
        gap,
        const Text(
          '欢迎使用 Offer',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 34),
        ).enter(index: 1, slideY: 0.1),
        gap,
        const Text(
          '记录投递，跟进面试，发现新机会。',
          textAlign: TextAlign.center,
        ).enter(index: 2, slideY: 0.1),
        const SizedBox(height: 34),
        ListTileTheme(
          data: const ListTileThemeData(minTileHeight: 70),
          child: group([
            setting(Icons.layers_outlined, '创建求职批次', batch, () async {
              final v = await pushPage<String>(context, BatchesPage(batch));
              if (mounted && v != null) setState(() => batch = v);
            }),
            setting(
              Icons.tune,
              '设置求职偏好',
              '选填',
              () => pushPage(context, const PreferencesPage()),
            ),
            setting(
              Icons.file_upload_outlined,
              '导入已有记录',
              '',
              () => pushPage(context, const TransferPage()),
            ),
          ]),
        ).enter(index: 3, slideY: 0.08),
        const SizedBox(height: 28),
        const Text(
          '本地保存，无需注册。',
          textAlign: TextAlign.center,
        ).enter(index: 4),
        primary('开始使用', () async {
          final store = ref.read(settings.notifier);
          await store.put('current', batch);
          await store.put('started', true);
          Haptics.success();
          if (mounted) widget.finish();
        }).popIn(index: 4),
      ],
    ),
  );
}
