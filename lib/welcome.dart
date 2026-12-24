import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'discovery.dart';
import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'settings.dart';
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
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Surface(
      ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.04),
          heroArt(Icons.work_outline_rounded),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4.5),
              decoration: BoxDecoration(
                color: p.track,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border, width: 0.7),
              ),
              child: Text(
                '本地优先 · 开源 · 无广告',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: p.textSecondary,
                ),
              ),
            ),
          ).enter(index: 0, slideY: 0.08),
          const SizedBox(height: 12),
          Text(
            '欢迎使用 Offer',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 32,
              letterSpacing: -0.6,
              color: p.textPrimary,
            ),
          ).enter(index: 1, slideY: 0.1),
          const SizedBox(height: 8),
          Text(
            '快速记录投递，清晰跟进每一轮面试与安排。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: p.textSecondary),
          ).enter(index: 2, slideY: 0.1),
          const SizedBox(height: 28),
          ListTileTheme(
            data: const ListTileThemeData(minTileHeight: 64),
            child: group([
              setting(Icons.layers_outlined, '选择求职批次', batch, () async {
                final v = await pushPage<String>(context, BatchesPage(batch));
                if (mounted && v != null) setState(() => batch = v);
              }),
              setting(
                Icons.tune_rounded,
                '设置求职偏好',
                '选填',
                () => pushPage(context, const PreferencesPage()),
              ),
              setting(
                Icons.file_upload_outlined,
                '导入已有记录',
                'JSON / CSV',
                () => pushPage(context, const TransferPage()),
              ),
            ]),
          ).enter(index: 3, slideY: 0.08),
          const SizedBox(height: 20),
          Text(
            '数据仅保存在你的设备中，无需注册账号。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: p.textTertiary),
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
}
