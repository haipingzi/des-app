import '../domain/entities/design_project.dart';
import '../domain/entities/quotation.dart';
import '../domain/repositories/project_repository.dart';

/// 报价历史快照（写入 DesignProject.quotationHistory，随方案同步）。
class QuotationSnapshotService {
  QuotationSnapshotService(this._projectRepo);

  static const _maxEntries = 5;

  final ProjectRepository _projectRepo;

  Future<List<QuotationHistoryEntry>> loadHistory(String projectId) async {
    final project = await _projectRepo.getById(projectId);
    if (project == null) return [];
    final history = [...project.quotationHistory];
    history.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return history;
  }

  Future<DesignProject?> append({
    required String projectId,
    required QuotationResult result,
    String trigger = 'manual',
  }) async {
    final project = await _projectRepo.getById(projectId);
    if (project == null) return null;

    final entry = QuotationHistoryEntry(
      result: result,
      savedAt: DateTime.now(),
      trigger: trigger,
    );
    final updated = [entry, ...project.quotationHistory]
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

    return _projectRepo.save(
      project.copyWith(
        quotationHistory: updated.take(_maxEntries).toList(),
        updatedAt: DateTime.now(),
        isSynced: false,
      ),
    );
  }
}
