import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/showcase_item.dart';
import '../../providers/business_providers.dart';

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
                    child: const Icon(Icons.view_in_ar, size: 80, color: Colors.grey),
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
                  ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _createTask(context, ref, showcase.title),
                    icon: const Icon(Icons.add_task),
                    label: const Text('创建上门量尺任务'),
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

  Future<void> _createTask(BuildContext context, WidgetRef ref, String title) async {
    final userId = ref.read(authUserIdProvider);
    final now = DateTime.now();

    final project = DesignProject(
      id: '',
      clientId: '',
      title: title,
      type: DesignType.inStore,
      status: ProjectStatus.draft,
      createdBy: userId,
      createdAt: now,
      updatedAt: now,
    );

    final saved = await ref.read(projectListProvider.notifier).save(project);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('量尺任务已创建')),
      );
      context.go('/tasks');
      ref.read(currentProjectIdProvider.notifier).state = saved.id;
    }
  }
}
