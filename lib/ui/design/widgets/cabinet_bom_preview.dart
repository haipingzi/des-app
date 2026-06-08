import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/quotation.dart';
import '../../../providers/business_providers.dart';
import '../../../services/bom_grouping.dart';

/// 设计页侧栏 BOM 按柜体分组预览，选中柜体时高亮对应分组。
class CabinetBomPreview extends ConsumerStatefulWidget {
  const CabinetBomPreview({super.key, this.selectedCabinetId});

  final String? selectedCabinetId;

  @override
  ConsumerState<CabinetBomPreview> createState() => _CabinetBomPreviewState();
}

class _CabinetBomPreviewState extends ConsumerState<CabinetBomPreview> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final quotation = ref.watch(quotationProvider).valueOrNull;
    if (quotation == null || quotation.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 0);
    final groups = BomGrouping.byCabinet(quotation.items);
    final selectedId = widget.selectedCabinetId;

    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.list_alt_outlined),
            title: const Text('BOM 预览'),
            subtitle: Text('${groups.length} 个柜体 · ${quotation.items.length} 项'),
            trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _expanded = !_expanded),
          ),
          if (_expanded)
            for (final entry in groups.entries)
              _CabinetBomGroupTile(
                label: entry.key,
                items: entry.value,
                currency: currency,
                highlighted: selectedId != null &&
                    entry.value.any((item) => item.cabinetId == selectedId),
              ),
        ],
      ),
    );
  }
}

class _CabinetBomGroupTile extends StatelessWidget {
  const _CabinetBomGroupTile({
    required this.label,
    required this.items,
    required this.currency,
    required this.highlighted,
  });

  final String label;
  final List<BOMItem> items;
  final NumberFormat currency;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtotal = BomGrouping.subtotalFor(items);

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: highlighted,
        key: ValueKey('$label-$highlighted'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        backgroundColor: highlighted ? scheme.primaryContainer.withOpacity(0.35) : null,
        leading: Icon(
          highlighted ? Icons.check_circle : Icons.inventory_2_outlined,
          size: 20,
          color: highlighted ? scheme.primary : scheme.outline,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: highlighted ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        trailing: Text(currency.format(subtotal), style: Theme.of(context).textTheme.labelLarge),
        children: items
            .map(
              (item) => ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(item.name, style: Theme.of(context).textTheme.bodySmall),
                trailing: Text(
                  currency.format(item.amount),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
