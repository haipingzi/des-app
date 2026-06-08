import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/client_repo_impl.dart';
import '../data/repositories/pricing_rule_repo_impl.dart';
import '../data/repositories/project_repo_impl.dart';
import '../domain/repositories/client_repository.dart';
import '../domain/repositories/pricing_rule_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../services/material_preset_store.dart';
import '../services/photo_storage_service.dart';
import '../services/quotation_engine.dart';
import '../services/quotation_snapshot_service.dart';
import '../services/sync_service.dart';
import 'core_providers.dart';

final clientRepoProvider = Provider<ClientRepository>((ref) {
  return ClientRepositoryImpl(
    localDb: ref.watch(appDatabaseProvider),
    remoteDb: ref.watch(supabaseClientProvider),
  );
});

final projectRepoProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepositoryImpl(
    localDb: ref.watch(appDatabaseProvider),
    remoteDb: ref.watch(supabaseClientProvider),
  );
});

final pricingRuleRepoProvider = Provider<PricingRuleRepository>((ref) {
  return PricingRuleRepositoryImpl(
    localDb: ref.watch(appDatabaseProvider),
    remoteDb: ref.watch(supabaseClientProvider),
  );
});

final showcaseRepoProvider = Provider<ShowcaseRepository>((ref) {
  return ShowcaseRepositoryImpl(remoteDb: ref.watch(supabaseClientProvider));
});

final photoStorageServiceProvider = Provider<PhotoStorageService>((ref) {
  return PhotoStorageService(ref.watch(supabaseClientProvider));
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    localDb: ref.watch(appDatabaseProvider),
    projectRepo: ref.watch(projectRepoProvider),
    clientRepo: ref.watch(clientRepoProvider) as ClientRepositoryImpl,
    pricingRuleRepo: ref.watch(pricingRuleRepoProvider) as PricingRuleRepositoryImpl,
    photoStorage: ref.watch(photoStorageServiceProvider),
  );
});

final quotationEngineProvider = Provider<QuotationEngine>((ref) {
  return QuotationEngine(ref.watch(pricingRuleRepoProvider));
});

final quotationSnapshotServiceProvider = Provider<QuotationSnapshotService>((ref) {
  return QuotationSnapshotService(ref.watch(projectRepoProvider));
});

final materialPresetStoreProvider = Provider<MaterialPresetStore>((ref) {
  return MaterialPresetStore(ref.watch(appDatabaseProvider));
});
