import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/services/photo_fusion/gltf_model_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(GltfModelLoader.clearCacheForTesting);

  group('GltfModelLoader', () {
    test('hasGltfModel recognizes supported model ids', () {
      expect(GltfModelLoader.hasGltfModel('wardrobe_basic'), isTrue);
      expect(GltfModelLoader.hasGltfModel('unknown_model'), isFalse);
    });

    test('loadTemplate loads wardrobe glb from assets', () async {
      final template = await GltfModelLoader.loadTemplate('wardrobe_basic');
      expect(template, isNotNull);
      expect(template!.children.isNotEmpty, isTrue);
    });

    test('buildCabinetMesh scales to cabinet dimensions', () async {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);

      final mesh = await GltfModelLoader.buildCabinetMesh(cabinet, wireframe: false);
      expect(mesh, isNotNull);
      expect(mesh!.userData['meshSource'], 'gltf');

      final expectedScaleY = cabinet.dimensions.height / 1000 / GltfModelLoader.templateUnitSize;
      expect(mesh.scale.y, closeTo(expectedScaleY, 0.001));
    });

    test('returns null for unsupported model id', () async {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe)
          .copyWith(modelId: 'not_a_real_model');

      final mesh = await GltfModelLoader.buildCabinetMesh(cabinet, wireframe: false);
      expect(mesh, isNull);
    });
  });
}
