import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/entities/quotation.dart';
import 'bom_grouping.dart';

/// 构建按柜体分组的 PDF 表格行。
abstract final class PdfQuotationBuilder {
  static List<pw.Widget> buildGroupedSections({
    required QuotationResult quotation,
    required NumberFormat currency,
    required pw.Widget Function(String text, {bool bold}) cell,
  }) {
    final sections = <pw.Widget>[];
    final groups = BomGrouping.byCabinet(quotation.items);

    for (final entry in groups.entries) {
      sections.addAll([
        pw.SizedBox(height: 16),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              entry.key,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('小计 ${currency.format(BomGrouping.subtotalFor(entry.value))}'),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey300),
              children: [
                cell('项目', bold: true),
                cell('数量', bold: true),
                cell('单位', bold: true),
                cell('单价', bold: true),
                cell('金额', bold: true),
              ],
            ),
            ...entry.value.map(
              (item) => pw.TableRow(
                children: [
                  cell(item.name),
                  cell(item.quantity.toStringAsFixed(2)),
                  cell(item.unit),
                  cell(currency.format(item.unitPrice)),
                  cell(item.amount.toStringAsFixed(0)),
                ],
              ),
            ),
          ],
        ),
      ]);
    }

    return sections;
  }
}
