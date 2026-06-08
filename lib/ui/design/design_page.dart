import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/cabinet.dart';
import '../../domain/entities/design_project.dart';
import '../../domain/entities/enums.dart';
import '../../providers/business_providers.dart';
import '../../providers/repository_providers.dart';
import '../../services/image_corrector.dart';
import '../../services/scene_manager.dart';
import 'widgets/quotation_sheet.dart';

class DesignPage extends ConsumerStatefulWidget {
  const DesignPage({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends ConsumerState<DesignPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(currentProjectIdProvider.notifier).state = widget.projectId;
    });
  }

  Future<void> _takePhoto(DesignProject project) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image == null) return;

    final corrected = await ImagePerspectiveCorrector.correct(File(image.path));
    final sceneManager = ref.read(sceneManagerProvider);
    await sceneManager.initialize(photoPath: corrected.path);

    final updated = project.copyWith(
      photoPaths: [corrected.path],
      status: ProjectStatus.designed,
    );
    await ref.read(projectListProvider.notifier).save(updated);
  }

  Future<void> _addWardrobe(DesignProject project) async {
    const uuid = Uuid();
    final cabinetId = uuid.v4();
    final cabinet = Cabinet.defaultWardrobe(id: cabinetId);

    final sceneManager = ref.read(sceneManagerProvider);
    await sceneManager.placeFurniture('assets/models/wardrobe_basic.gltf', 0, 0);

    final updated = project.copyWith(
      cabinets: [...project.cabinets, cabinet],
      status: ProjectStatus.designed,
    );
    await ref.read(projectListProvider.notifier).save(updated);
  }

  void _showQuotationSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QuotationSheet(),
    );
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
        final sceneManager = ref.watch(sceneManagerProvider) as StubSceneManager;

        return Scaffold(
          appBar: AppBar(
            title: Text(project.title ?? '上门设计'),
            actions: [
              IconButton(
                icon: const Icon(Icons.receipt_long),
                onPressed: _showQuotationSheet,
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
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: hasPhoto
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(project.photoPaths.first),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image, size: 48),
                                ),
                              ),
                            ),
                            if (project.cabinets.isEmpty)
                              const Center(
                                child: Text(
                                  '点击下方添加柜体',
                                  style: TextStyle(
                                    color: Colors.white,
                                    shadows: [Shadow(blurRadius: 4)],
                                  ),
                                ),
                              ),
                            if (sceneManager.scaleFactor != 1)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Chip(
                                  label: Text(
                                    '比例尺 ${sceneManager.scaleFactor.toStringAsFixed(3)}',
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
                                onPressed: () => _takePhoto(project),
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
                      child: Text('柜体列表', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          ...project.cabinets.map(
                            (cabinet) => Card(
                              child: ListTile(
                                title: Text(cabinet.type.label),
                                subtitle: Text(
                                  '${cabinet.dimensions.width.toInt()}×'
                                  '${cabinet.dimensions.height.toInt()}×'
                                  '${cabinet.dimensions.depth.toInt()} mm',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: hasPhoto ? () => _addWardrobe(project) : null,
                            icon: const Icon(Icons.add),
                            label: const Text('添加衣柜'),
                          ),
                        ],
                      ),
                    ),
                    quotation.when(
                      data: (result) => Container(
                        padding: const EdgeInsets.all(16),
                        color: Theme.of(context).colorScheme.primaryContainer,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                result == null
                                    ? '暂无报价'
                                    : '总价 ¥${result.total.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            TextButton(
                              onPressed: result == null ? null : _showQuotationSheet,
                              child: const Text('明细'),
                            ),
                          ],
                        ),
                      ),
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
