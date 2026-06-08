/// 照片比例尺校准工具（纯 Dart，可单元测试）。
class ScaleCalibrator {
  ScaleCalibrator({double? metersPerPixel}) : _metersPerPixel = metersPerPixel;

  double? _metersPerPixel;

  double? get metersPerPixel => _metersPerPixel;

  bool get isCalibrated => _metersPerPixel != null;

  /// 根据参考线像素长度与实际米数计算比例。
  void calibrate({
    required double linePixelLength,
    required double realMeters,
  }) {
    if (linePixelLength <= 0 || realMeters <= 0) {
      throw ArgumentError('参考线长度和实际距离必须大于 0');
    }
    _metersPerPixel = realMeters / linePixelLength;
  }

  /// 照片像素宽度对应的真实世界宽度（米）。
  double worldWidthForPhoto(int photoPixelWidth) {
    return photoPixelWidth * effectiveMetersPerPixel;
  }

  /// 照片像素高度对应的真实世界高度（米）。
  double worldHeightForPhoto(int photoPixelHeight) {
    return photoPixelHeight * effectiveMetersPerPixel;
  }

  /// 未校准时使用保守默认值（约 3m 墙宽 / 1920px）。
  double get effectiveMetersPerPixel => _metersPerPixel ?? (3.0 / 1920.0);

  /// 将屏幕像素坐标转换为场景世界坐标（米，原点在照片中心）。
  ({double x, double y}) screenToWorld({
    required double localX,
    required double localY,
    required double canvasWidth,
    required double canvasHeight,
    required int photoPixelWidth,
    required int photoPixelHeight,
  }) {
    final worldW = worldWidthForPhoto(photoPixelWidth);
    final worldH = worldHeightForPhoto(photoPixelHeight);
    final nx = (localX / canvasWidth) - 0.5;
    final ny = 0.5 - (localY / canvasHeight);
    return (x: nx * worldW, y: ny * worldH);
  }
}
