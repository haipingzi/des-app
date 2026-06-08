import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/client_repo_impl.dart';
import '../data/repositories/pricing_rule_repo_impl.dart';
import '../data/repositories/project_repo_impl.dart';
import '../domain/repositories/client_repository.dart';
import '../domain/repositories/pricing_rule_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../services/quotation_engine.dart';
import '../services/scene_manager.dart';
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

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    localDb: ref.watch(appDatabaseProvider),
    projectRepo: ref.watch(projectRepoProvider),
    clientRepo: ref.watch(clientRepoProvider) as ClientRepositoryImpl,
  );
});

final quotationEngineProvider = Provider<QuotationEngine>((ref) {
  return QuotationEngine(ref.watch(pricingRuleRepoProvider));
});

final sceneManagerProvider = Provider<SceneManager>((ref) {
  final manager = StubSceneManager();
  ref.onDispose(manager.dispose);
  return manager;
});
