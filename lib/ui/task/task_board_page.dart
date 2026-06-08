import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../providers/auth_providers.dart';
import '../../providers/business_providers.dart';
import '../common/client_picker_dialog.dart';
import '../common/project_status_chip.dart';

class TaskBoardPage extends ConsumerStatefulWidget {
  const TaskBoardPage({super.key});

  @override
  ConsumerState<TaskBoardPage> createState() => _TaskBoardPageState();
}

class _TaskBoardPageState extends ConsumerState<TaskBoardPage> {
  ProjectStatus? _filter;
  String _searchQuery = '';

  Future<void> _createOnSiteTask() async {
    final client = await showClientPickerDialog(context, ref);
    if (client == null || !mounted) return;

    final now = DateTime.now();
    final project = await ref.read(projectListProvider.notifier).save(
          DesignProject(
            id: '',
            clientId: client.id,
            title: '上门设计 · ${client.name}',
            type: DesignType.onSite,
            status: ProjectStatus.draft,
            createdBy: ref.read(authUserIdProvider),
            createdAt: now,
            updatedAt: now,
          ),
        );

    if (mounted) context.push('/design/${project.id}');
  }

  Future<void> _duplicateProject(DesignProject project) async {
    final copy = await ref.read(projectListProvider.notifier).duplicate(project);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制方案')),
    );
    context.push('/design/${copy.id}');
  }

  Future<void> _changeStatus(DesignProject project) async {
    final status = await showModalBottomSheet<ProjectStatus>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('更改状态', style: Theme.of(context).textTheme.titleMedium),
            ),
            ...ProjectStatus.values.map(
              (s) => ListTile(
                leading: ProjectStatusChip(status: s, dense: true),
                title: Text(s.label),
                trailing: project.status == s ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, s),
              ),
            ),
          ],
        ),
      ),
    );
    if (status == null || status == project.status) return;
    await ref.read(projectListProvider.notifier).updateStatus(project.id, status);
  }

  void _showProjectMenu(DesignProject project) {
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
                _duplicateProject(project);
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('更改状态'),
              onTap: () {
                Navigator.pop(context);
                _changeStatus(project);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              title: Text('删除', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () {
                Navigator.pop(context);
                _deleteProject(project.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteProject(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除任务'),
        content: const Text('确定删除此设计方案？删除后将同步到云端。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(projectListProvider.notifier).delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectListProvider);
    final clientsAsync = ref.watch(clientListProvider);

    final clientNameById = <String, String>{
      for (final c in clientsAsync.valueOrNull ?? []) c.id: c.name,
    };

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createOnSiteTask,
        icon: const Icon(Icons.add),
        label: const Text('新建上门任务'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(projectListProvider.notifier).refresh(),
        child: projectsAsync.when(
          data: (projects) {
            final filtered = (_filter == null
                    ? projects
                    : projects.where((p) => p.status == _filter))
                .where((p) {
              if (_searchQuery.isEmpty) return true;
              final q = _searchQuery.toLowerCase();
              final title = (p.title ?? '').toLowerCase();
              final clientName = (clientNameById[p.clientId] ?? '').toLowerCase();
              return title.contains(q) || clientName.contains(q);
            }).toList();

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: '搜索方案或客户…',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('全部'),
                          selected: _filter == null,
                          onSelected: (_) => setState(() => _filter = null),
                        ),
                        ...ProjectStatus.values.map(
                          (s) => FilterChip(
                            label: Text(s.label),
                            selected: _filter == s,
                            onSelected: (_) => setState(() => _filter = s),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  const SliverFillRemaining(
                    child: Center(child: Text('暂无待处理任务')),
                  )
                else
                  SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final project = filtered[index];
                      return Padding(
                        padding: EdgeInsets.fromLTRB(16, index == 0 ? 16 : 0, 16, 0),
                        child: Dismissible(
                          key: ValueKey(project.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 24),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.delete_outline),
                          ),
                          confirmDismiss: (_) async {
                            await _deleteProject(project.id);
                            return false;
                          },
                          child: Card(
                            child: ListTile(
                              leading: _ProjectThumbnail(project: project),
                              title: Text(project.title ?? '未命名方案'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (clientNameById[project.clientId] != null)
                                    Text('客户：${clientNameById[project.clientId]}'),
                                  Text('${project.cabinets.length} 柜体'),
                                  if (project.latestQuotedTotal != null)
                                    Text(
                                      '报价 ¥${project.latestQuotedTotal!.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.secondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  ProjectStatusChip(status: project.status, dense: true),
                                ],
                              ),
                              isThreeLine: clientNameById[project.clientId] != null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!project.isSynced)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 4),
                                      child: Icon(Icons.cloud_off, size: 18, color: Colors.orange),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.more_vert),
                                    onPressed: () => _showProjectMenu(project),
                                  ),
                                ],
                              ),
                              onTap: () {
                                ref.read(currentProjectIdProvider.notifier).state = project.id;
                                context.push('/design/${project.id}');
                              },
                              onLongPress: () => _showProjectMenu(project),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 88)),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('加载失败: $e')),
        ),
      ),
    );
  }
}

class _ProjectThumbnail extends StatelessWidget {
  const _ProjectThumbnail({required this.project});

  final DesignProject project;

  @override
  Widget build(BuildContext context) {
    final path = project.thumbnailPath;
    if (path == null || path.isEmpty) {
      return _fallback();
    }

    final image = path.startsWith('http')
        ? Image.network(
            path,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallback(),
          )
        : Image.file(
            File(path),
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallback(),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: image,
    );
  }

  Widget _fallback() {
    return CircleAvatar(
      child: Icon(
        project.type == DesignType.inStore ? Icons.storefront : Icons.design_services,
      ),
    );
  }
}
