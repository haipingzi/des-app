import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:uuid/uuid.dart';

import 'cabinet.dart';
import 'enums.dart';
import 'quotation.dart';
import 'vector3.dart';

part 'design_project.freezed.dart';
part 'design_project.g.dart';

@freezed
abstract class DesignProject with _$DesignProject {
  const DesignProject._();

  const factory DesignProject({
    required String id,
    required String clientId,
    String? title,
    @Default(DesignType.onSite) DesignType type,
    @Default(ProjectStatus.draft) ProjectStatus status,
    @Default([]) List<String> photoPaths,
    @Default([]) List<Cabinet> cabinets,
    CabinetDimensions? roomDimensions,
    @Default([]) List<DesignNote> notes,
    @Default([]) List<QuotationHistoryEntry> quotationHistory,
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(false) bool isSynced,
    String? thumbnailPath,
    DateTime? deletedAt,
  }) = _DesignProject;

  factory DesignProject.fromJson(Map<String, dynamic> json) =>
      _$DesignProjectFromJson(json);

  /// 按时间倒序的报价历史。
  List<QuotationHistoryEntry> get sortedQuotationHistory {
    final sorted = [...quotationHistory]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return sorted;
  }

  /// 最近一次报价快照的总价，无历史时返回 null。
  double? get latestQuotedTotal {
    if (quotationHistory.isEmpty) return null;
    return sortedQuotationHistory.first.result.total;
  }

  /// 复制方案：新 ID、草稿状态，柜体/备注重新生成 ID。
  DesignProject prepareDuplicate({required String createdBy}) {
    const uuid = Uuid();
    final now = DateTime.now();
    return copyWith(
      id: '',
      title: title != null ? '$title (副本)' : '方案副本',
      status: ProjectStatus.draft,
      cabinets: [
        for (var i = 0; i < cabinets.length; i++)
          cabinets[i].duplicateWithNewId(uuid.v4(), xOffset: 0.2 * (i + 1)),
      ],
      notes: [for (final n in notes) n.copyWith(id: uuid.v4())],
      quotationHistory: [],
      isSynced: false,
      createdBy: createdBy,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    );
  }
}
