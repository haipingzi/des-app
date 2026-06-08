import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../services/board_stats.dart';
import '../../../domain/catalog/material_catalog.dart';
import '../../../domain/entities/cabinet.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/vector3.dart';

class BoardEditorSheet extends StatefulWidget {
  const BoardEditorSheet({
    super.key,
    required this.cabinet,
    required this.onSave,
  });

  final Cabinet cabinet;
  final ValueChanged<Cabinet> onSave;

  @override
  State<BoardEditorSheet> createState() => _BoardEditorSheetState();
}

class _BoardEditorSheetState extends State<BoardEditorSheet> {
  late List<Board> _boards;

  @override
  void initState() {
    super.initState();
    _boards = List.of(widget.cabinet.boards);
  }

  bool _isEditable(BoardType type) =>
      type == BoardType.shelf || type == BoardType.door;

  void _addShelf() {
    const uuid = Uuid();
    final dims = widget.cabinet.dimensions;
    setState(() {
      _boards.add(
        Board(
          id: uuid.v4(),
          type: BoardType.shelf,
          width: dims.width,
          height: dims.depth,
          thickness: 18,
          materialCode: widget.cabinet.materials.bodyMaterialCode,
          position: BoardPositionHelper.shelfY(
            dims,
            _boards.where((b) => b.type == BoardType.shelf).length,
          ),
          edgeType: BoardEdgeType.thin,
        ),
      );
    });
  }

  void _updateBoard(int index, Board board) {
    setState(() => _boards[index] = board);
  }

  void _removeBoard(String id) {
    setState(() => _boards.removeWhere((b) => b.id == id));
  }

  void _save() {
    widget.onSave(widget.cabinet.copyWith(boards: _boards).withAppliedMaterials());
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('板件版型', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            '${widget.cabinet.type.label} · ${_boards.length} 块板件',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            BoardStats.summarize(_boards),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 16),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _boards.length,
              itemBuilder: (context, index) {
                final board = _boards[index];
                return _BoardTile(
                  board: board,
                  editable: _isEditable(board.type),
                  onChanged: (updated) => _updateBoard(index, updated),
                  onDelete: _isEditable(board.type)
                      ? () => _removeBoard(board.id)
                      : null,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _addShelf,
            icon: const Icon(Icons.add),
            label: const Text('添加层板'),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text('保存板件')),
        ],
      ),
    );
  }
}

class _BoardTile extends StatefulWidget {
  const _BoardTile({
    required this.board,
    required this.editable,
    required this.onChanged,
    this.onDelete,
  });

  final Board board;
  final bool editable;
  final ValueChanged<Board> onChanged;
  final VoidCallback? onDelete;

  @override
  State<_BoardTile> createState() => _BoardTileState();
}

class _BoardTileState extends State<_BoardTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ListTile(
            title: Text('${board.type.label} · ${board.thickness.toInt()}mm'),
            subtitle: Text(
              '${board.width.toInt()}×${board.height.toInt()} mm · ${board.materialCode}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.editable)
                  IconButton(
                    icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                    onPressed: () => setState(() => _expanded = !_expanded),
                  ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: widget.onDelete,
                  ),
              ],
            ),
          ),
          if (_expanded && widget.editable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  _numField(
                    label: '宽度 (mm)',
                    value: board.width,
                    onChanged: (v) => widget.onChanged(board.copyWith(width: v)),
                  ),
                  _numField(
                    label: '高度/深度 (mm)',
                    value: board.height,
                    onChanged: (v) => widget.onChanged(board.copyWith(height: v)),
                  ),
                  _numField(
                    label: '厚度 (mm)',
                    value: board.thickness,
                    min: 5,
                    max: 25,
                    onChanged: (v) => widget.onChanged(board.copyWith(thickness: v)),
                  ),
                  DropdownButtonFormField<BoardEdgeType>(
                    value: board.edgeType ?? BoardEdgeType.none,
                    decoration: const InputDecoration(labelText: '封边'),
                    items: const [
                      DropdownMenuItem(value: BoardEdgeType.none, child: Text('无')),
                      DropdownMenuItem(value: BoardEdgeType.thin, child: Text('薄封边')),
                      DropdownMenuItem(value: BoardEdgeType.thick, child: Text('厚封边')),
                    ],
                    onChanged: (v) {
                      if (v != null) widget.onChanged(board.copyWith(edgeType: v));
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: MaterialCatalog.options
                        .where((m) => m.code != 'back_board_5mm')
                        .map(
                          (m) => ChoiceChip(
                            label: Text(m.label),
                            selected: board.materialCode == m.code,
                            onSelected: (_) =>
                                widget.onChanged(board.copyWith(materialCode: m.code)),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _numField({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    double min = 100,
    double max = 3600,
  }) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        SizedBox(
          width: 100,
          child: TextFormField(
            initialValue: value.toInt().toString(),
            keyboardType: TextInputType.number,
            onFieldSubmitted: (text) {
              final v = double.tryParse(text);
              if (v != null) onChanged(v.clamp(min, max));
            },
          ),
        ),
      ],
    );
  }
}

abstract final class BoardPositionHelper {
  static Vector3 shelfY(CabinetDimensions dims, int shelfIndex) {
    final spacing = dims.height / (shelfIndex + 2);
    return Vector3(y: spacing * (shelfIndex + 1));
  }
}
