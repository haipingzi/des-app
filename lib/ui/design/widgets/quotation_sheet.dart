import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../providers/business_providers.dart';

class QuotationSheet extends ConsumerWidget {
  const QuotationSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotation = ref.watch(quotationProvider);
    final currency = NumberFormat.currency(locale: 'zh_CN', symbol: '¥', decimalDigits: 0);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: quotation.when(
            data: (result) {
              if (result == null) {
                return const Center(child: Text('请先添加柜体'));
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('报价明细', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: result.items.length,
                      itemBuilder: (context, index) {
                        final item = result.items[index];
                        return ListTile(
                          title: Text(item.name),
                          subtitle: Text(
                            '${item.quantity.toStringAsFixed(2)} ${item.unit} × '
                            '${currency.format(item.unitPrice)}',
                          ),
                          trailing: Text(currency.format(item.amount)),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  _SummaryRow(label: '小计', value: currency.format(result.subtotal)),
                  _SummaryRow(label: '折扣', value: '-${currency.format(result.discount)}'),
                  _SummaryRow(
                    label: '总计',
                    value: currency.format(result.total),
                    bold: true,
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
