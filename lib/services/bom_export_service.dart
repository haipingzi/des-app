import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/entities/cabinet.dart';
import '../domain/entities/quotation.dart';
import 'bom_grouping.dart';
import 'board_stats.dart';

/// 将报价 BOM 导出为 CSV 文本文件。
class BomExportService {
  String toCsv({
    required QuotationResult quotation,
    String? projectTitle,
    String? clientName,
    List<Cabinet>? cabinets,
  }) {
    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 2);
    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(quotation.calculatedAt);
    final buffer = StringBuffer()
      ..writeln('定制家具 BOM')
      ..writeln('方案,${projectTitle ?? '未命名'}')
      ..writeln('客户,${clientName ?? '未关联'}')
      ..writeln('生成时间,$dateStr');

    if (cabinets != null && cabinets.isNotEmpty) {
      buffer
        ..writeln('板件汇总,${BoardStats.summarizeProject(cabinets)}')
        ..writeln('柜体数量,${cabinets.length}');
    }

    buffer
      ..writeln()
      ..writeln('柜体,项目,物料编码,数量,单位,单价,金额');

    final groups = BomGrouping.byCabinet(quotation.items);
    for (final entry in groups.entries) {
      for (final item in entry.value) {
        buffer.writeln(
          '${_escape(entry.key)},'
          '${_escape(item.name)},'
          '${_escape(item.materialCode)},'
          '${item.quantity.toStringAsFixed(2)},'
          '${_escape(item.unit)},'
          '${item.unitPrice.toStringAsFixed(2)},'
          '${item.amount.toStringAsFixed(2)}',
        );
      }
      buffer.writeln(
        '${_escape(entry.key)},小计,,,,${BomGrouping.subtotalFor(entry.value).toStringAsFixed(2)}',
      );
      buffer.writeln();
    }

    buffer
      ..writeln()
      ..writeln('小计,${quotation.subtotal.toStringAsFixed(2)}')
      ..writeln('折扣,-${quotation.discount.toStringAsFixed(2)}')
      ..writeln('总计,${quotation.total.toStringAsFixed(2)}')
      ..writeln('总计(格式化),${currency.format(quotation.total)}');

    return buffer.toString();
  }

  Future<File> writeCsvFile({
    required QuotationResult quotation,
    required String projectId,
    String? projectTitle,
    String? clientName,
    List<Cabinet>? cabinets,
  }) async {
    final content = toCsv(
      quotation: quotation,
      projectTitle: projectTitle,
      clientName: clientName,
      cabinets: cabinets,
    );
    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(dir.path, 'bom_${projectId}_${DateTime.now().millisecondsSinceEpoch}.csv'),
    );
    await file.writeAsString(content);
    return file;
  }

  static String _escape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
