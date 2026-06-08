import '../../core/constants.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/repositories/project_repository.dart';
import '../data/local/app_database.dart';
import '../data/repositories/client_repo_impl.dart';
import '../data/repositories/pricing_rule_repo_impl.dart';
import '../data/repositories/project_repo_impl.dart';
import '../data/remote/supabase_config.dart';
import 'photo_storage_service.dart';

class SyncService {
  SyncService({
    required AppDatabase localDb,
    required ProjectRepository projectRepo,
    required ClientRepositoryImpl clientRepo,
    required PricingRuleRepositoryImpl pricingRuleRepo,
    required PhotoStorageService photoStorage,
  })  : _localDb = localDb,
        _projectRepo = projectRepo as ProjectRepositoryImpl,
        _clientRepo = clientRepo,
        _pricingRuleRepo = pricingRuleRepo,
        _photoStorage = photoStorage;

  final AppDatabase _localDb;
  final ProjectRepositoryImpl _projectRepo;
  final ClientRepositoryImpl _clientRepo;
  final PricingRuleRepositoryImpl _pricingRuleRepo;
  final PhotoStorageService _photoStorage;

  Future<int> pushChanges() async {
    final remote = _clientRepo.remoteDb;
    if (remote == null) return 0;

    var count = 0;

    final unsyncedClients = await _clientRepo.getUnsynced();
    final syncedClientIds = <String>[];

    for (final client in unsyncedClients) {
      await remote.from('clients').upsert(_clientRepo.toRemoteJson(client));
      syncedClientIds.add(client.id);
      count++;

      if (client.deletedAt != null) {
        await _clientRepo.purgeLocal(client.id);
      }
    }

    if (syncedClientIds.isNotEmpty) {
      await _clientRepo.markSynced(syncedClientIds);
    }

    final unsyncedProjects = await _projectRepo.getUnsynced();
    final syncedProjectIds = <String>[];

    for (final project in unsyncedProjects) {
      if (project.deletedAt != null) {
        await _photoStorage.deleteProjectPhotos(project);
        await remote.from('design_projects').upsert(_projectRepo.toRemoteJson(project));
        syncedProjectIds.add(project.id);
        count++;
        await _projectRepo.purgeLocal(project.id);
        continue;
      }

      final withPhotos = await _photoStorage.uploadPhotosIfNeeded(project);
      await remote.from('design_projects').upsert(_projectRepo.toRemoteJson(withPhotos));
      if (withPhotos.photoPaths != project.photoPaths) {
        await _projectRepo.save(withPhotos.copyWith(isSynced: false));
      }
      syncedProjectIds.add(project.id);
      count++;
    }

    if (syncedProjectIds.isNotEmpty) {
      await _projectRepo.markSynced(syncedProjectIds);
    }

    return count;
  }

  Future<int> pullChanges() async {
    final remote = _clientRepo.remoteDb;
    if (remote == null) return 0;

    final lastSync = await _localDb.getPreference(AppConstants.lastSyncKey);
    var count = 0;

    var clientQuery = remote.from('clients').select();
    if (lastSync != null) {
      clientQuery = clientQuery.gt('updated_at', lastSync);
    }
    final clientRows = await clientQuery;
    for (final row in clientRows as List) {
      await _clientRepo.upsertFromRemote(row as Map<String, dynamic>);
      count++;
    }

    var projectQuery = remote.from('design_projects').select();
    if (lastSync != null) {
      projectQuery = projectQuery.gt('updated_at', lastSync);
    }
    final projectRows = await projectQuery;
    for (final row in projectRows as List) {
      await _projectRepo.upsertFromRemote(row as Map<String, dynamic>);
      count++;
    }

    await _localDb.setPreference(
      AppConstants.lastSyncKey,
      DateTime.now().toIso8601String(),
    );
    return count;
  }

  Future<void> syncPricingRules() async {
    if (_clientRepo.remoteDb == null) return;
    await _pricingRuleRepo.syncFromRemote();
  }

  Future<void> fullSync() async {
    if (!SupabaseConfig.isConfigured) {
      throw const SyncException('Supabase 未配置，无法同步');
    }
    await syncPricingRules();
    await pushChanges();
    await pullChanges();
  }

  Future<void> pushIfConfigured() async {
    if (!SupabaseConfig.isConfigured) return;
    await pushChanges();
  }
}
