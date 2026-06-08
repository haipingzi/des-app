import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

/// 在照片上绘制参考线并输入实际长度，用于比例尺校准。
class CalibrationOverlay extends StatefulWidget {
  const CalibrationOverlay({
    super.key,
    required this.photoPath,
    required this.onCalibrated,
  });

  final String photoPath;
  final void Function(double linePixelLength, double realMeters) onCalibrated;

  @override
  State<CalibrationOverlay> createState() => _CalibrationOverlayState();
}

class _CalibrationOverlayState extends State<CalibrationOverlay> {
  Offset? _start;
  Offset? _end;
  Size _imageSize = Size.zero;
  final _lengthController = TextEditingController(text: '3.2');

  @override
  void initState() {
    super.initState();
    _loadImageSize();
  }

  Future<void> _loadImageSize() async {
    final bytes = await File(widget.photoPath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null || !mounted) return;
    setState(() {
      _imageSize = Size(decoded.width.toDouble(), decoded.height.toDouble());
    });
  }

  @override
  void dispose() {
    _lengthController.dispose();
    super.dispose();
  }

  double? _linePixelLength(Size displaySize) {
    if (_start == null || _end == null || _imageSize == Size.zero) return null;
    final start = _displayToImage(_start!, displaySize);
    final end = _displayToImage(_end!, displaySize);
    return (end - start).distance;
  }

  _DisplayMetrics _metrics(Size displaySize) {
    final scale = _imageSize.width / _imageSize.height;
    final displayScale = displaySize.width / displaySize.height;

    if (scale > displayScale) {
      final renderW = displaySize.width;
      final renderH = displaySize.width / scale;
      return _DisplayMetrics(
        renderW: renderW,
        renderH: renderH,
        offsetX: 0,
        offsetY: (displaySize.height - renderH) / 2,
      );
    }

    final renderH = displaySize.height;
    final renderW = displaySize.height * scale;
    return _DisplayMetrics(
      renderW: renderW,
      renderH: renderH,
      offsetX: (displaySize.width - renderW) / 2,
      offsetY: 0,
    );
  }

  Offset _displayToImage(Offset local, Size displaySize) {
    final m = _metrics(displaySize);
    final nx = ((local.dx - m.offsetX) / m.renderW).clamp(0.0, 1.0);
    final ny = ((local.dy - m.offsetY) / m.renderH).clamp(0.0, 1.0);
    return Offset(nx * _imageSize.width, ny * _imageSize.height);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(32),
      child: SizedBox(
        width: 480,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('尺寸校准', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('在照片上沿墙面拖拽画一条参考线，然后输入该线的实际长度（米）。'),
              const SizedBox(height: 16),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(widget.photoPath),
                            fit: BoxFit.contain,
                          ),
                          GestureDetector(
                            onPanStart: (d) => setState(() {
                              _start = d.localPosition;
                              _end = d.localPosition;
                            }),
                            onPanUpdate: (d) => setState(() => _end = d.localPosition),
                            child: CustomPaint(
                              painter: _LinePainter(start: _start, end: _end),
                            ),
                          ),
                          if (_start == null)
                            const IgnorePointer(
                              child: Center(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.black45,
                                    borderRadius: BorderRadius.all(Radius.circular(8)),
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    child: Text(
                                      '拖拽画参考线',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Builder(
                builder: (context) {
                  const displaySize = Size(480 - 48, (480 - 48) * 9 / 16);
                  final pixelLength = _linePixelLength(displaySize);
                  if (pixelLength == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('参考线长度：${pixelLength.toStringAsFixed(1)} px（照片坐标）'),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _lengthController,
                decoration: const InputDecoration(
                  labelText: '实际长度（米）',
                  hintText: '例如 3.2',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      const displaySize = Size(480 - 48, (480 - 48) * 9 / 16);
                      final pixelLength = _linePixelLength(displaySize);
                      if (pixelLength == null) return;

                      final meters = double.tryParse(_lengthController.text.trim());
                      if (meters == null || meters <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('请输入有效的实际长度')),
                        );
                        return;
                      }
                      widget.onCalibrated(pixelLength, meters);
                      Navigator.of(context).pop();
                    },
                    child: const Text('确认校准'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisplayMetrics {
  const _DisplayMetrics({
    required this.renderW,
    required this.renderH,
    required this.offsetX,
    required this.offsetY,
  });

  final double renderW;
  final double renderH;
  final double offsetX;
  final double offsetY;
}

class _LinePainter extends CustomPainter {
  const _LinePainter({this.start, this.end});

  final Offset? start;
  final Offset? end;

  @override
  void paint(Canvas canvas, Size size) {
    if (start == null || end == null) return;

    final paint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(start!, end!, paint);
    canvas.drawCircle(start!, 6, Paint()..color = Colors.orange);
    canvas.drawCircle(end!, 6, Paint()..color = Colors.orange);
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.start != start || oldDelegate.end != end;
}
