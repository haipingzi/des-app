import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/client.dart';
import '../domain/entities/design_project.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/quotation.dart';
import '../domain/entities/showcase_item.dart';
import 'auth_providers.dart';
import 'repository_providers.dart';

final syncStatusProvider = StateProvider<SyncStatus>((ref) => SyncStatus.idle);

Future<void> _pushSyncInBackground(Ref ref) async {
  try {
    ref.read(syncStatusProvider.notifier).state = SyncStatus.syncing;
    await ref.read(syncServiceProvider).pushIfConfigured();
    ref.read(syncStatusProvider.notifier).state = SyncStatus.synced;
  } catch (_) {
    ref.read(syncStatusProvider.notifier).state = SyncStatus.error;
  }
}

final clientListProvider =
    AsyncNotifierProvider<ClientListNotifier, List<Client>>(ClientListNotifier.new);

class ClientListNotifier extends AsyncNotifier<List<Client>> {
  @override
  Future<List<Client>> build() async {
    final repo = ref.watch(clientRepoProvider);
    return repo.getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await ref.read(syncServiceProvider).fullSync();
        ref.read(syncStatusProvider.notifier).state = SyncStatus.synced;
      } catch (_) {
        ref.read(syncStatusProvider.notifier).state = SyncStatus.error;
      }
      return ref.read(clientRepoProvider).getAll();
    });
  }

  Future<Client> save(Client client) async {
    final saved = await ref.read(clientRepoProvider).save(client);
    ref.invalidateSelf();
    Future.microtask(() => _pushSyncInBackground(ref));
    return saved;
  }

  Future<void> delete(String id) async {
    await ref.read(clientRepoProvider).delete(id);
    ref.invalidateSelf();
    Future.microtask(() => _pushSyncInBackground(ref));
  }
}

final projectListProvider =
    AsyncNotifierProvider<ProjectListNotifier, List<DesignProject>>(
  ProjectListNotifier.new,
);

class ProjectListNotifier extends AsyncNotifier<List<DesignProject>> {
  @override
  Future<List<DesignProject>> build() async {
    return ref.watch(projectRepoProvider).getAll();
  }

  Future<DesignProject> save(DesignProject project) async {
    final saved = await ref.read(projectRepoProvider).save(project);
    ref.invalidateSelf();
    ref.invalidate(currentProjectProvider);
    Future.microtask(() => _pushSyncInBackground(ref));
    return saved;
  }

  Future<void> delete(String id) async {
    await ref.read(projectRepoProvider).delete(id);
    ref.invalidateSelf();
    ref.invalidate(currentProjectProvider);
    Future.microtask(() => _pushSyncInBackground(ref));
  }

  Future<DesignProject> duplicate(DesignProject project) async {
    final copy = project.prepareDuplicate(createdBy: ref.read(authUserIdProvider));
    return save(copy);
  }

  Future<void> updateStatus(String id, ProjectStatus status) async {
    final project = await ref.read(projectRepoProvider).getById(id);
    if (project == null) return;
    await save(project.copyWith(status: status));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await ref.read(syncServiceProvider).fullSync();
        ref.read(syncStatusProvider.notifier).state = SyncStatus.synced;
      } catch (_) {
        ref.read(syncStatusProvider.notifier).state = SyncStatus.error;
      }
      return ref.read(projectRepoProvider).getAll();
    });
  }
}

final currentProjectIdProvider = StateProvider<String?>((ref) => null);

final currentProjectProvider = FutureProvider<DesignProject?>((ref) async {
  final id = ref.watch(currentProjectIdProvider);
  if (id == null) return null;
  return ref.watch(projectRepoProvider).getById(id);
});

final quotationProvider = Provider<AsyncValue<QuotationResult?>>((ref) {
  final projectAsync = ref.watch(currentProjectProvider);
  return projectAsync.when(
    data: (project) {
      if (project == null || project.cabinets.isEmpty) {
        return const AsyncValue.data(null);
      }
      final engine = ref.watch(quotationEngineProvider);
      return AsyncValue.data(engine.calculateSync(project.cabinets));
    },
    loading: () => const AsyncValue.loading(),
    error: AsyncValue.error,
  );
});

final showcaseFilterProvider =
    StateProvider<({String? style, String? roomType})>((ref) => (style: null, roomType: null));

final showcaseListProvider = FutureProvider<List<ShowcaseItem>>((ref) async {
  final filter = ref.watch(showcaseFilterProvider);
  return ref.read(showcaseRepoProvider).getPublished(
        style: filter.style,
        roomType: filter.roomType,
      );
});
