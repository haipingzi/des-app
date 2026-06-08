import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/enums.dart';
import '../../providers/business_providers.dart';

class TaskBoardPage extends ConsumerWidget {
  const TaskBoardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectListProvider);

    return projectsAsync.when(
      data: (projects) {
        if (projects.isEmpty) {
          return const Center(child: Text('暂无待处理任务'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: projects.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final project = projects[index];
            return Card(
              child: ListTile(
                leading: Icon(
                  project.type == DesignType.inStore ? Icons.storefront : Icons.design_services,
                ),
                title: Text(project.title ?? '未命名方案'),
                subtitle: Text(project.status.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  ref.read(currentProjectIdProvider.notifier).state = project.id;
                  context.push('/design/${project.id}');
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }
}
