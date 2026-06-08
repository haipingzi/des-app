import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/client.dart';
import '../../providers/business_providers.dart';

/// 选择已有客户，无客户时引导新建。
Future<Client?> showClientPickerDialog(BuildContext context, WidgetRef ref) async {
  var clients = await ref.read(clientListProvider.future);

  if (!context.mounted) return null;

  if (clients.isEmpty) {
    final create = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('暂无客户'),
        content: const Text('创建任务前请先添加客户。是否现在去添加？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('去添加')),
        ],
      ),
    );
    if (create != true || !context.mounted) return null;
    await context.push('/clients/new');
    clients = await ref.read(clientListProvider.future);
    if (clients.isEmpty || !context.mounted) return null;
  }

  return showDialog<Client>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('选择客户'),
      content: SizedBox(
        width: 360,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: clients.length,
          itemBuilder: (context, index) {
            final client = clients[index];
            return ListTile(
              title: Text(client.name),
              subtitle: Text(client.phone ?? client.address ?? ''),
              onTap: () => Navigator.pop(context, client),
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
      ],
    ),
  );
}
