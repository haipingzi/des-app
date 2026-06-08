import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../local/app_database.dart';

class ClientRepositoryImpl implements ClientRepository {
  ClientRepositoryImpl({
    required AppDatabase localDb,
    SupabaseClient? remoteDb,
  })  : _localDb = localDb,
        _remoteDb = remoteDb;

  final AppDatabase _localDb;
  final SupabaseClient? _remoteDb;
  final _uuid = const Uuid();

  SupabaseClient? get remoteDb => _remoteDb;

  @override
  Future<List<Client>> getAll() async {
    final rows = await (_localDb.select(_localDb.clients)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    rows.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return rows.map(clientFromRow).toList();
  }

  @override
  Future<Client?> getById(String id) async {
    final row = await (_localDb.select(_localDb.clients)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null || row.deletedAt != null) return null;
    return clientFromRow(row);
  }

  @override
  Future<Client> save(Client client) async {
    final now = DateTime.now();
    final entity = client.copyWith(
      id: client.id.isEmpty ? _uuid.v4() : client.id,
      updatedAt: now,
      isSynced: false,
      deletedAt: null,
    );
    await _localDb.into(_localDb.clients).insertOnConflictUpdate(entity.toCompanion());
    return entity;
  }

  @override
  Future<void> delete(String id) async {
    final row = await (_localDb.select(_localDb.clients)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;

    final now = DateTime.now();
    final client = clientFromRow(row).copyWith(
      deletedAt: now,
      updatedAt: now,
      isSynced: false,
    );
    await _localDb.into(_localDb.clients).insertOnConflictUpdate(client.toCompanion());
  }

  Future<void> purgeLocal(String id) async {
    await _localDb.purgeClient(id);
  }

  Future<List<Client>> getUnsynced() async {
    final rows = await _localDb.select(_localDb.clients).get();
    return rows.where((r) => !r.isSynced).map(clientFromRow).toList();
  }

  @override
  Stream<List<Client>> watchAll() {
    return (_localDb.select(_localDb.clients)..where((t) => t.deletedAt.isNull()))
        .watch()
        .map(
          (rows) => rows.map(clientFromRow).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
        );
  }

  Future<void> upsertFromRemote(Map<String, dynamic> row) async {
    final deletedAtRaw = row['deleted_at'];
    if (deletedAtRaw != null) {
      await purgeLocal(row['id'] as String);
      return;
    }

    final client = Client(
      id: row['id'] as String,
      name: row['name'] as String,
      phone: row['phone'] as String?,
      address: row['address'] as String?,
      notes: row['notes'] as String?,
      createdBy: row['created_by'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      isSynced: true,
    );
    await _localDb.into(_localDb.clients).insertOnConflictUpdate(client.toCompanion());
  }

  Future<void> markSynced(List<String> ids) async {
    await _localDb.markClientsSynced(ids);
  }

  Map<String, dynamic> toRemoteJson(Client client) => {
        'id': client.id,
        'name': client.name,
        'phone': client.phone,
        'address': client.address,
        'notes': client.notes,
        'created_by': client.createdBy,
        'created_at': client.createdAt.toIso8601String(),
        'updated_at': client.updatedAt.toIso8601String(),
        if (client.deletedAt != null) 'deleted_at': client.deletedAt!.toIso8601String(),
      };
}
