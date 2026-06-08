import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/cabinet.dart';
import '../../domain/entities/enums.dart';
import 'material_catalog.dart';

/// 方案级材质预设（柜体 + 门板 + 拉手组合）。
class MaterialPreset {
  const MaterialPreset({
    required this.id,
    required this.label,
    required this.bodyMaterialCode,
    required this.doorMaterialCode,
    required this.handleCode,
  });

  final String id;
  final String label;
  final String bodyMaterialCode;
  final String doorMaterialCode;
  final String handleCode;

  factory MaterialPreset.fromJson(Map<String, dynamic> json) => MaterialPreset(
        id: json['id'] as String,
        label: json['label'] as String,
        bodyMaterialCode: json['bodyMaterialCode'] as String,
        doorMaterialCode: json['doorMaterialCode'] as String,
        handleCode: json['handleCode'] as String? ?? 'handle_modern_silver',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'bodyMaterialCode': bodyMaterialCode,
        'doorMaterialCode': doorMaterialCode,
        'handleCode': handleCode,
      };

  bool get isCustom => id.startsWith('user_');

  factory MaterialPreset.fromAssignment({
    required String id,
    required String label,
    required MaterialAssignment materials,
  }) =>
      MaterialPreset(
        id: id,
        label: label,
        bodyMaterialCode: materials.bodyMaterialCode,
        doorMaterialCode: materials.doorMaterialCode,
        handleCode: materials.handleCode,
      );

  factory MaterialPreset.fromCabinetMaterials(String label, MaterialAssignment materials) {
    return MaterialPreset.fromAssignment(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      label: label,
      materials: materials,
    );
  }

  MaterialAssignment toAssignment() => MaterialAssignment(
        bodyMaterialCode: bodyMaterialCode,
        doorMaterialCode: doorMaterialCode,
        handleCode: handleCode,
      );

  /// 将预设应用到单个柜体（同步板件材质与拉手五金）。
  Cabinet applyTo(Cabinet cabinet) {
    final materials = toAssignment();
    return cabinet
        .copyWith(
          materials: materials,
          hardware: cabinet.hardware
              .map(
                (h) => h.type == HardwareType.handle ? h.copyWith(code: handleCode) : h,
              )
              .toList(),
        )
        .withAppliedMaterials();
  }

  /// 批量应用到方案内全部柜体。
  List<Cabinet> applyToAll(List<Cabinet> cabinets) =>
      cabinets.map(applyTo).toList();

  /// 预览色：优先取门板色，其次柜体色。
  Color? get previewColor =>
      MaterialCatalog.find(doorMaterialCode)?.color ??
      MaterialCatalog.find(bodyMaterialCode)?.color;
}

/// 从 assets/materials/presets.json 加载材质预设。
abstract final class MaterialPresetCatalog {
  static List<MaterialPreset> _builtin = _defaults;
  static List<MaterialPreset> _custom = [];
  static bool _assetsLoaded = false;

  static List<MaterialPreset> get presets => [..._builtin, ..._custom];

  static const _defaults = [
    MaterialPreset(
      id: 'classic_white',
      label: '经典白',
      bodyMaterialCode: 'mdf_white_18mm',
      doorMaterialCode: 'mdf_white_18mm',
      handleCode: 'handle_modern_silver',
    ),
    MaterialPreset(
      id: 'warm_oak',
      label: '暖橡木',
      bodyMaterialCode: 'mdf_oak_18mm',
      doorMaterialCode: 'mdf_oak_18mm',
      handleCode: 'handle_modern_silver',
    ),
  ];

  static Future<void> loadFromAssets() async {
    if (_assetsLoaded) return;
    try {
      final raw = await rootBundle.loadString('assets/materials/presets.json');
      final decoded = jsonDecode(raw) as List;
      _builtin = decoded
          .cast<Map<String, dynamic>>()
          .map(MaterialPreset.fromJson)
          .toList();
      _assetsLoaded = true;
    } catch (_) {
      _builtin = _defaults;
    }
  }

  static void setCustomPresets(List<MaterialPreset> custom) {
    _custom = custom.where((p) => p.isCustom).toList();
  }

  static MaterialPreset? find(String id) {
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}
