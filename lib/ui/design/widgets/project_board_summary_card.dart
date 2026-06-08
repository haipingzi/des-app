import 'package:flutter/material.dart';

import '../../../domain/entities/cabinet.dart';
import '../../../services/board_stats.dart';

/// 方案级板件汇总卡片。
class ProjectBoardSummaryCard extends StatelessWidget {
  const ProjectBoardSummaryCard({super.key, required this.cabinets});

  final List<Cabinet> cabinets;

  @override
  Widget build(BuildContext context) {
    if (cabinets.isEmpty) return const SizedBox.shrink();

    final totals = BoardStats.projectTotals(cabinets);
    final hardwareCount = cabinets.fold<int>(0, (sum, c) => sum + c.hardware.length);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.summarize_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text('方案板件汇总', style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              BoardStats.summarizeProject(cabinets),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...totals.entries.map(
                  (e) => Chip(
                    label: Text('${e.key.label} ${e.value}'),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                Chip(
                  label: Text('五金 $hardwareCount'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
