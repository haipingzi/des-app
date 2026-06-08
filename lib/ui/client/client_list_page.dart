import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/business_providers.dart';

class ClientListPage extends ConsumerWidget {
  const ClientListPage({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
    String name,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除客户'),
        content: Text('确定删除客户「$name」？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(clientListProvider.notifier).delete(id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientsAsync = ref.watch(clientListProvider);
    final projects = ref.watch(projectListProvider).valueOrNull ?? [];

    int projectCountFor(String clientId) =>
        projects.where((p) => p.clientId == clientId).length;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(clientListProvider.notifier).refresh(),
        child: clientsAsync.when(
          data: (clients) => clients.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 120),
                    Center(child: Text('暂无客户，点击右下角添加')),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: clients.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final client = clients[index];
                    return Dismissible(
                      key: ValueKey(client.id),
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
                        await _confirmDelete(context, ref, client.id, client.name);
                        return false;
                      },
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                        leading: CircleAvatar(
                          child: Text(client.name.isNotEmpty ? client.name[0] : '?'),
                        ),
                        title: Text(client.name),
                        subtitle: Text(
                          () {
                            final count = projectCountFor(client.id);
                            final contact = client.phone ?? client.address ?? '暂无联系方式';
                            return count > 0 ? '$count 个方案 · $contact' : contact;
                          }(),
                        ),
                        trailing: client.isSynced
                            ? null
                            : const Icon(Icons.cloud_off, size: 18, color: Colors.orange),
                        onTap: () => context.push('/clients/${client.id}'),
                      ),
                    );
                  },
                ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('加载失败: $e')),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/clients/new'),
        child: const Icon(Icons.person_add),
      ),
    );
  }
}
