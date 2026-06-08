import 'dart:math' as math;

import '../../domain/entities/cabinet.dart';

/// 正交视图下根据世界坐标选中柜体（OBB 命中，取最近中心）。
abstract final class CabinetPicker {
  static String? pickAt({
    required double worldX,
    required double worldY,
    required List<Cabinet> cabinets,
    required Map<String, ({double x, double y})> positions,
    Map<String, double>? rotationsY,
  }) {
    String? bestId;
    var bestDist = double.infinity;

    for (final cabinet in cabinets) {
      final pos = positions[cabinet.id];
      if (pos == null) continue;

      final halfW = cabinet.dimensions.width / 2000;
      final halfH = cabinet.dimensions.height / 2000;
      final halfD = cabinet.dimensions.depth / 2000;
      final rotY = rotationsY?[cabinet.id] ?? cabinet.rotation.y;
      final cosR = math.cos(rotY).abs();
      final sinR = math.sin(rotY).abs();
      final halfExtentX = halfW * cosR + halfD * sinR;

      if (worldX < pos.x - halfExtentX ||
          worldX > pos.x + halfExtentX ||
          worldY < pos.y - halfH ||
          worldY > pos.y + halfH) {
        continue;
      }

      final dist = (worldX - pos.x).abs() + (worldY - pos.y).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestId = cabinet.id;
      }
    }

    return bestId;
  }

  static ({double x, double y}) screenToWorld({
    required double localX,
    required double localY,
    required double canvasWidth,
    required double canvasHeight,
    required double worldWidth,
    required double worldHeight,
  }) {
    final worldX = (localX / canvasWidth - 0.5) * worldWidth;
    final worldY = (0.5 - localY / canvasHeight) * worldHeight;
    return (x: worldX, y: worldY);
  }
}
