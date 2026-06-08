import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';
import 'vector3.dart';

part 'cabinet.freezed.dart';
part 'cabinet.g.dart';

@freezed
abstract class MaterialAssignment with _$MaterialAssignment {
  const factory MaterialAssignment({
    @Default('mdf_white_18mm') String bodyMaterialCode,
    @Default('mdf_white_18mm') String doorMaterialCode,
    @Default('handle_modern_silver') String handleCode,
  }) = _MaterialAssignment;

  factory MaterialAssignment.fromJson(Map<String, dynamic> json) =>
      _$MaterialAssignmentFromJson(json);
}

@freezed
abstract class HardwareItem with _$HardwareItem {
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
abstract class Board with _$Board {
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
abstract class Cabinet with _$Cabinet {
  const Cabinet._();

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

  /// 更新尺寸并重建板件，保留当前材质配置。
  Cabinet withDimensions(CabinetDimensions dims) => copyWith(
        dimensions: dims,
        boards: defaultBoardsFor(
          id: id,
          dims: dims,
          type: type,
          materials: materials,
        ),
      );

  /// 复制柜体并生成新 ID（板件/五金 ID 一并更新，位置略向右偏移）。
  Cabinet duplicateWithNewId(String newId, {double xOffset = 0.2}) {
    return copyWith(
      id: newId,
      position: position.copyWith(x: position.x + xOffset),
      boards: [
        for (var i = 0; i < boards.length; i++) boards[i].copyWith(id: '${newId}_b$i'),
      ],
      hardware: [
        for (var i = 0; i < hardware.length; i++) hardware[i].copyWith(id: '${newId}_hw$i'),
      ],
    );
  }

  /// 将 materials 中的 body/door 材质写回板件 BOM（报价引擎读取 boards）。
  Cabinet withAppliedMaterials() {
    final body = materials.bodyMaterialCode;
    final door = materials.doorMaterialCode;
    return copyWith(
      boards: boards
          .map(
            (b) => b.copyWith(
              materialCode: b.type == BoardType.door ? door : body,
            ),
          )
          .toList(),
    );
  }

  factory Cabinet.defaultWardrobe({required String id}) =>
      Cabinet.defaultForType(id: id, type: CabinetType.wardrobe);

  factory Cabinet.defaultForType({required String id, required CabinetType type}) {
    final dims = CabinetDimensions.forType(type);
    final modelId = modelIdForType(type);
    const materials = MaterialAssignment();
    return Cabinet(
      id: id,
      modelId: modelId,
      type: type,
      position: const Vector3(),
      rotation: const Vector3(),
      dimensions: dims,
      materials: materials,
      boards: defaultBoardsFor(id: id, dims: dims, type: type, materials: materials),
      hardware: defaultHardware(id, type),
    );
  }

  static String modelIdForType(CabinetType type) => switch (type) {
        CabinetType.wardrobe => 'wardrobe_basic',
        CabinetType.bookcase => 'bookcase_basic',
        CabinetType.tvStand => 'tv_stand_basic',
        CabinetType.cabinet => 'cabinet_basic',
        CabinetType.other => 'generic_basic',
      };

  static List<HardwareItem> defaultHardware(String cabinetId, CabinetType type) {
    return switch (type) {
      CabinetType.bookcase => [
          HardwareItem(id: '${cabinetId}_hw1', type: HardwareType.handle, code: 'handle_modern_silver'),
        ],
      CabinetType.tvStand => [
          HardwareItem(id: '${cabinetId}_hw1', type: HardwareType.handle, code: 'handle_modern_silver'),
        ],
      _ => [
          HardwareItem(id: '${cabinetId}_hw1', type: HardwareType.hinge, code: 'hinge_soft_close'),
          HardwareItem(id: '${cabinetId}_hw2', type: HardwareType.handle, code: 'handle_modern_silver'),
        ],
    };
  }

  static List<Board> defaultBoardsFor({
    required String id,
    required CabinetDimensions dims,
    required CabinetType type,
    required MaterialAssignment materials,
  }) {
    final body = materials.bodyMaterialCode;
    final door = materials.doorMaterialCode;

    final boards = <Board>[
      Board(
        id: '${id}_left',
        type: BoardType.side,
        width: dims.depth,
        height: dims.height,
        thickness: 18,
        materialCode: body,
        position: const Vector3(),
      ),
      Board(
        id: '${id}_right',
        type: BoardType.side,
        width: dims.depth,
        height: dims.height,
        thickness: 18,
        materialCode: body,
        position: Vector3(x: dims.width),
      ),
      Board(
        id: '${id}_top',
        type: BoardType.top,
        width: dims.width,
        height: dims.depth,
        thickness: 18,
        materialCode: body,
        position: Vector3(y: dims.height),
      ),
      Board(
        id: '${id}_bottom',
        type: BoardType.bottom,
        width: dims.width,
        height: dims.depth,
        thickness: 18,
        materialCode: body,
        position: const Vector3(),
      ),
      Board(
        id: '${id}_back',
        type: BoardType.back,
        width: dims.width,
        height: dims.height,
        thickness: 5,
        materialCode: 'back_board_5mm',
        position: Vector3(z: -dims.depth / 2),
      ),
    ];

    if (type == CabinetType.bookcase) {
      boards.add(
        Board(
          id: '${id}_shelf1',
          type: BoardType.shelf,
          width: dims.width,
          height: dims.depth,
          thickness: 18,
          materialCode: body,
          position: Vector3(y: dims.height * 0.5),
        ),
      );
    }

    if (type == CabinetType.wardrobe || type == CabinetType.cabinet) {
      boards.add(
        Board(
          id: '${id}_door',
          type: BoardType.door,
          width: dims.width * 0.48,
          height: dims.height,
          thickness: 18,
          materialCode: door,
          position: Vector3(x: dims.width * 0.25, z: dims.depth / 2),
        ),
      );
    }

    return boards;
  }
}

@freezed
abstract class DesignNote with _$DesignNote {
  const factory DesignNote({
    required String id,
    required String text,
    required Vector3 anchor,
  }) = _DesignNote;

  factory DesignNote.fromJson(Map<String, dynamic> json) => _$DesignNoteFromJson(json);
}
