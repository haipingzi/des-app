import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../services/image_corrector.dart';

/// 拍照后手动/自动透视校正页。
class PerspectiveCorrectionPage extends StatefulWidget {
  const PerspectiveCorrectionPage({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<PerspectiveCorrectionPage> createState() => _PerspectiveCorrectionPageState();
}

class _PerspectiveCorrectionPageState extends State<PerspectiveCorrectionPage> {
  late List<Offset> _corners;
  Size _imageSize = Size.zero;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
  }

  Future<void> _loadImageSize() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null || !mounted) return;

    setState(() {
      _imageSize = Size(decoded.width.toDouble(), decoded.height.toDouble());
      _corners = ImagePerspectiveCorrector.defaultCornersForSize(
        _imageSize.width,
        _imageSize.height,
      );
    });
  }

  Future<void> _applyAuto() async {
    setState(() => _processing = true);
    try {
      final result = await ImagePerspectiveCorrector.correct(File(widget.imagePath));
      if (mounted) Navigator.of(context).pop(result.path);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _applyManual() async {
    if (_imageSize == Size.zero) return;
    setState(() => _processing = true);
    try {
      final result = await ImagePerspectiveCorrector.correctWithCorners(
        File(widget.imagePath),
        _corners,
      );
      if (mounted) Navigator.of(context).pop(result.path);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _updateCorner(int index, Offset local, Size displaySize) {
    final imagePoint = _displayToImage(local, displaySize);
    setState(() => _corners[index] = imagePoint);
  }

  Offset _displayToImage(Offset local, Size displaySize) {
    final scale = _imageSize.width / _imageSize.height;
    final displayScale = displaySize.width / displaySize.height;

    double renderW;
    double renderH;
    double offsetX;
    double offsetY;

    if (scale > displayScale) {
      renderW = displaySize.width;
      renderH = displaySize.width / scale;
      offsetX = 0;
      offsetY = (displaySize.height - renderH) / 2;
    } else {
      renderH = displaySize.height;
      renderW = displaySize.height * scale;
      offsetX = (displaySize.width - renderW) / 2;
      offsetY = 0;
    }

    final nx = ((local.dx - offsetX) / renderW).clamp(0.0, 1.0);
    final ny = ((local.dy - offsetY) / renderH).clamp(0.0, 1.0);
    return Offset(nx * _imageSize.width, ny * _imageSize.height);
  }

  Offset _imageToDisplay(Offset imagePoint, Size displaySize) {
    final scale = _imageSize.width / _imageSize.height;
    final displayScale = displaySize.width / displaySize.height;

    double renderW;
    double renderH;
    double offsetX;
    double offsetY;

    if (scale > displayScale) {
      renderW = displaySize.width;
      renderH = displaySize.width / scale;
      offsetX = 0;
      offsetY = (displaySize.height - renderH) / 2;
    } else {
      renderH = displaySize.height;
      renderW = displaySize.height * scale;
      offsetX = (displaySize.width - renderW) / 2;
      offsetY = 0;
    }

    return Offset(
      offsetX + imagePoint.dx / _imageSize.width * renderW,
      offsetY + imagePoint.dy / _imageSize.height * renderH,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('透视校正'),
        actions: [
          TextButton(
            onPressed: _processing ? null : _applyAuto,
            child: const Text('自动'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final displaySize = Size(constraints.maxWidth, constraints.maxHeight);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(widget.imagePath),
                          fit: BoxFit.contain,
                        ),
                      ),
                      if (_imageSize != Size.zero)
                        CustomPaint(
                          painter: _QuadPainter(
                            corners: _corners
                                .map((c) => _imageToDisplay(c, displaySize))
                                .toList(),
                          ),
                          child: Stack(
                            children: List.generate(4, (i) {
                              final pos = _imageToDisplay(_corners[i], displaySize);
                              return Positioned(
                                left: pos.dx - 16,
                                top: pos.dy - 16,
                                child: _CornerHandle(
                                  onDrag: (delta) {
                                    final next = Offset(pos.dx + delta.dx, pos.dy + delta.dy);
                                    _updateCorner(i, next, displaySize);
                                  },
                                ),
                              );
                            }),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _processing ? null : () => Navigator.of(context).pop(widget.imagePath),
                    child: const Text('跳过'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _processing || _imageSize == Size.zero ? null : _applyManual,
                    child: _processing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('应用校正'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerHandle extends StatelessWidget {
  const _CornerHandle({required this.onDrag});

  final ValueChanged<Offset> onDrag;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) => onDrag(d.delta),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.orange,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
        ),
      ),
    );
  }
}

class _QuadPainter extends CustomPainter {
  const _QuadPainter({required this.corners});

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;

    final path = Path()
      ..moveTo(corners[0].dx, corners[0].dy)
      ..lineTo(corners[1].dx, corners[1].dy)
      ..lineTo(corners[2].dx, corners[2].dy)
      ..lineTo(corners[3].dx, corners[3].dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.orange.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.orange
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _QuadPainter oldDelegate) =>
      oldDelegate.corners != corners;
}
