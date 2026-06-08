import 'package:flutter/material.dart';

import '../../../domain/entities/cabinet.dart';
import 'material_picker.dart';

/// 选中柜体的材质快捷切换面板（无需打开完整编辑 Sheet）。
class CabinetMaterialQuickPanel extends StatelessWidget {
  const CabinetMaterialQuickPanel({
    super.key,
    required this.cabinet,
    required this.onCabinetChanged,
    this.onApplyToAll,
  });

  final Cabinet cabinet;
  final ValueChanged<Cabinet> onCabinetChanged;
  final VoidCallback? onApplyToAll;

  void _updateMaterials({
    String? bodyCode,
    String? doorCode,
  }) {
    final materials = MaterialAssignment(
      bodyMaterialCode: bodyCode ?? cabinet.materials.bodyMaterialCode,
      doorMaterialCode: doorCode ?? cabinet.materials.doorMaterialCode,
      handleCode: cabinet.materials.handleCode,
    );
    onCabinetChanged(
      cabinet.copyWith(materials: materials).withAppliedMaterials(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.palette_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '材质 · ${cabinet.type.label}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (onApplyToAll != null)
                  TextButton(
                    onPressed: onApplyToAll,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('应用到全部'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            MaterialPicker(
              compact: true,
              label: '柜体/侧板',
              selectedCode: cabinet.materials.bodyMaterialCode,
              onSelected: (code) => _updateMaterials(bodyCode: code),
            ),
            const SizedBox(height: 12),
            MaterialPicker(
              compact: true,
              label: '门板',
              selectedCode: cabinet.materials.doorMaterialCode,
              onSelected: (code) => _updateMaterials(doorCode: code),
            ),
          ],
        ),
      ),
    );
  }
}
