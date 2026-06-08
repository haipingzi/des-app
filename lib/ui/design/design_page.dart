import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../domain/catalog/material_preset_catalog.dart';
import '../../domain/entities/cabinet.dart';
import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../providers/business_providers.dart';
import '../../providers/repository_providers.dart';
import '../../services/board_stats.dart';
import '../../services/material_preset_store.dart';
import '../../services/photo_fusion/gltf_model_loader.dart';
import '../../services/photo_fusion/scale_calibrator.dart';
import '../../services/photo_path_resolver.dart';
import '../common/client_picker_dialog.dart';
import '../common/project_status_chip.dart';
import 'widgets/project_board_summary_card.dart';
import 'widgets/cabinet_bom_preview.dart';
import 'widgets/project_info_sheet.dart';
import 'widgets/board_editor_sheet.dart';
import 'widgets/material_preset_bar.dart';
import 'widgets/cabinet_material_quick_panel.dart';
import 'widgets/cabinet_editor_sheet.dart';
import 'widgets/calibration_overlay.dart';
import 'widgets/perspective_correction_page.dart';
import 'widgets/photo_canvas.dart';
import 'widgets/quotation_history_card.dart';
import 'widgets/quotation_sheet.dart';

class DesignPage extends ConsumerStatefulWidget {
  const DesignPage({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends ConsumerState<DesignPage> {
  final _photoCanvasKey = GlobalKey<PhotoCanvasState>();
  final _calibrator = ScaleCalibrator();
  bool _wireframe = false;
  String? _selectedCabinetId;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(currentProjectIdProvider.notifier).state = widget.projectId;
    });
  }

