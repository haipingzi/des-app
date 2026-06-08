import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../domain/entities/enums.dart';
import '../../providers/business_providers.dart';
import '../../providers/core_providers.dart';
import '../../providers/repository_providers.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/clients')) return 1;
    if (location.startsWith('/tasks')) return 2;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/showcase');
      case 1:
        context.go('/clients');
      case 2:
        context.go('/tasks');
    }
  }

  Future<void> _sync(WidgetRef ref) async {
    try {
      ref.read(syncStatusProvider.notifier).state = SyncStatus.syncing;
      await ref.read(syncServiceProvider).fullSync();
      ref.read(syncStatusProvider.notifier).state = SyncStatus.synced;
      ref.invalidate(clientListProvider);
      ref.invalidate(projectListProvider);
    } catch (_) {
      ref.read(syncStatusProvider.notifier).state = SyncStatus.error;
    }
  }

  Future<void> _signOut(WidgetRef ref, BuildContext context) async {
    final client = ref.read(supabaseClientProvider);
    await client?.auth.signOut();
    if (context.mounted) context.go('/login');
  }

  IconData _syncIcon(SyncStatus status) => switch (status) {
        SyncStatus.syncing => Icons.cloud_sync,
        SyncStatus.synced => Icons.cloud_done,
        SyncStatus.error => Icons.cloud_off,
        SyncStatus.idle => Icons.cloud_outlined,
      };

  Color? _syncColor(SyncStatus status, ColorScheme scheme) => switch (status) {
        SyncStatus.synced => scheme.primary,
        SyncStatus.error => scheme.error,
        SyncStatus.syncing => scheme.tertiary,
        SyncStatus.idle => null,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAuthActions = ref.watch(isSupabaseConfiguredProvider);
    final syncStatus = ref.watch(syncStatusProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          if (showAuthActions)
            IconButton(
              tooltip: '同步数据',
              icon: Icon(_syncIcon(syncStatus), color: _syncColor(syncStatus, scheme)),
              onPressed: syncStatus == SyncStatus.syncing ? null : () => _sync(ref),
            ),
          if (showAuthActions)
            IconButton(
              tooltip: '退出登录',
              icon: const Icon(Icons.logout),
              onPressed: () => _signOut(ref, context),
            ),
        ],
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(context),
        onDestinationSelected: (index) => _onTap(context, index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: '到店速配',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: '客户',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: '任务',
          ),
        ],
      ),
    );
  }
}
