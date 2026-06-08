import 'dart:convert';

import '../data/local/app_database.dart';
import '../domain/catalog/material_preset_catalog.dart';
import '../domain/entities/cabinet.dart';
import '../domain/entities/enums.dart';

/// 用户自定义材质预设持久化（Drift app_preferences）。
class MaterialPresetStore {
  MaterialPresetStore(this._db);

  static const preferenceKey = 'custom_material_presets';
  static const lastPresetIdKey = 'last_material_preset_id';
  static const maxCustomPresets = 10;

  final AppDatabase _db;

  Future<List<MaterialPreset>> load() async {
    final raw = await _db.getPreference(preferenceKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .cast<Map<String, dynamic>>()
          .map(MaterialPreset.fromJson)
          .where((p) => p.isCustom)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAll(List<MaterialPreset> presets) async {
    final custom = presets.where((p) => p.isCustom).take(maxCustomPresets).toList();
    await _db.setPreference(
      preferenceKey,
      jsonEncode(custom.map((p) => p.toJson()).toList()),
    );
    MaterialPresetCatalog.setCustomPresets(custom);
  }

  Future<MaterialPreset> add(MaterialPreset preset) async {
    final all = await load();
    if (all.length >= maxCustomPresets) {
      throw StateError('最多保存 $maxCustomPresets 个自定义预设');
    }
    all.add(preset);
    await saveAll(all);
    return preset;
  }

  Future<void> remove(String id) async {
    final all = await load()..removeWhere((p) => p.id == id);
    await saveAll(all);
  }

  Future<String?> getLastPresetId() => _db.getPreference(lastPresetIdKey);

  Future<void> setLastPresetId(String id) =>
      _db.setPreference(lastPresetIdKey, id);

  Future<MaterialPreset?> getLastPreset() async {
    final id = await getLastPresetId();
    if (id == null) return null;
    return MaterialPresetCatalog.find(id);
  }

  /// 为新柜体解析材质：优先继承方案内已有柜体，否则应用上次选中的预设。
  static Cabinet prepareNewCabinet({
    required Cabinet cabinet,
    required List<Cabinet> existingInProject,
    MaterialPreset? lastPreset,
  }) {
    if (existingInProject.isNotEmpty) {
      return _applyMaterials(cabinet, existingInProject.first.materials);
    }
    if (lastPreset != null) {
      return lastPreset.applyTo(cabinet);
    }
    return cabinet;
  }

  static Cabinet _applyMaterials(Cabinet cabinet, MaterialAssignment materials) {
    return cabinet
        .copyWith(
          materials: materials,
          hardware: cabinet.hardware
              .map(
                (h) => h.type == HardwareType.handle
                    ? h.copyWith(code: materials.handleCode)
                    : h,
              )
              .toList(),
        )
        .withAppliedMaterials();
  }
}
