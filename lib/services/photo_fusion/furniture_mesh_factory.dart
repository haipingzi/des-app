import 'package:three_dart/three_dart.dart' as three;

import '../../domain/catalog/material_catalog.dart';
import '../../domain/entities/cabinet.dart';
import '../../domain/entities/enums.dart';
import 'mesh_preset_loader.dart';
import 'gltf_model_loader.dart';

/// 将 [Cabinet] 转为 three_dart 可渲染对象（glTF 优先，回退程序化几何）。
class FurnitureMeshFactory {
  static String dimensionsKey(Cabinet cabinet) {
    final source = GltfModelLoader.hasGltfModel(cabinet.modelId) ? 'gltf' : 'procedural';
    return FurnitureMeshFactoryDimensions.key(cabinet, meshSource: source);
  }

  /// 优先加载 glTF；无模型或失败时回退 [createMesh]。
  static Future<three.Group> createMeshAsync(Cabinet cabinet, {required bool wireframe}) async {
    final gltf = await GltfModelLoader.buildCabinetMesh(cabinet, wireframe: wireframe);
    if (gltf != null) return gltf;

    return createMesh(cabinet, wireframe: wireframe);
  }

  static three.Group createMesh(Cabinet cabinet, {required bool wireframe}) {
    final group = switch (cabinet.type) {
      CabinetType.bookcase => _bookcaseGroup(cabinet, wireframe: wireframe),
      CabinetType.tvStand => _tvStandGroup(cabinet, wireframe: wireframe),
      CabinetType.cabinet => _cabinetGroup(cabinet, wireframe: wireframe),
      CabinetType.other => _wardrobeGroup(cabinet, wireframe: wireframe, doorCount: 1),
      _ => _wardrobeGroup(cabinet, wireframe: wireframe, doorCount: 2),
    };
    _applyMeshPreset(group, cabinet, wireframe: wireframe);
    return group;
  }

  static three.Group _baseGroup(Cabinet cabinet, {required bool wireframe}) {
    final group = three.Group();
    group.name = cabinet.id;
    group.userData['cabinetId'] = cabinet.id;
    group.userData['meshSource'] = 'procedural';
    group.userData['dimsKey'] = dimensionsKey(cabinet);
    group.position.set(cabinet.position.x, cabinet.position.y, cabinet.position.z);
    group.rotation.set(cabinet.rotation.x, cabinet.rotation.y, cabinet.rotation.z);
    return group;
  }

  static three.Group _wardrobeGroup(
    Cabinet cabinet, {
    required bool wireframe,
    required int doorCount,
  }) {
    final group = _baseGroup(cabinet, wireframe: wireframe);
    _addBodyAndDoor(group, cabinet, wireframe: wireframe, doorCount: doorCount);
    return group;
  }

  static three.Group _cabinetGroup(Cabinet cabinet, {required bool wireframe}) {
    return _wardrobeGroup(cabinet, wireframe: wireframe, doorCount: 2);
  }

  static three.Group _bookcaseGroup(Cabinet cabinet, {required bool wireframe}) {
    final group = _baseGroup(cabinet, wireframe: wireframe);
    final w = cabinet.dimensions.width / 1000;
    final h = cabinet.dimensions.height / 1000;
    final d = cabinet.dimensions.depth / 1000;
    final bodyColor = MaterialCatalog.colorHexFor(cabinet.materials.bodyMaterialCode);

    group.add(_boxMesh(w, h, d, bodyColor, wireframe: wireframe));

    final shelves = cabinet.boards.where((b) => b.type == BoardType.shelf).toList();
    if (shelves.isEmpty) {
      final shelf = _boxMesh(w * 0.96, 0.018, d * 0.96, bodyColor, wireframe: wireframe);
      shelf.position.y = 0;
      group.add(shelf);
    } else {
      for (final shelf in shelves) {
        final shelfH = shelf.thickness / 1000;
        final mesh = _boxMesh(
          shelf.width / 1000,
          shelfH,
          shelf.height / 1000,
          bodyColor,
          wireframe: wireframe,
        );
        final yNorm = shelf.position.y / cabinet.dimensions.height;
        mesh.position.y = -h / 2 + h * yNorm.clamp(0.05, 0.95);
        group.add(mesh);
      }
    }
    return group;
  }

  static three.Group _tvStandGroup(Cabinet cabinet, {required bool wireframe}) {
    final group = _baseGroup(cabinet, wireframe: wireframe);
    final w = cabinet.dimensions.width / 1000;
    final h = cabinet.dimensions.height / 1000;
    final d = cabinet.dimensions.depth / 1000;
    final bodyColor = MaterialCatalog.colorHexFor(cabinet.materials.bodyMaterialCode);
    final doorColor = MaterialCatalog.colorHexFor(cabinet.materials.doorMaterialCode);

    group.add(_boxMesh(w, h * 0.85, d, bodyColor, wireframe: wireframe));
    final drawer = _boxMesh(w * 0.9, h * 0.12, d * 0.95, doorColor, wireframe: wireframe);
    drawer.position.y = -h / 2 + h * 0.06;
    group.add(drawer);
    _addHandle(
      group,
      cabinet,
      w: w * 0.9,
      h: h * 0.12,
      d: d,
      doorCenterX: 0,
      wireframe: wireframe,
    );
    return group;
  }

