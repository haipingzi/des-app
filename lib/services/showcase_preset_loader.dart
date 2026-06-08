import 'package:uuid/uuid.dart';

import '../domain/entities/cabinet.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/vector3.dart';

/// 从案例 [modelSnapshot] 解析预置柜体配置。
class ShowcasePresetLoader {
  static List<Cabinet> cabinetsFromSnapshot(Map<String, dynamic> snapshot) {
    if (snapshot.isEmpty) return [];

    final typeName = snapshot['cabinetType'] as String?;
    if (typeName == null) return [];

    final type = _parseType(typeName);
    if (type == null) return [];

    final count = ((snapshot['count'] as num?) ?? 1).toInt().clamp(1, 6);
    final spacing = ((snapshot['spacing'] as num?) ?? 0.25).toDouble();
    final customDims = _dimensionsFromSnapshot(snapshot);
    final customMaterials = _materialsFromSnapshot(snapshot);
    const uuid = Uuid();

    return List.generate(count, (i) {
      final id = uuid.v4();
      var cabinet = Cabinet.defaultForType(id: id, type: type);

      if (customDims != null) {
        cabinet = cabinet.withDimensions(customDims);
      }
      if (customMaterials != null) {
        cabinet = cabinet.copyWith(materials: customMaterials).withAppliedMaterials();
      }

      return cabinet.copyWith(position: Vector3(x: i * spacing));
    });
  }

  static String describeSnapshot(Map<String, dynamic> snapshot) {
    if (snapshot.isEmpty) return '无预置柜体';

    final typeName = snapshot['cabinetType'] as String?;
    if (typeName == null) return '无预置柜体';

    final type = _parseType(typeName);
    if (type == null) return '无预置柜体';

    final count = ((snapshot['count'] as num?) ?? 1).toInt();
    final dims = _dimensionsFromSnapshot(snapshot);
    final typeLabel = count > 1 ? '${type.label} × $count' : type.label;

    if (dims == null) return typeLabel;
    return '$typeLabel · ${dims.width.toInt()}×${dims.height.toInt()}×${dims.depth.toInt()} mm';
  }

  static CabinetType? _parseType(String typeName) {
    for (final t in CabinetType.values) {
      if (t.name == typeName) return t;
    }
    return null;
  }

  static CabinetDimensions? _dimensionsFromSnapshot(Map<String, dynamic> snapshot) {
    final raw = snapshot['dimensions'];
    if (raw is! Map) return null;

    final width = (raw['width'] as num?)?.toDouble();
    final height = (raw['height'] as num?)?.toDouble();
    final depth = (raw['depth'] as num?)?.toDouble();
    if (width == null || height == null || depth == null) return null;

    return CabinetDimensions(width: width, height: height, depth: depth);
  }

  static MaterialAssignment? _materialsFromSnapshot(Map<String, dynamic> snapshot) {
    final raw = snapshot['materials'];
    if (raw is! Map) return null;

    return MaterialAssignment(
      bodyMaterialCode: raw['bodyMaterialCode'] as String? ?? 'mdf_white_18mm',
      doorMaterialCode: raw['doorMaterialCode'] as String? ?? 'mdf_white_18mm',
      handleCode: raw['handleCode'] as String? ?? 'handle_modern_silver',
    );
  }
}
