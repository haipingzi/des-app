import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/quotation.dart';

/// 报价历史紧凑列表（客户详情、设计页侧栏复用）。
class QuotationHistoryPreview extends StatelessWidget {
  const QuotationHistoryPreview({
    super.key,
    required this.history,
    this.maxEntries = 3,
    this.currentTotal,
    this.showTrigger = false,
  });

  final List<QuotationHistoryEntry> history;
  final int maxEntries;
  final double? currentTotal;
  final bool showTrigger;

  static String triggerLabel(String trigger) => switch (trigger) {
        'pdf' => '导出 PDF',
        'ordered' => '确认下单',
        'manual' => '手动保存',
        _ => trigger,
      };

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();

    final sorted = [...history]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    final recent = sorted.take(maxEntries).toList();
    final dateFmt = DateFormat('MM-dd HH:mm');
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.outline,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in recent)
          _HistoryRow(
            entry: entry,
            dateFmt: dateFmt,
            style: style,
            currentTotal: currentTotal,
            showTrigger: showTrigger,
          ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.entry,
    required this.dateFmt,
    required this.style,
    required this.currentTotal,
    required this.showTrigger,
  });

  final QuotationHistoryEntry entry;
  final DateFormat dateFmt;
  final TextStyle? style;
  final double? currentTotal;
  final bool showTrigger;

  @override
  Widget build(BuildContext context) {
    final delta = currentTotal != null ? currentTotal! - entry.result.total : null;
    final trigger = showTrigger ? '${QuotationHistoryPreview.triggerLabel(entry.trigger)} · ' : '';

    return Row(
      children: [
        Expanded(
          child: Text(
            '¥${entry.result.total.toStringAsFixed(0)} · $trigger${dateFmt.format(entry.savedAt)}',
            style: style,
          ),
        ),
        if (delta != null && delta.abs() > 0.5)
          Text(
            '${delta >= 0 ? '+' : ''}¥${delta.toStringAsFixed(0)}',
            style: style?.copyWith(
              color: delta > 0
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}
