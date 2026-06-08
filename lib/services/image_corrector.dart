import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// 照片透视校正：支持自动四边形矫正与手动四角拖拽。
class ImagePerspectiveCorrector {
  /// 自动校正：基于内容边界检测 + 轻微透视拉直。
  static Future<File> correct(File inputImage) async {
    final bytes = await inputImage.readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return inputImage;

    final bounds = _detectContentBounds(image);
    if (bounds == null) {
      return _saveImage(image, inputImage.path);
    }

    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final src = _insetQuadFromBounds(bounds, w, h);
    final dst = [
      const Offset(0, 0),
      Offset(w, 0),
      Offset(w, h),
      Offset(0, h),
    ];

    final warped = _warpPerspective(image, src, dst);
    return _saveImage(warped, inputImage.path);
  }

  /// 手动四角校正（顺序：左上、右上、右下、左下，图像像素坐标）。
  static Future<File> correctWithCorners(
    File inputImage,
    List<Offset> corners,
  ) async {
    assert(corners.length == 4);

    final bytes = await inputImage.readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return inputImage;

    final w = image.width.toDouble();
    final h = image.height.toDouble();
    final dst = [
      const Offset(0, 0),
      Offset(w, 0),
      Offset(w, h),
      Offset(0, h),
    ];

    final warped = _warpPerspective(image, corners, dst);
    return _saveImage(warped, inputImage.path);
  }

  static List<Offset> defaultCornersForSize(double width, double height) {
    final insetX = width * 0.05;
    final insetY = height * 0.05;
    return [
      Offset(insetX, insetY),
      Offset(width - insetX, insetY * 1.15),
      Offset(width - insetX, height - insetY),
      Offset(insetX, height - insetY * 0.95),
    ];
  }

  static img.Image _warpPerspective(
    img.Image source,
    List<Offset> src,
    List<Offset> dst,
  ) {
    final outW = dst[2].dx.round();
    final outH = dst[2].dy.round();
    final output = img.Image(width: outW, height: outH, numChannels: 4);

    final matrix = _computeHomography(
      src.map((o) => _Point2(o.dx, o.dy)).toList(),
      dst.map((o) => _Point2(o.dx, o.dy)).toList(),
    );
    final inv = matrix.invert();

    for (var y = 0; y < outH; y++) {
      for (var x = 0; x < outW; x++) {
        final mapped = inv.transform(_Point2(x.toDouble(), y.toDouble()));
        if (mapped.x < 0 ||
            mapped.y < 0 ||
            mapped.x >= source.width - 1 ||
            mapped.y >= source.height - 1) {
          continue;
        }
        output.setPixel(x, y, _bilinearSample(source, mapped.x, mapped.y));
      }
    }

    return output;
  }

