import 'dart:collection';

import '../domain/entities/quotation.dart';

/// 将 BOM 明细按柜体分组。
abstract final class BomGrouping {
  static LinkedHashMap<String, List<BOMItem>> byCabinet(List<BOMItem> items) {
    final map = LinkedHashMap<String, List<BOMItem>>();
    for (final item in items) {
      final key = item.cabinetLabel.isNotEmpty ? item.cabinetLabel : '未分组';
      map.putIfAbsent(key, () => []).add(item);
    }
    return map;
  }

  static double subtotalFor(List<BOMItem> items) =>
      items.fold<double>(0, (sum, item) => sum + item.amount);
}
