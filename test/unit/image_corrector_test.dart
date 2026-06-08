import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:des_app/services/image_corrector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('correctWithCorners produces output with expected dimensions', () async {
    final source = img.Image(width: 100, height: 80, numChannels: 3);
    img.fill(source, color: img.ColorRgb8(200, 180, 160));

    final tempDir = Directory.systemTemp.createTempSync('des_app_test');
    final input = File('${tempDir.path}/input.jpg');
    await input.writeAsBytes(img.encodeJpg(source));

    final corners = ImagePerspectiveCorrector.defaultCornersForSize(100, 80);
    final output = await ImagePerspectiveCorrector.correctWithCorners(input, corners);

    expect(await output.exists(), isTrue);
    final decoded = img.decodeImage(await output.readAsBytes());
    expect(decoded, isNotNull);
    expect(decoded!.width, 100);
    expect(decoded.height, 80);

    tempDir.deleteSync(recursive: true);
  });
}
