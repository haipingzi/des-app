import '../../core/constants.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/repositories/project_repository.dart';
import '../data/local/app_database.dart';
import '../data/repositories/client_repo_impl.dart';
import '../data/repositories/project_repo_impl.dart';
import '../data/remote/supabase_config.dart';

class SyncService {
  SyncService({
    required AppDatabase localDb,
    required ProjectRepository projectRepo,
    required ClientRepositoryImpl clientRepo,
  })  : _localDb = localDb,
        _projectRepo = projectRepo as ProjectRepositoryImpl,
        _clientRepo = clientRepo;

  final AppDatabase _localDb;
  final ProjectRepositoryImpl _projectRepo;
  final ClientRepositoryImpl _clientRepo;

  Future<int> pushChanges() async {
    final remote = _clientRepo.remoteDb;
    if (remote == null) return 0;

    var count = 0;

    final unsyncedClients = await _localDb
        .select(_localDb.clients)
        .get()
        .then((rows) => rows.where((r) => !r.isSynced).toList());

    for (final row in unsyncedClients) {
      final client = clientFromRow(row);
      await remote.from('clients').upsert(_clientRepo.toRemoteJson(client));
      count++;
    }

    final unsyncedProjects = await _projectRepo.getUnsynced();
    for (final project in unsyncedProjects) {
      await remote.from('design_projects').upsert(_projectRepo.toRemoteJson(project));
      count++;
    }

    if (unsyncedProjects.isNotEmpty) {
      await _projectRepo.markSynced(unsyncedProjects.map((p) => p.id).toList());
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

  Future<void> fullSync() async {
    if (!SupabaseConfig.isConfigured) {
      throw const SyncException('Supabase 未配置，无法同步');
    }
    await pushChanges();
    await pullChanges();
  }
}