  static void _addBodyAndDoor(
    three.Group group,
    Cabinet cabinet, {
    required bool wireframe,
    required int doorCount,
  }) {
    final w = cabinet.dimensions.width / 1000;
    final h = cabinet.dimensions.height / 1000;
    final d = cabinet.dimensions.depth / 1000;
    const doorThicknessM = 0.018;

    final bodyDepth = (d - doorThicknessM).clamp(d * 0.7, d);
    final bodyColor = MaterialCatalog.colorHexFor(cabinet.materials.bodyMaterialCode);
    final doorColor = MaterialCatalog.colorHexFor(cabinet.materials.doorMaterialCode);

    final body = _boxMesh(w, h, bodyDepth, bodyColor, wireframe: wireframe);
    body.position.z = -(d - bodyDepth) / 2;
    group.add(body);

    final doorBoards = cabinet.boards.where((b) => b.type == BoardType.door).toList();
    if (doorBoards.isNotEmpty) {
      for (final doorBoard in doorBoards) {
        final door = _boxMesh(
          doorBoard.width / 1000,
          doorBoard.height / 1000,
          doorBoard.thickness / 1000,
          doorColor,
          wireframe: wireframe,
        );
        door.position.z = d / 2 - doorBoard.thickness / 2000;
        door.position.x = (doorBoard.position.x / cabinet.dimensions.width - 0.5) * w;
        group.add(door);
        _addHandle(
          group,
          cabinet,
          w: doorBoard.width / 1000,
          h: doorBoard.height / 1000,
          d: d,
          doorCenterX: door.position.x,
          wireframe: wireframe,
        );
      }
      return;
    }

    final doorW = w / doorCount * 0.96;
    for (var i = 0; i < doorCount; i++) {
      final door = _boxMesh(doorW, h * 0.98, doorThicknessM, doorColor, wireframe: wireframe);
      door.position.z = d / 2 - doorThicknessM / 2;
      door.position.x = -w / 2 + doorW / 2 + doorW * i + w * 0.02;
      group.add(door);
      _addHandle(group, cabinet, w: doorW, h: h, d: d, doorCenterX: door.position.x, wireframe: wireframe);
    }
  }

  static void _addHandle(
    three.Group group,
    Cabinet cabinet, {
    required double w,
    required double h,
    required double d,
    required double doorCenterX,
    required bool wireframe,
  }) {
    final code = cabinet.materials.handleCode;
    if (code.isEmpty) return;

    final isBlack = code.contains('black');
    final handleColor = isBlack ? 0xFF222222 : 0xFFBBBBBB;
    final handle = _boxMesh(0.12, 0.024, 0.024, handleColor, wireframe: wireframe);
    handle.position.set(doorCenterX, -h * 0.15, d / 2 + 0.012);
    group.add(handle);
  }

  static void _applyMeshPreset(
    three.Group group,
    Cabinet cabinet, {
    required bool wireframe,
  }) {
    final preset = MeshPresetLoader.presetFor(cabinet.modelId);
    if (preset == null || preset.parts.isEmpty) return;

    final w = cabinet.dimensions.width / 1000;
    final h = cabinet.dimensions.height / 1000;
    final d = cabinet.dimensions.depth / 1000;

    for (final part in preset.parts) {
      final pw = w * part.wRatio;
      final ph = part.hMm / 1000;
      final pd = d * part.dRatio;
      final color = part.materialRole == 'door'
          ? MaterialCatalog.colorHexFor(cabinet.materials.doorMaterialCode)
          : MaterialCatalog.colorHexFor(cabinet.materials.bodyMaterialCode);
      final mesh = _boxMesh(pw, ph, pd, color, wireframe: wireframe);
      mesh.position.y = -h / 2 + h * part.yRatioFromBottom.clamp(0.0, 1.0);
      group.add(mesh);
    }
  }

  static three.Mesh _boxMesh(
    double w,
    double h,
    double d,
    int color, {
    required bool wireframe,
  }) {
    final geometry = three.BoxGeometry(w, h, d);
    final material = three.MeshStandardMaterial({
      'color': color,
      'roughness': 0.65,
      'metalness': 0.05,
      'transparent': !wireframe,
      'opacity': wireframe ? 1.0 : 0.92,
      'wireframe': wireframe,
    });
    return three.Mesh(geometry, material);
  }
}
