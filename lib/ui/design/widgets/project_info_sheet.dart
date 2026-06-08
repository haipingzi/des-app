import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/design_project.dart';
import '../../../domain/entities/cabinet.dart';
import '../../../domain/entities/vector3.dart';

/// 房间尺寸与设计备注编辑。
class ProjectInfoSheet extends StatefulWidget {
  const ProjectInfoSheet({
    super.key,
    required this.project,
    required this.onSave,
  });

  final DesignProject project;
  final ValueChanged<DesignProject> onSave;

  @override
  State<ProjectInfoSheet> createState() => _ProjectInfoSheetState();
}

class _ProjectInfoSheetState extends State<ProjectInfoSheet> {
  late double _roomW;
  late double _roomH;
  late double _roomD;
  late List<DesignNote> _notes;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final room = widget.project.roomDimensions ?? CabinetDimensions.defaultWardrobe();
    _roomW = room.width;
    _roomH = room.height;
    _roomD = room.depth;
    _notes = List.of(widget.project.notes);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _addNote() {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    const uuid = Uuid();
    setState(() {
      _notes.add(DesignNote(id: uuid.v4(), text: text, anchor: const Vector3()));
      _noteController.clear();
    });
  }

  void _removeNote(String id) {
    setState(() => _notes.removeWhere((n) => n.id == id));
  }

  void _save() {
    widget.onSave(
      widget.project.copyWith(
        roomDimensions: CabinetDimensions(width: _roomW, height: _roomH, depth: _roomD),
        notes: _notes,
      ),
    );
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
            Text('方案信息', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text('房间尺寸（mm）', style: Theme.of(context).textTheme.titleSmall),
            _slider('宽', _roomW, 2000, 8000, (v) => setState(() => _roomW = v)),
            _slider('高', _roomH, 2200, 3500, (v) => setState(() => _roomH = v)),
            _slider('深', _roomD, 2000, 10000, (v) => setState(() => _roomD = v)),
            const SizedBox(height: 16),
            Text('设计备注', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            ..._notes.map(
              (note) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(note.text),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => _removeNote(note.id),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(hintText: '添加备注…'),
                    onSubmitted: (_) => _addNote(),
                  ),
                ),
                IconButton(onPressed: _addNote, icon: const Icon(Icons.add)),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label：${value.round()}'),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: ((max - min) / 100).round(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