  static img.Color _bilinearSample(img.Image source, double x, double y) {
    final x0 = x.floor();
    final y0 = y.floor();
    final x1 = math.min(x0 + 1, source.width - 1);
    final y1 = math.min(y0 + 1, source.height - 1);
    final tx = x - x0;
    final ty = y - y0;

    final c00 = source.getPixel(x0, y0);
    final c10 = source.getPixel(x1, y0);
    final c01 = source.getPixel(x0, y1);
    final c11 = source.getPixel(x1, y1);

    final r = _lerp(
      _lerp(c00.r.toDouble(), c10.r.toDouble(), tx),
      _lerp(c01.r.toDouble(), c11.r.toDouble(), tx),
      ty,
    );
    final g = _lerp(
      _lerp(c00.g.toDouble(), c10.g.toDouble(), tx),
      _lerp(c01.g.toDouble(), c11.g.toDouble(), tx),
      ty,
    );
    final b = _lerp(
      _lerp(c00.b.toDouble(), c10.b.toDouble(), tx),
      _lerp(c01.b.toDouble(), c11.b.toDouble(), tx),
      ty,
    );
    final a = _lerp(
      _lerp(c00.a.toDouble(), c10.a.toDouble(), tx),
      _lerp(c01.a.toDouble(), c11.a.toDouble(), tx),
      ty,
    );

    return img.ColorRgba8(r.round(), g.round(), b.round(), a.round());
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static _Rect? _detectContentBounds(img.Image image) {
    var minX = image.width;
    var minY = image.height;
    var maxX = 0;
    var maxY = 0;
    var found = false;

    final step = math.max(1, (image.width / 200).round());

    for (var y = 0; y < image.height; y += step) {
      for (var x = 0; x < image.width; x += step) {
        final pixel = image.getPixel(x, y);
        final lum = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        if (lum > 25 && lum < 245) {
          found = true;
          minX = math.min(minX, x);
          minY = math.min(minY, y);
          maxX = math.max(maxX, x);
          maxY = math.max(maxY, y);
        }
      }
    }

    if (!found) return null;

    final padX = (maxX - minX) * 0.02;
    final padY = (maxY - minY) * 0.02;
    return _Rect(
      minX: math.max(0, minX - padX),
      minY: math.max(0, minY - padY),
      maxX: math.min(image.width.toDouble(), maxX + padX),
      maxY: math.min(image.height.toDouble(), maxY + padY),
    );
  }

  static List<Offset> _insetQuadFromBounds(_Rect bounds, double w, double h) {
    final insetX = (bounds.maxX - bounds.minX) * 0.03;
    final insetY = (bounds.maxY - bounds.minY) * 0.03;
    return [
      Offset(bounds.minX + insetX, bounds.minY + insetY),
      Offset(bounds.maxX - insetX, bounds.minY + insetY * 1.1),
      Offset(bounds.maxX - insetX, bounds.maxY - insetY),
      Offset(bounds.minX + insetX, bounds.maxY - insetY * 0.95),
    ];
  }

  static _Homography _computeHomography(List<_Point2> src, List<_Point2> dst) {
    final a = List.generate(8, (_) => List<double>.filled(8, 0));
    final b = List<double>.filled(8, 0);

    for (var i = 0; i < 4; i++) {
      final sx = src[i].x;
      final sy = src[i].y;
      final dx = dst[i].x;
      final dy = dst[i].y;
      final row = i * 2;

      a[row][0] = sx;
      a[row][1] = sy;
      a[row][2] = 1;
      a[row][6] = -dx * sx;
      a[row][7] = -dx * sy;
      b[row] = dx;

      a[row + 1][3] = sx;
      a[row + 1][4] = sy;
      a[row + 1][5] = 1;
      a[row + 1][6] = -dy * sx;
      a[row + 1][7] = -dy * sy;
      b[row + 1] = dy;
    }

    final h = _solveLinearSystem8x8(a, b);
    return _Homography([
      h[0], h[1], h[2],
      h[3], h[4], h[5],
      h[6], h[7], 1,
    ]);
  }

  static List<double> _solveLinearSystem8x8(List<List<double>> a, List<double> b) {
    final n = 8;
    final aug = List.generate(n, (i) => [...a[i], b[i]]);

    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var row = col + 1; row < n; row++) {
        if (aug[row][col].abs() > aug[pivot][col].abs()) pivot = row;
      }
      final tmp = aug[col];
      aug[col] = aug[pivot];
      aug[pivot] = tmp;

      final div = aug[col][col];
      if (div.abs() < 1e-12) continue;
      for (var j = col; j <= n; j++) {
        aug[col][j] /= div;
      }

      for (var row = 0; row < n; row++) {
        if (row == col) continue;
        final factor = aug[row][col];
        for (var j = col; j <= n; j++) {
          aug[row][j] -= factor * aug[col][j];
        }
      }
    }

    return List.generate(n, (i) => aug[i][n]);
  }

  static Future<File> _saveImage(img.Image image, String originalPath) async {
    final dir = p.dirname(originalPath);
    final name = 'corrected_${DateTime.now().millisecondsSinceEpoch}${p.extension(originalPath)}';
    final file = File(p.join(dir, name));
    await file.writeAsBytes(Uint8List.fromList(img.encodeJpg(image, quality: 92)));
    return file;
  }
}

class _Point2 {
  const _Point2(this.x, this.y);
  final double x;
  final double y;
}

class _Rect {
  const _Rect({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  final double minX;
  final double minY;
  final double maxX;
  final double maxY;
}

class _Homography {
  const _Homography(this.values);

  final List<double> values;

  _Point2 transform(_Point2 p) {
    final x = p.x;
    final y = p.y;
    final w = values[6] * x + values[7] * y + values[8];
    if (w.abs() < 1e-12) return const _Point2(0, 0);
    return _Point2(
      (values[0] * x + values[1] * y + values[2]) / w,
      (values[3] * x + values[4] * y + values[5]) / w,
    );
  }

  _Homography invert() {
    final m = values;
    final det = m[0] * (m[4] * m[8] - m[5] * m[7]) -
        m[1] * (m[3] * m[8] - m[5] * m[6]) +
        m[2] * (m[3] * m[7] - m[4] * m[6]);
    if (det.abs() < 1e-12) return this;

    final inv = List<double>.filled(9, 0);
    inv[0] = (m[4] * m[8] - m[5] * m[7]) / det;
    inv[1] = (m[2] * m[7] - m[1] * m[8]) / det;
    inv[2] = (m[1] * m[5] - m[2] * m[4]) / det;
    inv[3] = (m[5] * m[6] - m[3] * m[8]) / det;
    inv[4] = (m[0] * m[8] - m[2] * m[6]) / det;
    inv[5] = (m[2] * m[3] - m[0] * m[5]) / det;
    inv[6] = (m[3] * m[7] - m[4] * m[6]) / det;
    inv[7] = (m[1] * m[6] - m[0] * m[7]) / det;
    inv[8] = (m[0] * m[4] - m[1] * m[3]) / det;
    return _Homography(inv);
  }
}
