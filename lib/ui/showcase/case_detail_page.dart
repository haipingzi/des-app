import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/showcase_item.dart';
import '../../providers/auth_providers.dart';
import '../../providers/business_providers.dart';
import '../../providers/repository_providers.dart';
import '../../services/board_stats.dart';
import '../../services/showcase_preset_loader.dart';
import '../common/client_picker_dialog.dart';
import '../common/project_status_chip.dart';

class CaseDetailPage extends ConsumerWidget {
  const CaseDetailPage({super.key, required this.showcaseId});

  final String showcaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showcaseAsync = ref.watch(showcaseListProvider);

    return showcaseAsync.when(
      data: (items) {
        ShowcaseItem? item;
        for (final candidate in items) {
          if (candidate.id == showcaseId) {
            item = candidate;
            break;
          }
        }

        if (item == null) {
          return const Scaffold(body: Center(child: Text('案例不存在')));
        }

        final showcase = item;
        final presetCabinets = ShowcasePresetLoader.cabinetsFromSnapshot(showcase.modelSnapshot);
        final presetLabel = ShowcasePresetLoader.describeSnapshot(showcase.modelSnapshot);
        final engine = ref.watch(quotationEngineProvider);
        final estimatedTotal = presetCabinets.isNotEmpty
            ? engine.calculateSync(presetCabinets).total
            : null;

        return Scaffold(
          appBar: AppBar(title: Text(showcase.title)),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: showcase.thumbnailUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              showcase.thumbnailUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.view_in_ar,
                                size: 80,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : const Icon(Icons.view_in_ar, size: 80, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                Text(showcase.description ?? '', style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text('${showcase.style} · ${showcase.roomType} · ${showcase.areaRange ?? ''}'),
                if (showcase.referencePrice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '参考总价 ¥${showcase.referencePrice!.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                    ),
                  )
                else if (estimatedTotal != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '预估报价 ¥${estimatedTotal.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                    ),
                  ),
                if (presetCabinets.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('预置柜体', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(presetLabel, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Text(
                    BoardStats.summarizeProject(presetCabinets),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  ...presetCabinets.map(
                    (cabinet) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text(cabinet.type.label),
                        subtitle: Text(
                          '${cabinet.dimensions.width.toInt()}×'
                          '${cabinet.dimensions.height.toInt()}×'
                          '${cabinet.dimensions.depth.toInt()} mm',
                        ),
                        dense: true,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _createTask(context, ref, showcase),
                    icon: const Icon(Icons.add_task),
                    label: Text(
                      presetCabinets.isNotEmpty ? '创建方案并进入设计' : '创建上门量尺任务',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }

  Future<void> _createTask(BuildContext context, WidgetRef ref, ShowcaseItem showcase) async {
    final client = await showClientPickerDialog(context, ref);
    if (client == null) return;

    final userId = ref.read(authUserIdProvider);
    final now = DateTime.now();
    final presetCabinets = ShowcasePresetLoader.cabinetsFromSnapshot(showcase.modelSnapshot);

    final project = DesignProject(
      id: '',
      clientId: client.id,
      title: '${showcase.title} · ${client.name}',
      type: DesignType.inStore,
      status: presetCabinets.isNotEmpty ? ProjectStatus.designed : ProjectStatus.draft,
      cabinets: presetCabinets,
      createdBy: userId,
      createdAt: now,
      updatedAt: now,
    );

    final saved = await ref.read(projectListProvider.notifier).save(project);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            presetCabinets.isNotEmpty
                ? '已为 ${client.name} 创建方案（含 ${presetCabinets.length} 个预置柜体）'
                : '已为 ${client.name} 创建量尺任务',
          ),
        ),
      );
      ref.read(currentProjectIdProvider.notifier).state = saved.id;
      context.push('/design/${saved.id}');
    }
  }
}
