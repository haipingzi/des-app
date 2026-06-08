import 'package:des_app/services/photo_fusion/scale_calibrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScaleCalibrator', () {
    test('校准后应正确计算世界宽度', () {
      final calibrator = ScaleCalibrator();
      calibrator.calibrate(linePixelLength: 640, realMeters: 3.2);

      expect(calibrator.metersPerPixel, closeTo(0.005, 0.0001));
      expect(calibrator.worldWidthForPhoto(1920), closeTo(9.6, 0.01));
    });

    test('未校准时使用默认比例', () {
      final calibrator = ScaleCalibrator();
      expect(calibrator.isCalibrated, isFalse);
      expect(calibrator.effectiveMetersPerPixel, greaterThan(0));
    });

    test('非法输入应抛出异常', () {
      final calibrator = ScaleCalibrator();
      expect(
        () => calibrator.calibrate(linePixelLength: 0, realMeters: 3),
        throwsArgumentError,
      );
    });
  });
}
