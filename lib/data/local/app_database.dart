import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/client.dart' as domain;
import '../../domain/entities/design_project.dart' as domain;
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Clients, DesignProjects, AppPreferences, PricingRulesCache])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(clients, clients.deletedAt);
            await m.addColumn(designProjects, designProjects.deletedAt);
          }
        },
      );

  Future<List<DesignProjectRow>> getUnsyncedProjects() {
    return (select(designProjects)..where((t) => t.isSynced.equals(false))).get();
  }

  Future<void> markProjectsSynced(List<String> ids) async {
    await batch((batch) {
      for (final id in ids) {
        batch.update(
          designProjects,
          const DesignProjectsCompanion(isSynced: Value(true)),
          where: (t) => t.id.equals(id),
        );
      }
    });
  }

  Future<void> markClientsSynced(List<String> ids) async {
    await batch((batch) {
      for (final id in ids) {
        batch.update(
          clients,
          const ClientsCompanion(isSynced: Value(true)),
          where: (t) => t.id.equals(id),
        );
      }
    });
  }

  Future<void> purgeProject(String id) async {
    await (delete(designProjects)..where((t) => t.id.equals(id))).go();
  }

  Future<void> purgeClient(String id) async {
    await (delete(clients)..where((t) => t.id.equals(id))).go();
  }

  Future<String?> getPreference(String key) async {
    final row = await (select(appPreferences)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setPreference(String key, String value) async {
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(key: key, value: value),
    );
  }

  Future<PricingRulesCacheRow?> getPricingRulesCache() {
    return select(pricingRulesCache).getSingleOrNull();
  }

  Future<void> savePricingRulesCache(String json) async {
    await into(pricingRulesCache).insertOnConflictUpdate(
      PricingRulesCacheCompanion.insert(
        id: const Value(1),
        rulesJson: json,
        updatedAt: DateTime.now(),
      ),
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'des_app.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

extension ClientEntityMapper on domain.Client {
  ClientsCompanion toCompanion() => ClientsCompanion(
        id: Value(id),
        name: Value(name),
        phone: Value(phone),
        address: Value(address),
        notes: Value(notes),
        createdBy: Value(createdBy),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        isSynced: Value(isSynced),
        deletedAt: Value(deletedAt),
      );
}

extension DesignProjectEntityMapper on domain.DesignProject {
  DesignProjectsCompanion toCompanion() => DesignProjectsCompanion(
        id: Value(id),
        clientId: Value(clientId),
        title: Value(title),
        type: Value(type.value),
        status: Value(status.value),
        snapshotData: Value(jsonEncode(toJson())),
        thumbnailPath: Value(thumbnailPath),
        createdBy: Value(createdBy),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        isSynced: Value(isSynced),
        deletedAt: Value(deletedAt),
      );
}

domain.Client clientFromRow(ClientRow row) => domain.Client(
      id: row.id,
      name: row.name,
      phone: row.phone,
      address: row.address,
      notes: row.notes,
      createdBy: row.createdBy,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isSynced: row.isSynced,
      deletedAt: row.deletedAt,
    );

domain.DesignProject projectFromRow(DesignProjectRow row) {
  final json = jsonDecode(row.snapshotData) as Map<String, dynamic>;
  return domain.DesignProject.fromJson(json).copyWith(
    isSynced: row.isSynced,
    thumbnailPath: row.thumbnailPath ?? json['thumbnailPath'] as String?,
    deletedAt: row.deletedAt,
  );
}
