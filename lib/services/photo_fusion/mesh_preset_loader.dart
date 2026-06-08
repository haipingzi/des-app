import 'dart:convert';

import 'package:flutter/services.dart';

/// JSON 定义的附加 mesh 部件（顶线、踢脚等），相对柜体尺寸缩放。
class MeshPresetPart {
  const MeshPresetPart({
    required this.id,
    required this.wRatio,
    required this.hMm,
    required this.dRatio,
    required this.yRatioFromBottom,
    this.materialRole = 'body',
  });

  final String id;
  final double wRatio;
  final double hMm;
  final double dRatio;
  /// 部件中心相对柜体高度比例（0=底部，1=顶部）。
  final double yRatioFromBottom;
  final String materialRole;

  factory MeshPresetPart.fromJson(Map<String, dynamic> json) => MeshPresetPart(
        id: json['id'] as String? ?? 'part',
        wRatio: (json['wRatio'] as num?)?.toDouble() ?? 1,
        hMm: (json['hMm'] as num?)?.toDouble() ?? 18,
        dRatio: (json['dRatio'] as num?)?.toDouble() ?? 1,
        yRatioFromBottom: (json['yRatioFromBottom'] as num?)?.toDouble() ?? 0.5,
        materialRole: json['materialRole'] as String? ?? 'body',
      );
}

class MeshPreset {
  const MeshPreset({required this.modelId, required this.parts});

  final String modelId;
  final List<MeshPresetPart> parts;

  factory MeshPreset.fromJson(Map<String, dynamic> json) => MeshPreset(
        modelId: json['modelId'] as String,
        parts: (json['parts'] as List? ?? [])
            .cast<Map<String, dynamic>>()
            .map(MeshPresetPart.fromJson)
            .toList(),
      );
}

/// 从 assets/models/{modelId}.json 加载 mesh 预设。
abstract final class MeshPresetLoader {
  static final _cache = <String, MeshPreset>{};

  static const _knownModelIds = [
    'wardrobe_basic',
    'bookcase_basic',
    'tv_stand_basic',
    'cabinet_basic',
    'generic_basic',
  ];

  static Future<void> loadKnownPresets() async {
    for (final id in _knownModelIds) {
      await _loadOne(id);
    }
  }

  static MeshPreset? presetFor(String modelId) => _cache[modelId];

  static Future<void> _loadOne(String modelId) async {
    if (_cache.containsKey(modelId)) return;
    try {
      final raw = await rootBundle.loadString('assets/models/$modelId.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _cache[modelId] = MeshPreset.fromJson(json);
    } catch (_) {
      // 无预设文件时使用程序化几何
    }
  }
}
