import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../glass.dart';
import '../haptics.dart';
import '../model.dart';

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
    final batchList = rows.map((a) => a.batch).toSet().toList();
    return SliverPageBody(
      trash ? '回收站' : '已归档投递',
      [
        if (!trash)
          SliverToBoxAdapter(
            child: findBox(
              '搜索公司或岗位',
              (v) => setState(() => q = v.toLowerCase().trim()),
            ),
          ),
        if (rows.isEmpty)
          SliverToBoxAdapter(
            child: Column(
              children: [
                heroArt(trash ? Icons.delete_outline : Icons.archive_outlined),
                Center(
                  child: Text(
                    trash ? '回收站为空' : '暂无归档记录',
                    style: TextStyle(color: p.textSecondary, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        for (final batch in batchList) ...[
          SliverToBoxAdapter(
            child: section(batch, dotColor: trash ? p.danger : p.stageEnded),
          ),
          () {
            final batchRows = rows
                .where((a) => a.batch == batch)
                .toList(growable: false);
            return virtualGlassSliver(
              context: context,
              itemCount: batchRows.length,
              prototypeItem: ListTile(
                leading: const Logo('公司'),
                title: Text(
                  '公司名称',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '岗位 · 状态',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
                trailing: pill(trash ? '恢复' : '取消归档', () {}, selected: true),
              ),
              itemBuilder: (context, index) {
                final a = batchRows[index];
                return ListTile(
                  leading: Logo(a.company, source: logoSourceFor(a)),
                  title: Text(
                    a.company,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    "${a.role} · ${trash ? '剩余 ${a.remaining} 天' : a.status}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                );
              },
            );
          }(),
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
