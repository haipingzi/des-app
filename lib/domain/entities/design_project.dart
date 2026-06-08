import 'package:freezed_annotation/freezed_annotation.dart';

import 'cabinet.dart';
import 'enums.dart';
import 'vector3.dart';

part 'design_project.freezed.dart';
part 'design_project.g.dart';

@freezed
class DesignProject with _$DesignProject {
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
    required String createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(false) bool isSynced,
    String? thumbnailPath,
  }) = _DesignProject;

  factory DesignProject.fromJson(Map<String, dynamic> json) =>
      _$DesignProjectFromJson(json);
}
