import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/services/photo_fusion/furniture_mesh_factory.dart';
import 'package:des_app/services/photo_fusion/gltf_model_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(GltfModelLoader.clearCacheForTesting);

  test('dimensionsKey changes when boards count changes', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
    final before = FurnitureMeshFactory.dimensionsKey(cabinet);

    final withExtra = cabinet.copyWith(
      boards: [
        ...cabinet.boards,
        cabinet.boards.first.copyWith(id: uuid.v4(), type: BoardType.shelf),
      ],
    );
    final after = FurnitureMeshFactory.dimensionsKey(withExtra);

    expect(before, isNot(after));
    expect(before.endsWith(':${cabinet.boards.length}'), isTrue);
    expect(after.endsWith(':${withExtra.boards.length}'), isTrue);
  });

  test('dimensionsKey includes material and type', () {
    const uuid = Uuid();
    final wardrobe = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
    final bookcase = wardrobe.copyWith(type: CabinetType.bookcase);

    expect(
      FurnitureMeshFactory.dimensionsKey(wardrobe),
      isNot(FurnitureMeshFactory.dimensionsKey(bookcase)),
    );
  });

  test('dimensionsKey uses gltf prefix for supported model ids', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
    expect(FurnitureMeshFactory.dimensionsKey(cabinet), startsWith('gltf:'));
  });

  test('createMeshAsync loads glTF mesh for supported model', () async {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);

    final mesh = await FurnitureMeshFactory.createMeshAsync(cabinet, wireframe: false);
    expect(mesh.userData['meshSource'], 'gltf');
    expect(mesh.children, isNotEmpty);
  });

  test('createMeshAsync falls back to procedural for unknown model', () async {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe)
        .copyWith(modelId: 'not_a_real_model');

    final mesh = await FurnitureMeshFactory.createMeshAsync(cabinet, wireframe: false);
    expect(mesh.userData['meshSource'], 'procedural');
    expect(mesh.children.length, greaterThan(1));
  });

  test('createMesh procedural mesh has cabinet id', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase)
        .copyWith(modelId: 'legacy_no_gltf');

    final mesh = FurnitureMeshFactory.createMesh(cabinet, wireframe: false);
    expect(mesh.userData['cabinetId'], cabinet.id);
    expect(mesh.userData['meshSource'], 'procedural');
  });
}
