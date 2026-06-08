import 'dart:typed_data';

/// 3D 场景管理抽象接口。
/// P1 阶段将接入 flutter_gl + three_dart 实现。
abstract class SceneManager {
  Future<void> initialize({required String photoPath});
  void calibrateScale(double pixelLength, double realMeters);
  Future<void> placeFurniture(String modelPath, double x, double y);
  Future<Uint8List?> captureScreenshot();
  void render();
  void dispose();
}

class StubSceneManager implements SceneManager {
  String? _photoPath;
  double _scaleFactor = 1;

  @override
  Future<void> initialize({required String photoPath}) async {
    _photoPath = photoPath;
  }

  @override
  void calibrateScale(double pixelLength, double realMeters) {
    _scaleFactor = pixelLength / realMeters;
  }

  @override
  Future<void> placeFurniture(String modelPath, double x, double y) async {}

  @override
  Future<Uint8List?> captureScreenshot() async => null;

  @override
  void render() {}

  @override
  void dispose() {
    _photoPath = null;
  }

  String? get photoPath => _photoPath;
  double get scaleFactor => _scaleFactor;
}