  Future<void> _pickPhoto(DesignProject project, {bool replace = false}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍摄照片'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册选择'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picker = ImagePicker();
    final image = await picker.pickImage(source: source);
    if (image == null || !mounted) return;

    final correctedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => PerspectiveCorrectionPage(imagePath: image.path),
      ),
    );
    if (correctedPath == null) return;

    final updated = project.copyWith(
      photoPaths: [correctedPath],
      status: ProjectStatus.designed,
    );
    await ref.read(projectListProvider.notifier).save(updated);
    if (replace && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('现场照片已更新')),
      );
    }
  }

  Future<void> _addCabinet(DesignProject project, CabinetType type) async {
    const uuid = Uuid();
    final cabinetId = uuid.v4();
    var cabinet = Cabinet.defaultForType(id: cabinetId, type: type);

    final store = ref.read(materialPresetStoreProvider);
    final lastPreset = await store.getLastPreset();
    cabinet = MaterialPresetStore.prepareNewCabinet(
      cabinet: cabinet,
      existingInProject: project.cabinets,
      lastPreset: lastPreset,
    );

    final updated = project.copyWith(
      cabinets: [...project.cabinets, cabinet],
      status: ProjectStatus.designed,
    );
    await ref.read(projectListProvider.notifier).save(updated);
    setState(() => _selectedCabinetId = cabinetId);
  }

  Future<void> _duplicateCabinet(DesignProject project, Cabinet cabinet) async {
    const uuid = Uuid();
    final copy = cabinet.duplicateWithNewId(uuid.v4());
    final updated = project.copyWith(
      cabinets: [...project.cabinets, copy],
      status: ProjectStatus.designed,
    );
    await ref.read(projectListProvider.notifier).save(updated);
    setState(() => _selectedCabinetId = copy.id);
  }

  Future<void> _deleteCabinet(DesignProject project, String cabinetId) async {
    final updated = project.copyWith(
      cabinets: project.cabinets.where((c) => c.id != cabinetId).toList(),
    );
    await ref.read(projectListProvider.notifier).save(updated);
    if (_selectedCabinetId == cabinetId) {
      setState(() => _selectedCabinetId = null);
    }
  }

  Future<void> _updateCabinet(DesignProject project, Cabinet cabinet) async {
    final cabinets = project.cabinets.map((c) => c.id == cabinet.id ? cabinet : c).toList();
    await ref.read(projectListProvider.notifier).save(
          project.copyWith(cabinets: cabinets),
        );
  }

  Future<void> _applyMaterialPreset(DesignProject project, MaterialPreset preset) async {
    if (project.cabinets.isEmpty) return;

    final cabinets = preset.applyToAll(project.cabinets);
    await ref.read(projectListProvider.notifier).save(
          project.copyWith(cabinets: cabinets),
        );
    await ref.read(materialPresetStoreProvider).setLastPresetId(preset.id);

    if (_selectedCabinetId != null && mounted) {
      setState(() {});
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已应用「${preset.label}」到全部柜体')),
      );
    }
  }

  Future<void> _applyMaterialsToAll(DesignProject project, Cabinet source) async {
    final materials = source.materials;
    final cabinets = project.cabinets
        .map((c) => c.copyWith(materials: materials).withAppliedMaterials())
        .toList();
    await ref.read(projectListProvider.notifier).save(
          project.copyWith(cabinets: cabinets),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已将材质应用到全部柜体')),
      );
    }
  }

  Future<void> _linkClient(DesignProject project) async {
    final client = await showClientPickerDialog(context, ref);
    if (client == null) return;
    await ref.read(projectListProvider.notifier).save(
          project.copyWith(clientId: client.id, title: project.title ?? client.name),
        );
  }

  void _showAddCabinetSheet(DesignProject project) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('添加柜体', style: Theme.of(context).textTheme.titleMedium),
            ),
            ...CabinetType.values.map(
              (type) => ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(type.label),
                onTap: () {
                  Navigator.pop(context);
                  _addCabinet(project, type);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCalibrationDialog(String photoPath) async {
    final resolved = await PhotoPathResolver.resolve(photoPath);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => CalibrationOverlay(
        photoPath: resolved,
        onCalibrated: (pixelLength, realMeters) {
          _calibrator.calibrate(linePixelLength: pixelLength, realMeters: realMeters);
          _photoCanvasKey.currentState?.calibrateScale(pixelLength, realMeters);
          setState(() {});
        },
      ),
    );
  }

  void _showProjectInfo(DesignProject project) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProjectInfoSheet(
        project: project,
        onSave: (updated) => ref.read(projectListProvider.notifier).save(updated),
      ),
    );
  }

  void _showBoardEditor(DesignProject project, Cabinet cabinet) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BoardEditorSheet(
        cabinet: cabinet,
        onSave: (updated) => _updateCabinet(project, updated),
      ),
    );
  }

  void _showCabinetEditor(DesignProject project, Cabinet cabinet) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CabinetEditorSheet(
        cabinet: cabinet,
        onSave: (updated) => _updateCabinet(project, updated),
      ),
    );
  }

  void _showQuotationSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QuotationSheet(),
    );
  }

  Future<void> _exportScreenshot(DesignProject project) async {
    setState(() => _exporting = true);
    try {
      final bytes = await _photoCanvasKey.currentState?.captureScreenshot();
      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('截图失败，请稍后重试')),
          );
        }
        return;
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/design_${project.id}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);

      await ref.read(projectListProvider.notifier).save(
            project.copyWith(thumbnailPath: file.path),
          );

      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: '设计方案效果图'),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _markAsOrdered(DesignProject project) async {
    if (project.status == ProjectStatus.ordered) return;
    await ref.read(projectListProvider.notifier).save(
          project.copyWith(status: ProjectStatus.ordered),
        );

    final quotation = ref.read(quotationProvider).valueOrNull;
    if (quotation != null) {
      await ref.read(quotationSnapshotServiceProvider).append(
            projectId: project.id,
            result: quotation,
            trigger: 'ordered',
          );
      ref.invalidate(currentProjectProvider);
      ref.invalidate(projectListProvider);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已标记为已下单')),
      );
    }
  }

  Future<void> _duplicateProject(DesignProject project) async {
    final copy = await ref.read(projectListProvider.notifier).duplicate(project);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制方案')),
    );
    ref.read(currentProjectIdProvider.notifier).state = copy.id;
    context.replace('/design/${copy.id}');
  }

  Future<String?> _clientName(String clientId) async {
    if (clientId.isEmpty) return null;
    final client = await ref.read(clientRepoProvider).getById(clientId);
    return client?.name;
  }

  @override
  Widget build(BuildContext context) {
    final projectAsync = ref.watch(currentProjectProvider);
    final quotation = ref.watch(quotationProvider);

    return projectAsync.when(
      data: (project) {
        if (project == null) {
          return const Scaffold(body: Center(child: Text('方案不存在')));
        }

        final hasPhoto = project.photoPaths.isNotEmpty;
        final selectedCabinet = project.cabinets
            .where((c) => c.id == _selectedCabinetId)
            .cast<Cabinet?>()
            .firstOrNull;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    project.title ?? '上门设计',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ProjectStatusChip(status: project.status, dense: true),
              ],
            ),
            actions: [
              IconButton(
                tooltip: '方案信息',
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showProjectInfo(project),
              ),
              IconButton(
                tooltip: '关联客户',
                icon: const Icon(Icons.person_add_alt_1),
                onPressed: () => _linkClient(project),
              ),
              if (hasPhoto) ...[
                IconButton(
                  tooltip: '重拍照片',
                  icon: const Icon(Icons.camera_alt_outlined),
                  onPressed: () => _pickPhoto(project, replace: true),
                ),
                IconButton(
                  tooltip: '导出效果图',
                  icon: _exporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share),
                  onPressed: _exporting ? null : () => _exportScreenshot(project),
                ),
                IconButton(
                  tooltip: '校准比例尺',
                  icon: const Icon(Icons.straighten),
                  onPressed: () => _showCalibrationDialog(project.photoPaths.first),
                ),
              ],
              IconButton(
                tooltip: _wireframe ? '实体模式' : '线框模式',
                icon: Icon(_wireframe ? Icons.view_in_ar : Icons.grid_on),
                onPressed: () => setState(() => _wireframe = !_wireframe),
              ),
              IconButton(
                icon: const Icon(Icons.receipt_long),
                onPressed: _showQuotationSheet,
              ),
              if (project.status == ProjectStatus.quoted)
                IconButton(
                  tooltip: '确认下单',
                  icon: const Icon(Icons.check_circle_outline),
                  onPressed: () => _markAsOrdered(project),
                ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'duplicate':
                      _duplicateProject(project);
                    case 'client':
                      if (project.clientId.isNotEmpty) {
                        context.push('/clients/${project.clientId}');
                      }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'duplicate', child: Text('复制方案')),
                  if (project.clientId.isNotEmpty)
                    const PopupMenuItem(value: 'client', child: Text('查看客户')),
                ],
              ),
            ],
          ),
          body: Row(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: hasPhoto
                      ? Stack(
                          children: [
                            PhotoCanvas(
                              key: _photoCanvasKey,
                              photoPath: project.photoPaths.first,
                              cabinets: project.cabinets,
                              selectedCabinetId: _selectedCabinetId,
                              wireframe: _wireframe,
                              calibrator: _calibrator,
                              onCabinetUpdated: (cabinet) => _updateCabinet(project, cabinet),
                              onCabinetSelected: (id) => setState(() => _selectedCabinetId = id),
                            ),
                            if (_calibrator.isCalibrated)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Chip(
                                  label: Text(
                                    '比例 ${_calibrator.metersPerPixel!.toStringAsFixed(4)} m/px',
                                  ),
                                ),
                              ),
                            if (project.cabinets.isEmpty)
                              const Positioned.fill(
                                child: IgnorePointer(
                                  child: Center(
                                    child: Text(
                                      '添加柜体后可拖拽调整位置',
                                      style: TextStyle(
                                        color: Colors.white,
                                        shadows: [Shadow(blurRadius: 6)],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.camera_alt, size: 64, color: Colors.grey),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () => _pickPhoto(project),
                                icon: const Icon(Icons.camera),
                                label: const Text('拍摄现场照片'),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              SizedBox(
                width: 320,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: FutureBuilder<String?>(
                        future: _clientName(project.clientId),
                        builder: (context, snapshot) {
                          final clientLabel = snapshot.data;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('柜体列表', style: Theme.of(context).textTheme.titleMedium),
                              if (clientLabel != null)
                                Text(
                                  '客户：$clientLabel',
                                  style: Theme.of(context).textTheme.bodySmall,
                                )
                              else
                                TextButton(
                                  onPressed: () => _linkClient(project),
                                  child: const Text('关联客户'),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (project.cabinets.isNotEmpty)
                            ProjectBoardSummaryCard(cabinets: project.cabinets),
                          if (project.cabinets.isNotEmpty)
                            MaterialPresetBar(
                              cabinets: project.cabinets,
                              onApply: (preset) => _applyMaterialPreset(project, preset),
                            ),
                          if (project.quotationHistory.isNotEmpty)
                            QuotationHistoryCard(
                              project: project,
                              currentTotal: quotation.valueOrNull?.total,
                              onViewAll: _showQuotationSheet,
                            ),
                          ...project.cabinets.map(
                            (cabinet) => Card(
                              color: _selectedCabinetId == cabinet.id
                                  ? Theme.of(context).colorScheme.primaryContainer
                                  : null,
                              child: ListTile(
                                title: Text(cabinet.type.label),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${cabinet.dimensions.width.toInt()}×'
                                      '${cabinet.dimensions.height.toInt()}×'
                                      '${cabinet.dimensions.depth.toInt()} mm\n'
                                      '${BoardStats.summarize(cabinet.boards)} · '
                                      '${cabinet.hardware.length} 五金',
                                    ),
                                    const SizedBox(height: 4),
                                    _MeshSourceChip(modelId: cabinet.modelId),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: '板件版型',
                                      icon: const Icon(Icons.view_module_outlined),
                                      onPressed: () => _showBoardEditor(project, cabinet),
                                    ),
                                    IconButton(
                                      tooltip: '复制柜体',
                                      icon: const Icon(Icons.copy_outlined),
                                      onPressed: () => _duplicateCabinet(project, cabinet),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _showCabinetEditor(project, cabinet),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _deleteCabinet(project, cabinet.id),
                                    ),
                                  ],
                                ),
                                onTap: () => setState(() => _selectedCabinetId = cabinet.id),
                              ),
                            ),
                          ),
                          if (project.cabinets.isNotEmpty)
                            CabinetBomPreview(selectedCabinetId: _selectedCabinetId),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: hasPhoto ? () => _showAddCabinetSheet(project) : null,
                            icon: const Icon(Icons.add),
                            label: const Text('添加柜体'),
                          ),
                          if (selectedCabinet != null) ...[
                            CabinetMaterialQuickPanel(
                              cabinet: selectedCabinet,
                              onCabinetChanged: (updated) => _updateCabinet(project, updated),
                              onApplyToAll: project.cabinets.length > 1
                                  ? () => _applyMaterialsToAll(project, selectedCabinet)
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => _showCabinetEditor(project, selectedCabinet),
                              icon: const Icon(Icons.tune),
                              label: const Text('编辑选中柜体'),
                            ),
                          ],
                          if (hasPhoto) ...[
                            const SizedBox(height: 8),
                            Text(
                              '提示：点击柜体选中，单指/双指拖拽移动，双指旋转调整角度。',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    quotation.when(
                      data: (result) {
                        final latest = project.latestQuotedTotal;
                        final delta = result != null && latest != null
                            ? result.total - latest
                            : null;

                        return Container(
                          padding: const EdgeInsets.all(16),
                          color: Theme.of(context).colorScheme.primaryContainer,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      result == null
                                          ? '暂无报价'
                                          : '总价 ¥${result.total.toStringAsFixed(0)}',
                                      style: Theme.of(context).textTheme.titleLarge,
                                    ),
                                    if (delta != null && delta.abs() > 0.5)
                                      Text(
                                        '${delta >= 0 ? '+' : ''}¥${delta.toStringAsFixed(0)} vs 上次快照',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: delta > 0
                                                  ? Theme.of(context).colorScheme.error
                                                  : Theme.of(context).colorScheme.primary,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: result == null ? null : _showQuotationSheet,
                                child: const Text('明细'),
                              ),
                            ],
                          ),
                        );
                      },
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }
}

class _MeshSourceChip extends StatelessWidget {
  const _MeshSourceChip({required this.modelId});

  final String modelId;

  @override
  Widget build(BuildContext context) {
    final hasGltf = GltfModelLoader.hasGltfModel(modelId);
    return Chip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      label: Text(
        hasGltf ? 'glTF 模型' : '程序化几何',
        style: const TextStyle(fontSize: 11),
      ),
      avatar: Icon(
        hasGltf ? Icons.view_in_ar_outlined : Icons.crop_square_outlined,
        size: 14,
      ),
    );
  }
}
