import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MaterialOption {
  const MaterialOption({
    required this.code,
    required this.label,
    required this.color,
  });

  final String code;
  final String label;
  final Color color;
}

/// 材质库：启动时从 assets/materials/catalog.json 加载，失败时使用内置默认值。
abstract final class MaterialCatalog {
  static List<MaterialOption> options = _defaults;
  static bool _loaded = false;

  static const _defaults = [
    MaterialOption(code: 'mdf_white_18mm', label: '白色颗粒板', color: Color(0xFFF5F5F5)),
    MaterialOption(code: 'mdf_oak_18mm', label: '橡木纹', color: Color(0xFFD4A574)),
    MaterialOption(code: 'mdf_walnut_18mm', label: '胡桃木纹', color: Color(0xFF6B4F3A)),
    MaterialOption(code: 'mdf_grey_18mm', label: '高级灰', color: Color(0xFF9E9E9E)),
    MaterialOption(code: 'back_board_5mm', label: '背板', color: Color(0xFFE0E0E0)),
  ];

  static Future<void> loadFromAssets() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString('assets/materials/catalog.json');
      final decoded = jsonDecode(raw) as List;
      options = decoded
          .cast<Map<String, dynamic>>()
          .map(
            (item) => MaterialOption(
              code: item['code'] as String,
              label: item['label'] as String,
              color: _parseColor(item['color'] as String),
            ),
          )
          .toList();
      _loaded = true;
    } catch (_) {
      options = _defaults;
    }
  }

  static Color _parseColor(String hex) {
    final value = hex.replaceFirst('#', '');
    final intColor = int.parse(value, radix: 16);
    if (value.length == 6) return Color(0xFF000000 | intColor);
    return Color(intColor);
  }

  static MaterialOption? find(String code) {
    for (final option in options) {
      if (option.code == code) return option;
    }
    return null;
  }

  static int colorHexFor(String code) {
    final color = find(code)?.color;
    if (color == null) return 0xFFD4A574;
    return ((color.r * 255).round() << 16) |
        ((color.g * 255).round() << 8) |
        (color.b * 255).round();
  }
}
