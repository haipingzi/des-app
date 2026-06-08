import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/entities/design_project.dart';
import '../domain/entities/quotation.dart';
import 'pdf_quotation_builder.dart';

class PdfQuotationService {
  Future<File> generate({
    required DesignProject project,
    required QuotationResult quotation,
    String? clientName,
  }) async {
    final pdf = pw.Document();
    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 0);
    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              project.title ?? '定制家具报价单',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('生成时间：$dateStr'),
          if (clientName != null && clientName.isNotEmpty) pw.Text('客户：$clientName'),
          pw.Text('柜体数量：${project.cabinets.length}'),
          if (project.roomDimensions != null) ...[
            pw.Text(
              '房间尺寸：${project.roomDimensions!.width.toInt()} × '
              '${project.roomDimensions!.height.toInt()} × '
              '${project.roomDimensions!.depth.toInt()} mm',
            ),
          ],
          if (project.notes.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text('设计备注：'),
            ...project.notes.map((n) => pw.Bullet(text: n.text)),
          ],
          pw.SizedBox(height: 24),
          ...PdfQuotationBuilder.buildGroupedSections(
            quotation: quotation,
            currency: currency,
            cell: _cell,
          ),
          pw.SizedBox(height: 24),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('小计：${currency.format(quotation.subtotal)}'),
                  pw.Text('折扣：-${currency.format(quotation.discount)}'),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    '总计：${currency.format(quotation.total)}',
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(dir.path, 'quotation_${project.id}_${DateTime.now().millisecondsSinceEpoch}.pdf'),
    );
    await file.writeAsBytes(bytes);
    return file;
  }

  pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
      ),
    );
  }
}
