import 'dart:async';

import 'package:flutter/services.dart';
import 'package:three_dart/three_dart.dart' as three;
import 'package:three_dart_jsm/three_dart_jsm.dart';

import '../../domain/catalog/material_catalog.dart';
import '../../domain/entities/cabinet.dart';

/// 从 assets/models/glb/{modelId}.glb 加载 glTF 柜体模板并缓存。
abstract final class GltfModelLoader {
  static const _assetPrefix = 'assets/models/glb/';
  static const templateUnitSize = 2.0; // Khronos Box：各轴 -1..1

  static const supportedModelIds = {
    'wardrobe_basic',
    'bookcase_basic',
    'tv_stand_basic',
    'cabinet_basic',
    'generic_basic',
  };

  static final _templateCache = <String, three.Object3D>{};
  static final _loading = <String, Future<three.Object3D?>>{};

  static bool hasGltfModel(String modelId) => supportedModelIds.contains(modelId);

  static String assetPathFor(String modelId) => '$_assetPrefix$modelId.glb';

  /// 预加载所有已知 glTF 模板（App 启动时可选调用）。
  static Future<void> preloadKnownModels() async {
    await Future.wait(supportedModelIds.map(loadTemplate));
  }

  static Future<three.Object3D?> loadTemplate(String modelId) {
    if (_templateCache.containsKey(modelId)) {
      return Future.value(_cloneTemplate(_templateCache[modelId]!));
    }
    return _loading.putIfAbsent(modelId, () async {
      try {
        final path = assetPathFor(modelId);
        await rootBundle.load(path);

        final template = await _loadGltf(path);
        if (template == null) return null;

        _templateCache[modelId] = template;
        return _cloneTemplate(template);
      } catch (_) {
        return null;
      } finally {
        _loading.remove(modelId);
      }
    });
  }

  static Future<three.Object3D?> _loadGltf(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      final completer = Completer<three.Object3D?>();
      GLTFLoader().parse(
        bytes,
        assetPath,
        (gltf) {
          final scene = gltf['scene'];
          completer.complete(scene is three.Object3D ? scene : null);
        },
        (_) => completer.complete(null),
      );

      return completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }

  static three.Object3D _cloneTemplate(three.Object3D template) {
    return template.clone();
  }

  /// 构建带尺寸缩放与材质的柜体 Group；失败时返回 null（由调用方回退程序化几何）。
  static Future<three.Group?> buildCabinetMesh(
    Cabinet cabinet, {
    required bool wireframe,
  }) async {
    if (!hasGltfModel(cabinet.modelId)) return null;

    final template = await loadTemplate(cabinet.modelId);
    if (template == null) return null;

    final group = three.Group();
    group.name = cabinet.id;
    group.userData['cabinetId'] = cabinet.id;
    group.userData['meshSource'] = 'gltf';
    group.userData['dimsKey'] = FurnitureMeshFactoryDimensions.key(cabinet, meshSource: 'gltf');

    group.add(template);

    final w = cabinet.dimensions.width / 1000;
    final h = cabinet.dimensions.height / 1000;
    final d = cabinet.dimensions.depth / 1000;
    group.scale.set(w / templateUnitSize, h / templateUnitSize, d / templateUnitSize);

    group.position.set(cabinet.position.x, cabinet.position.y, cabinet.position.z);
    group.rotation.set(cabinet.rotation.x, cabinet.rotation.y, cabinet.rotation.z);

    _applyMaterials(group, cabinet, wireframe: wireframe);
    return group;
  }

  static void _applyMaterials(
    three.Object3D root,
    Cabinet cabinet, {
    required bool wireframe,
  }) {
    final bodyColor = MaterialCatalog.colorHexFor(cabinet.materials.bodyMaterialCode);
    final doorColor = MaterialCatalog.colorHexFor(cabinet.materials.doorMaterialCode);

    root.traverse((child) {
      if (child is! three.Mesh) return;

      final name = child.name.toLowerCase();
      final useDoor = name.contains('door') || name.contains('drawer') || name.contains('panel');
      final color = useDoor ? doorColor : bodyColor;

      child.material = three.MeshStandardMaterial({
        'color': color,
        'roughness': 0.65,
        'metalness': 0.05,
        'transparent': !wireframe,
        'opacity': wireframe ? 1.0 : 0.92,
        'wireframe': wireframe,
      });
    });
  }

  /// 测试用：清空模板缓存。
  static void clearCacheForTesting() {
    _templateCache.clear();
    _loading.clear();
  }
}

/// 与 [FurnitureMeshFactory.dimensionsKey] 共享的 key 生成（避免循环依赖）。
abstract final class FurnitureMeshFactoryDimensions {
  static String key(Cabinet cabinet, {String meshSource = 'procedural'}) =>
      '$meshSource:${cabinet.modelId}:'
      '${cabinet.dimensions.width}x${cabinet.dimensions.height}x${cabinet.dimensions.depth}'
      ':${cabinet.materials.bodyMaterialCode}:${cabinet.materials.doorMaterialCode}'
      ':${cabinet.type.name}:${cabinet.boards.length}';
}
