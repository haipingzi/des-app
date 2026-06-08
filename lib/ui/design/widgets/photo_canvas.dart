import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/entities/cabinet.dart';
import '../../../services/photo_fusion/photo_scene_controller.dart';
import '../../../services/photo_fusion/scale_calibrator.dart';
import '../../../services/photo_path_resolver.dart';

/// 照片 + 3D 柜体融合画布（flutter_gl Texture + three_dart 场景）。
class PhotoCanvas extends StatefulWidget {
  const PhotoCanvas({
    super.key,
    required this.photoPath,
    required this.cabinets,
    this.selectedCabinetId,
    this.wireframe = false,
    this.calibrator,
    this.onCabinetUpdated,
    this.onCabinetSelected,
  });

  final String photoPath;
  final List<Cabinet> cabinets;
  final String? selectedCabinetId;
  final bool wireframe;
  final ScaleCalibrator? calibrator;
  final ValueChanged<Cabinet>? onCabinetUpdated;
  final ValueChanged<String>? onCabinetSelected;

  @override
  State<PhotoCanvas> createState() => PhotoCanvasState();
}

class PhotoCanvasState extends State<PhotoCanvas> with SingleTickerProviderStateMixin {
  late PhotoSceneController _controller;
  late AnimationController _pulseController;
  bool _initStarted = false;
  Offset? _pointerDown;
  BoxConstraints? _lastConstraints;

  String? get _activeCabinetId =>
      widget.selectedCabinetId ??
      (widget.cabinets.isNotEmpty ? widget.cabinets.last.id : null);

  String? _resolvedPhotoPath;

  @override
  void initState() {
    super.initState();
    _controller = PhotoSceneController(
      onRepaint: () {
        if (mounted) setState(() {});
      },
      calibrator: widget.calibrator,
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(() => _controller.setSelectionPulse(_pulseController.value));
    _resolveAndLoadPhoto(widget.photoPath);
    _syncPulseAnimation();
  }

  void _syncPulseAnimation() {
    if (widget.selectedCabinetId != null) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _controller.setSelectionPulse(0);
    }
  }

  Future<void> _resolveAndLoadPhoto(String path) async {
    final resolved = await PhotoPathResolver.resolve(path);
    _resolvedPhotoPath = resolved;
    await _controller.loadPhoto(resolved);
  }

  @override
  void didUpdateWidget(covariant PhotoCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.photoPath != widget.photoPath) {
      _resolveAndLoadPhoto(widget.photoPath);
    }

    if (oldWidget.cabinets != widget.cabinets ||
        oldWidget.wireframe != widget.wireframe) {
      _controller.setWireframe(widget.wireframe);
      _controller.syncCabinets(widget.cabinets);
    }

    if (oldWidget.selectedCabinetId != widget.selectedCabinetId) {
      _controller.setSelectedCabinetId(widget.selectedCabinetId);
      _syncPulseAnimation();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void calibrateScale(double linePixelLength, double realMeters) {
    _controller.calibrateScale(
      linePixelLength: linePixelLength,
      realMeters: realMeters,
    );
  }

  ScaleCalibrator get calibrator => _controller.calibrator;

  Future<Uint8List?> captureScreenshot() => _controller.captureScreenshot();

  Future<void> _ensureInitialized(BoxConstraints constraints) async {
    if (_initStarted || _controller.isInitialized) return;
    _initStarted = true;

    final dpr = MediaQuery.devicePixelRatioOf(context);
    await _controller.initialize(
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      devicePixelRatio: dpr,
    );
    final path = _resolvedPhotoPath ?? await PhotoPathResolver.resolve(widget.photoPath);
    await _controller.loadPhoto(path);
    await _controller.syncCabinets(widget.cabinets);
    _controller.setWireframe(widget.wireframe);
    _controller.setSelectedCabinetId(widget.selectedCabinetId);
  }

  void _handleScaleEnd(String? cabinetId) {
    if (cabinetId == null || widget.onCabinetUpdated == null) return;

    final cabinet = widget.cabinets.firstWhere((c) => c.id == cabinetId);
    widget.onCabinetUpdated!(_controller.applyMeshTransform(cabinet));
  }

  void _handleTapUp(Offset localPosition) {
    if (_pointerDown == null) return;
    if ((localPosition - _pointerDown!).distance > 12) return;

    final constraints = _lastConstraints;
    if (constraints == null || widget.onCabinetSelected == null) return;

    final picked = _controller.pickCabinetAt(
      localX: localPosition.dx,
      localY: localPosition.dy,
      cabinets: widget.cabinets,
    );
    if (picked != null) {
      widget.onCabinetSelected!(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _lastConstraints = constraints;
        _ensureInitialized(constraints);

        final textureId = _controller.textureId;
        final activeId = _activeCabinetId;

        return Listener(
          onPointerDown: (e) => _pointerDown = e.localPosition,
          onPointerUp: (e) {
            _handleTapUp(e.localPosition);
            _pointerDown = null;
          },
          onPointerCancel: (_) => _pointerDown = null,
          child: GestureDetector(
            onScaleStart: activeId == null
                ? null
                : (_) {
                    _pointerDown = null;
                  },
            onScaleUpdate: activeId == null
                ? null
                : (details) {
                    final worldW =
                        _controller.calibrator.worldWidthForPhoto(_controller.photoPixelWidth);
                    final worldH =
                        _controller.calibrator.worldHeightForPhoto(_controller.photoPixelHeight);
                    final dx = details.focalPointDelta.dx / constraints.maxWidth * worldW;
                    final dy = -details.focalPointDelta.dy / constraints.maxHeight * worldH;

                    _controller.transformCabinet(
                      cabinetId: activeId,
                      dx: dx,
                      dy: dy,
                      rotationDelta:
                          details.rotation.abs() > 0.001 ? details.rotation * 0.005 : null,
                    );
                  },
            onScaleEnd: activeId == null ? null : (_) => _handleScaleEnd(activeId),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (textureId != null && _controller.isInitialized)
                      kIsWeb
                          ? HtmlElementView(viewType: textureId.toString())
                          : Texture(textureId: textureId)
                    else
                      const Center(child: CircularProgressIndicator()),
                    if (_controller.isSyncingMeshes)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: Colors.white70),
                              SizedBox(height: 12),
                              Text(
                                '加载 3D 模型…',
                                style: TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
