import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/business_providers.dart';

class ClientListPage extends ConsumerWidget {
  const ClientListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientsAsync = ref.watch(clientListProvider);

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
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      leading: CircleAvatar(
                        child: Text(client.name.isNotEmpty ? client.name[0] : '?'),
                      ),
                      title: Text(client.name),
                      subtitle: Text(client.phone ?? client.address ?? '暂无联系方式'),
                      trailing: client.isSynced
                          ? null
                          : const Icon(Icons.cloud_off, size: 18, color: Colors.orange),
                      onTap: () => context.push('/clients/${client.id}/edit'),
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
