import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/catalog/material_catalog.dart';
import '../../../domain/catalog/material_preset_catalog.dart';
import '../../../domain/entities/cabinet.dart';
import '../../../providers/repository_providers.dart';

/// 方案级材质预设快捷栏：内置 + 用户自定义，一键应用到全部柜体。
class MaterialPresetBar extends ConsumerStatefulWidget {
  const MaterialPresetBar({
    super.key,
    required this.cabinets,
    required this.onApply,
    this.activePresetId,
  });

  final List<Cabinet> cabinets;
  final ValueChanged<MaterialPreset> onApply;
  final String? activePresetId;

  @override
  ConsumerState<MaterialPresetBar> createState() => _MaterialPresetBarState();
}

class _MaterialPresetBarState extends ConsumerState<MaterialPresetBar> {
  @override
  void initState() {
    super.initState();
    _reloadCustomPresets();
  }

  Future<void> _reloadCustomPresets() async {
    final store = ref.read(materialPresetStoreProvider);
    final custom = await store.load();
    if (mounted) {
      MaterialPresetCatalog.setCustomPresets(custom);
      setState(() {});
    }
  }

  String? _matchingPresetId() {
    if (widget.cabinets.isEmpty) return null;
    final first = widget.cabinets.first.materials;
    final allSame = widget.cabinets.every(
      (c) =>
          c.materials.bodyMaterialCode == first.bodyMaterialCode &&
          c.materials.doorMaterialCode == first.doorMaterialCode &&
          c.materials.handleCode == first.handleCode,
    );
    if (!allSame) return null;

    for (final preset in MaterialPresetCatalog.presets) {
      if (preset.bodyMaterialCode == first.bodyMaterialCode &&
          preset.doorMaterialCode == first.doorMaterialCode &&
          preset.handleCode == first.handleCode) {
        return preset.id;
      }
    }
    return null;
  }

  Future<void> _saveCurrentPreset() async {
    if (widget.cabinets.isEmpty) return;

    final materials = widget.cabinets.first.materials;
    final labelController = TextEditingController(
      text: _suggestLabel(materials),
    );

    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('保存材质预设'),
        content: TextField(
          controller: labelController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '预设名称',
            hintText: '例如：客户偏好灰橡木',
          ),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(context, labelController.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty || !mounted) return;

    try {
      final preset = MaterialPreset.fromCabinetMaterials(name, materials);
      await ref.read(materialPresetStoreProvider).add(preset);
      await _reloadCustomPresets();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已保存预设「$name」')),
        );
      }
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  String _suggestLabel(MaterialAssignment materials) {
    final body = MaterialCatalog.find(materials.bodyMaterialCode)?.label ?? '柜体';
    final door = MaterialCatalog.find(materials.doorMaterialCode)?.label ?? '门板';
    if (materials.bodyMaterialCode == materials.doorMaterialCode) return body;
    return '$body+$door';
  }

  Future<void> _deletePreset(MaterialPreset preset) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除预设'),
        content: Text('确定删除「${preset.label}」？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await ref.read(materialPresetStoreProvider).remove(preset.id);
    await _reloadCustomPresets();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已删除「${preset.label}」')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cabinets.isEmpty) return const SizedBox.shrink();

    final selectedId = widget.activePresetId ?? _matchingPresetId();
    final presets = MaterialPresetCatalog.presets;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.style_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('方案材质预设', style: Theme.of(context).textTheme.titleSmall),
                ),
                IconButton(
                  tooltip: '保存当前材质为预设',
                  icon: const Icon(Icons.bookmark_add_outlined),
                  onPressed: _saveCurrentPreset,
                ),
              ],
            ),
            if (presets.isEmpty)
              Text(
                '暂无预设，点击右上角保存当前材质',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presets.map((preset) {
                  final selected = selectedId == preset.id;
                  return FilterChip(
                    label: Text(preset.label),
                    selected: selected,
                    avatar: CircleAvatar(
                      backgroundColor: preset.previewColor ?? Colors.grey,
                      radius: 10,
                    ),
                    onSelected: (_) => widget.onApply(preset),
                    onDeleted: preset.isCustom ? () => _deletePreset(preset) : null,
                    deleteIcon: preset.isCustom ? const Icon(Icons.close, size: 16) : null,
                  );
                }).toList(),
              ),
              if (widget.cabinets.length <= 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '新建柜体将自动沿用方案材质或上次预设',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
