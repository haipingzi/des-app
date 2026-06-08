import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/design_project.dart';
import '../../domain/repositories/project_repository.dart';
import '../local/app_database.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl({
    required AppDatabase localDb,
    SupabaseClient? remoteDb,
  })  : _localDb = localDb,
        _remoteDb = remoteDb;

  final AppDatabase _localDb;
  final SupabaseClient? _remoteDb;
  final _uuid = const Uuid();

  SupabaseClient? get remoteDb => _remoteDb;

  @override
  Future<List<DesignProject>> getAll() async {
    final rows = await _localDb.select(_localDb.designProjects).get();
    return rows.map(projectFromRow).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<List<DesignProject>> getByClientId(String clientId) async {
    final rows = await (_localDb.select(_localDb.designProjects)
          ..where((t) => t.clientId.equals(clientId)))
        .get();
    return rows.map(projectFromRow).toList();
  }

  @override
  Future<List<DesignProject>> getUnsynced() async {
    final rows = await _localDb.getUnsyncedProjects();
    return rows.map(projectFromRow).toList();
  }

  @override
  Future<DesignProject?> getById(String id) async {
    final row =
        await (_localDb.select(_localDb.designProjects)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
    return row == null ? null : projectFromRow(row);
  }

  @override
  Future<DesignProject> save(DesignProject project) async {
    final now = DateTime.now();
    final entity = project.copyWith(
      id: project.id.isEmpty ? _uuid.v4() : project.id,
      updatedAt: now,
      isSynced: false,
    );
    await _localDb.into(_localDb.designProjects).insertOnConflictUpdate(entity.toCompanion());
    return entity;
  }

  @override
  Future<void> delete(String id) async {
    await (_localDb.delete(_localDb.designProjects)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> markSynced(List<String> ids) async {
    await _localDb.markProjectsSynced(ids);
  }

  @override
  Stream<DesignProject?> watchById(String id) {
    return (_localDb.select(_localDb.designProjects)..where((t) => t.id.equals(id)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : projectFromRow(row));
  }

  @override
  Stream<List<DesignProject>> watchAll() {
    return _localDb.select(_localDb.designProjects).watch().map(
          (rows) => rows.map(projectFromRow).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
        );
  }

  Future<void> upsertFromRemote(Map<String, dynamic> row) async {
    final snapshot = row['snapshot_data'] as Map<String, dynamic>? ?? {};
    final project = DesignProject.fromJson({
      ...snapshot,
      'id': row['id'],
      'clientId': row['client_id'],
      'title': row['title'],
      'type': row['type'],
      'status': row['status'],
      'createdBy': row['created_by'],
      'createdAt': row['created_at'],
      'updatedAt': row['updated_at'],
      'isSynced': true,
      'thumbnailPath': row['thumbnail_url'],
    });
    await _localDb.into(_localDb.designProjects).insertOnConflictUpdate(project.toCompanion());
  }

  Map<String, dynamic> toRemoteJson(DesignProject project) => {
        'id': project.id,
        'client_id': project.clientId,
        'title': project.title,
        'type': project.type.value,
        'status': project.status.value,
        'snapshot_data': project.toJson(),
        'thumbnail_url': project.thumbnailPath,
        'created_by': project.createdBy,
        'created_at': project.createdAt.toIso8601String(),
        'updated_at': project.updatedAt.toIso8601String(),
      };
}
