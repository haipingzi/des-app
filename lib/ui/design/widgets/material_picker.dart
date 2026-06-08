import 'package:flutter/material.dart';

import '../../../domain/catalog/material_catalog.dart';

/// 材质 ChoiceChip 选择器（柜体编辑 / 侧栏快捷切换复用）。
class MaterialPicker extends StatelessWidget {
  const MaterialPicker({
    super.key,
    required this.selectedCode,
    required this.onSelected,
    this.label = '柜体材质',
    this.compact = false,
  });

  final String selectedCode;
  final ValueChanged<String> onSelected;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final chips = MaterialCatalog.options
        .where((m) => m.code != 'back_board_5mm')
        .map(
          (option) => ChoiceChip(
            label: Text(option.label),
            selected: selectedCode == option.code,
            avatar: CircleAvatar(backgroundColor: option.color, radius: compact ? 8 : 12),
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onSelected: (_) => onSelected(option.code),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
      ],
    );
  }
}
