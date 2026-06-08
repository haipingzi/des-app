import '../entities/design_project.dart';

abstract class ProjectRepository {
  Future<List<DesignProject>> getAll();
  Future<List<DesignProject>> getByClientId(String clientId);
  Future<List<DesignProject>> getUnsynced();
  Future<DesignProject?> getById(String id);
  Future<DesignProject> save(DesignProject project);
  Future<void> delete(String id);
  Future<void> markSynced(List<String> ids);
  Stream<DesignProject?> watchById(String id);
  Stream<List<DesignProject>> watchAll();
}
