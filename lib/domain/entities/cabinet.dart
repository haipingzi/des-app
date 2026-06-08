import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';
import 'vector3.dart';

part 'cabinet.freezed.dart';
part 'cabinet.g.dart';

@freezed
class MaterialAssignment with _$MaterialAssignment {
  const factory MaterialAssignment({
    @Default('mdf_white_18mm') String bodyMaterialCode,
    @Default('mdf_white_18mm') String doorMaterialCode,
    @Default('handle_modern_silver') String handleCode,
  }) = _MaterialAssignment;

  factory MaterialAssignment.fromJson(Map<String, dynamic> json) =>
      _$MaterialAssignmentFromJson(json);
}

@freezed
class HardwareItem with _$HardwareItem {
  const factory HardwareItem({
    required String id,
    required HardwareType type,
    required String code,
    @Default(1) int quantity,
  }) = _HardwareItem;

  factory HardwareItem.fromJson(Map<String, dynamic> json) =>
      _$HardwareItemFromJson(json);
}

@freezed
class Board with _$Board {
  const factory Board({
    required String id,
    required BoardType type,
    required double width,
    required double height,
    required double thickness,
    required String materialCode,
    required Vector3 position,
    BoardEdgeType? edgeType,
  }) = _Board;

  factory Board.fromJson(Map<String, dynamic> json) => _$BoardFromJson(json);
}

@freezed
class Cabinet with _$Cabinet {
  const factory Cabinet({
    required String id,
    required String modelId,
    required CabinetType type,
    required Vector3 position,
    required Vector3 rotation,
    required CabinetDimensions dimensions,
    @Default([]) List<Board> boards,
    @Default([]) List<HardwareItem> hardware,
    required MaterialAssignment materials,
  }) = _Cabinet;

  factory Cabinet.fromJson(Map<String, dynamic> json) => _$CabinetFromJson(json);

  factory Cabinet.defaultWardrobe({required String id}) {
    final dims = CabinetDimensions.defaultWardrobe();
    return Cabinet(
      id: id,
      modelId: 'wardrobe_basic',
      type: CabinetType.wardrobe,
      position: const Vector3(),
      rotation: const Vector3(),
      dimensions: dims,
      materials: const MaterialAssignment(),
      boards: _defaultBoards(id, dims),
      hardware: const [
        HardwareItem(id: 'hw1', type: HardwareType.hinge, code: 'hinge_soft_close'),
        HardwareItem(id: 'hw2', type: HardwareType.handle, code: 'handle_modern_silver'),
      ],
    );
  }

  static List<Board> _defaultBoards(String cabinetId, CabinetDimensions dims) {
    return [
      Board(
        id: '${cabinetId}_left',
        type: BoardType.side,
        width: dims.depth,
        height: dims.height,
        thickness: 18,
        materialCode: 'mdf_white_18mm',
        position: const Vector3(),
      ),
      Board(
        id: '${cabinetId}_right',
        type: BoardType.side,
        width: dims.depth,
        height: dims.height,
        thickness: 18,
        materialCode: 'mdf_white_18mm',
        position: Vector3(x: dims.width),
      ),
      Board(
        id: '${cabinetId}_top',
        type: BoardType.top,
        width: dims.width,
        height: dims.depth,
        thickness: 18,
        materialCode: 'mdf_white_18mm',
        position: Vector3(y: dims.height),
      ),
      Board(
        id: '${cabinetId}_bottom',
        type: BoardType.bottom,
        width: dims.width,
        height: dims.depth,
        thickness: 18,
        materialCode: 'mdf_white_18mm',
        position: const Vector3(),
      ),
    ];
  }
}

@freezed
class DesignNote with _$DesignNote {
  const factory DesignNote({
    required String id,
    required String text,
    required Vector3 anchor,
  }) = _DesignNote;

  factory DesignNote.fromJson(Map<String, dynamic> json) => _$DesignNoteFromJson(json);
}
