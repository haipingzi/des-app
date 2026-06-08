import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/client.dart';
import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../providers/auth_providers.dart';
import '../../providers/business_providers.dart';
import '../common/project_status_chip.dart';
import '../common/quotation_history_preview.dart';

class ClientDetailPage extends ConsumerWidget {
  const ClientDetailPage({super.key, required this.clientId});

  final String clientId;

  Future<void> _createProject(BuildContext context, WidgetRef ref, String clientName) async {
    final now = DateTime.now();
    final project = await ref.read(projectListProvider.notifier).save(
          DesignProject(
            id: '',
            clientId: clientId,
            title: '上门设计 · $clientName',
            type: DesignType.onSite,
            status: ProjectStatus.draft,
            createdBy: ref.read(authUserIdProvider),
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (context.mounted) {
      ref.read(currentProjectIdProvider.notifier).state = project.id;
      context.push('/design/${project.id}');
    }
  }

  Future<void> _deleteClient(BuildContext context, WidgetRef ref, Client client) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除客户'),
        content: Text('确定删除客户「${client.name}」？关联方案不会被自动删除。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await ref.read(clientListProvider.notifier).delete(client.id);
    if (context.mounted) context.pop();
  }

  Future<void> _deleteProject(BuildContext context, WidgetRef ref, String projectId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除方案'),
        content: const Text('确定删除此设计方案？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(projectListProvider.notifier).delete(projectId);
  }

  Future<void> _duplicateProject(
    BuildContext context,
    WidgetRef ref,
    DesignProject project,
  ) async {
    final copy = await ref.read(projectListProvider.notifier).duplicate(project);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制方案')),
    );
    ref.read(currentProjectIdProvider.notifier).state = copy.id;
    context.push('/design/${copy.id}');
  }

  void _showProjectMenu(BuildContext context, WidgetRef ref, DesignProject project) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('打开设计'),
              onTap: () {
                Navigator.pop(context);
                ref.read(currentProjectIdProvider.notifier).state = project.id;
                context.push('/design/${project.id}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('复制方案'),
              onTap: () {
                Navigator.pop(context);
                _duplicateProject(context, ref, project);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              title: Text('删除', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () {
                Navigator.pop(context);
                _deleteProject(context, ref, project.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientAsync = ref.watch(clientListProvider);
    final projectsAsync = ref.watch(projectListProvider);

    return clientAsync.when(
      data: (clients) {
        Client? client;
        for (final c in clients) {
          if (c.id == clientId) {
            client = c;
            break;
          }
        }
        if (client == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('客户详情')),
            body: const Center(child: Text('客户不存在')),
          );
        }

        final c = client;

        final projects = projectsAsync.valueOrNull
                ?.where((p) => p.clientId == clientId)
                .toList() ??
            [];

        return Scaffold(
          appBar: AppBar(
            title: Text(c.name),
            actions: [
              IconButton(
                tooltip: '编辑',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/clients/$clientId/edit'),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') _deleteClient(context, ref, c);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('删除客户', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _createProject(context, ref, c.name),
            icon: const Icon(Icons.add),
            label: const Text('新建方案'),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await ref.read(clientListProvider.notifier).refresh();
              await ref.read(projectListProvider.notifier).refresh();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (c.phone != null) ...[
                          _InfoRow(icon: Icons.phone, text: c.phone!),
                          const SizedBox(height: 8),
                        ],
                        if (c.address != null) ...[
                          _InfoRow(icon: Icons.location_on_outlined, text: c.address!),
                          const SizedBox(height: 8),
                        ],
                        if (c.notes != null && c.notes!.isNotEmpty)
                          _InfoRow(icon: Icons.notes, text: c.notes!),
                        if (c.phone == null &&
                            c.address == null &&
                            (c.notes == null || c.notes!.isEmpty))
                          Text('暂无联系方式', style: Theme.of(context).textTheme.bodyMedium),
                        if (!c.isSynced) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(Icons.cloud_off, size: 16, color: Colors.orange.shade700),
                              const SizedBox(width: 4),
                              Text(
                                '未同步',
                                style: TextStyle(color: Colors.orange.shade700, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('设计方案 (${projects.length})', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (projects.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        '暂无方案，点击右下角新建',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                    ),
                  )
                else
                  ...projects.map(
                    (project) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(project.title ?? '未命名方案'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${project.cabinets.length} 柜体 · ${project.type == DesignType.inStore ? '到店' : '上门'}'),
                            if (project.latestQuotedTotal != null)
                              Text(
                                '最近报价 ¥${project.latestQuotedTotal!.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.secondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            if (project.quotationHistory.length > 1)
                              QuotationHistoryPreview(history: project.quotationHistory),
                            const SizedBox(height: 4),
                            ProjectStatusChip(status: project.status, dense: true),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.more_vert),
                          onPressed: () => _showProjectMenu(context, ref, project),
                        ),
                        onTap: () {
                          ref.read(currentProjectIdProvider.notifier).state = project.id;
                          context.push('/design/${project.id}');
                        },
                        onLongPress: () => _showProjectMenu(context, ref, project),
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('客户详情')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('客户详情')),
        body: Center(child: Text('加载失败: $e')),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
