import 'package:flutter/material.dart';

import '../../../domain/entities/design_project.dart';
import '../../common/quotation_history_preview.dart';

/// 设计页侧栏报价历史卡片。
class QuotationHistoryCard extends StatelessWidget {
  const QuotationHistoryCard({
    super.key,
    required this.project,
    this.currentTotal,
    this.onViewAll,
  });

  final DesignProject project;
  final double? currentTotal;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    if (project.quotationHistory.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('报价历史', style: Theme.of(context).textTheme.titleSmall),
                ),
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('全部'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            QuotationHistoryPreview(
              history: project.quotationHistory,
              maxEntries: 3,
              currentTotal: currentTotal,
              showTrigger: true,
            ),
          ],
        ),
      ),
    );
  }
}
