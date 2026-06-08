import 'package:flutter/material.dart';

import '../../../domain/catalog/hardware_catalog.dart';
import '../../../domain/entities/cabinet.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/vector3.dart';
import 'material_picker.dart';

class CabinetEditorSheet extends StatefulWidget {
  const CabinetEditorSheet({
    super.key,
    required this.cabinet,
    required this.onSave,
  });

  final Cabinet cabinet;
  final ValueChanged<Cabinet> onSave;

  @override
  State<CabinetEditorSheet> createState() => _CabinetEditorSheetState();
}

class _CabinetEditorSheetState extends State<CabinetEditorSheet> {
  late CabinetType _type;
  late double _width;
  late double _height;
  late double _depth;
  late String _bodyMaterial;
  late String _doorMaterial;
  late String _handleCode;

  @override
  void initState() {
    super.initState();
    _type = widget.cabinet.type;
    _width = widget.cabinet.dimensions.width;
    _height = widget.cabinet.dimensions.height;
    _depth = widget.cabinet.dimensions.depth;
    _bodyMaterial = widget.cabinet.materials.bodyMaterialCode;
    _doorMaterial = widget.cabinet.materials.doorMaterialCode;
    _handleCode = widget.cabinet.materials.handleCode;
  }

  void _save() {
    final dims = CabinetDimensions(width: _width, height: _height, depth: _depth);
    final materials = MaterialAssignment(
      bodyMaterialCode: _bodyMaterial,
      doorMaterialCode: _doorMaterial,
      handleCode: _handleCode,
    );

    final dimsChanged = dims != widget.cabinet.dimensions;
    final typeChanged = _type != widget.cabinet.type;

    var updated = widget.cabinet.copyWith(
      type: _type,
      modelId: Cabinet.modelIdForType(_type),
      dimensions: dims,
      materials: materials,
      hardware: widget.cabinet.hardware
          .map(
            (h) => h.type == HardwareType.handle ? h.copyWith(code: _handleCode) : h,
          )
          .toList(),
    );

    if (dimsChanged || typeChanged) {
      updated = updated.copyWith(
        boards: Cabinet.defaultBoardsFor(
          id: widget.cabinet.id,
          dims: dims,
          type: _type,
          materials: materials,
        ),
        hardware: Cabinet.defaultHardware(widget.cabinet.id, _type)
            .map(
              (h) => h.type == HardwareType.handle ? h.copyWith(code: _handleCode) : h,
            )
            .toList(),
      );
    }

    widget.onSave(updated.withAppliedMaterials());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('编辑柜体', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            DropdownButtonFormField<CabinetType>(
              value: _type,
              decoration: const InputDecoration(labelText: '柜体类型'),
              items: CabinetType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 16),
            _DimensionSlider(
              label: '宽度 (mm)',
              value: _width,
              min: 600,
              max: 3600,
              onChanged: (v) => setState(() => _width = v),
            ),
            _DimensionSlider(
              label: '高度 (mm)',
              value: _height,
              min: 400,
              max: 2800,
              onChanged: (v) => setState(() => _height = v),
            ),
            _DimensionSlider(
              label: '深度 (mm)',
              value: _depth,
              min: 300,
              max: 800,
              onChanged: (v) => setState(() => _depth = v),
            ),
            const SizedBox(height: 16),
            MaterialPicker(
              label: '柜体/侧板材质',
              selectedCode: _bodyMaterial,
              onSelected: (code) => setState(() => _bodyMaterial = code),
            ),
            const SizedBox(height: 16),
            MaterialPicker(
              label: '门板材质',
              selectedCode: _doorMaterial,
              onSelected: (code) => setState(() => _doorMaterial = code),
            ),
            const SizedBox(height: 16),
            Text('拉手', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: HardwareCatalog.forType(HardwareType.handle)
                  .map(
                    (h) => ChoiceChip(
                      label: Text(h.label),
                      selected: _handleCode == h.code,
                      onSelected: (_) => setState(() => _handleCode = h.code),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }
}

class _DimensionSlider extends StatelessWidget {
  const _DimensionSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label：${value.round()}'),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: ((max - min) / 50).round(),
          label: value.round().toString(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
