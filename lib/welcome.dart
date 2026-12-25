import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'discovery.dart';
import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'router.dart';

class Welcome extends ConsumerStatefulWidget {
  final VoidCallback finish;
  const Welcome(this.finish, {super.key});
  @override
  ConsumerState<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<Welcome> {
  late String batch = ref.read(settings)['current'] ?? batches.first;
  late Set<String> selectedTracks = selectedTracksFromSettings(
    ref.read(settings),
  );
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final counts = ref.watch(catalog.select((c) => c.categoryCounts));
    return Surface(
      ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.03),
          heroArt(Icons.work_outline_rounded),
          Text(
            '欢迎使用 OfferBird',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 30,
              letterSpacing: -0.7,
              color: p.textPrimary,
              height: 1.15,
            ),
          ).enter(index: 0, slideY: 0.06),
          const SizedBox(height: 8),
          Text(
            '快速记录投递，按意向方向精准发现最新岗位。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              color: p.textSecondary,
              height: 1.4,
            ),
          ).enter(index: 1, slideY: 0.06),
          const SizedBox(height: 28),
          ListTileTheme(
            data: const ListTileThemeData(minTileHeight: 60),
            child: group([
              setting(Icons.layers_outlined, '选择求职批次', batch, () async {
                final v = await context.pushBatches(batch);
                if (mounted && v != null) setState(() => batch = v);
              }),
              setting(
                Icons.explore_outlined,
                '选择意向方向',
                selectedTracks.isEmpty
                    ? '按需拉取对应岗位'
                    : formatSelectedTracks(selectedTracks),
                () async {
                  final next = await pickJobTracks(
                    context,
                    selectedTracks,
                    counts: counts,
                  );
                  if (mounted && next != null) {
                    setState(() => selectedTracks = next);
                  }
                },
              ),
              setting(
                Icons.tune_rounded,
                '设置求职偏好',
                '选填',
                () => context.pushPreferences(),
              ),
              setting(
                Icons.file_upload_outlined,
                '导入已有记录',
                'JSON / CSV',
                () => context.pushTransfer(),
              ),
            ]),
          ).enter(index: 2, slideY: 0.05),
          primary('开始使用', () async {
            final store = ref.read(settings.notifier);
            await store.put('current', batch);
            if (selectedTracks.isNotEmpty) {
              final existingPrefs = Map<String, dynamic>.from(
                ref.read(settings)['prefs'] ?? const {},
              );
              existingPrefs['tracks'] = selectedTracks.toList();
              await store.put('prefs', existingPrefs);
              unawaited(
                ref.read(catalog.notifier).ensureTracks(selectedTracks),
              );
            }
            await store.put('started', true);
            Haptics.success();
            if (mounted) widget.finish();
          }).popIn(index: 3),
          const SizedBox(height: 16),
          Text(
            '数据仅保存在你的设备中，无需注册账号，开源无广告。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: p.textTertiary),
          ).enter(index: 4),
        ],
      ),
    );
  }
}
