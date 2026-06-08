import 'package:des_app/data/local/app_database.dart';
import 'package:des_app/domain/catalog/material_preset_catalog.dart';
import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/services/material_preset_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  late MaterialPresetStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = MaterialPresetStore(db);
  });

  tearDown(() async {
    await db.close();
    MaterialPresetCatalog.setCustomPresets([]);
  });

  test('save and load custom presets', () async {
    const preset = MaterialPreset(
      id: 'user_1',
      label: '我的预设',
      bodyMaterialCode: 'mdf_grey_18mm',
      doorMaterialCode: 'mdf_grey_18mm',
      handleCode: 'handle_modern_black',
    );

    await store.add(preset);
    final loaded = await store.load();

    expect(loaded.length, 1);
    expect(loaded.first.label, '我的预设');
    expect(loaded.first.isCustom, isTrue);
  });

  test('remove deletes preset', () async {
    await store.add(
      const MaterialPreset(
        id: 'user_2',
        label: '临时',
        bodyMaterialCode: 'mdf_white_18mm',
        doorMaterialCode: 'mdf_white_18mm',
        handleCode: 'handle_modern_silver',
      ),
    );
    await store.remove('user_2');
    expect(await store.load(), isEmpty);
  });

  test('fromCabinetMaterials generates user id', () {
    const materials = MaterialAssignment(bodyMaterialCode: 'mdf_oak_18mm');
    final preset = MaterialPreset.fromCabinetMaterials('橡木', materials);
    expect(preset.isCustom, isTrue);
    expect(preset.id.startsWith('user_'), isTrue);
  });

  test('json roundtrip', () {
    const preset = MaterialPreset(
      id: 'user_test',
      label: '测试',
      bodyMaterialCode: 'mdf_oak_18mm',
      doorMaterialCode: 'mdf_walnut_18mm',
      handleCode: 'handle_modern_silver',
    );
    final restored = MaterialPreset.fromJson(preset.toJson());
    expect(restored.label, preset.label);
    expect(restored.bodyMaterialCode, preset.bodyMaterialCode);
  });

  group('prepareNewCabinet', () {
    test('inherits materials from existing project cabinets', () {
      const uuid = Uuid();
      final existing = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe).copyWith(
        materials: const MaterialAssignment(
          bodyMaterialCode: 'mdf_oak_18mm',
          doorMaterialCode: 'mdf_walnut_18mm',
        ),
      );
      final fresh = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase);

      const lastPreset = MaterialPreset(
        id: 'classic_white',
        label: '白',
        bodyMaterialCode: 'mdf_white_18mm',
        doorMaterialCode: 'mdf_white_18mm',
        handleCode: 'handle_modern_silver',
      );

      final prepared = MaterialPresetStore.prepareNewCabinet(
        cabinet: fresh,
        existingInProject: [existing],
        lastPreset: lastPreset,
      );

      expect(prepared.materials.bodyMaterialCode, 'mdf_oak_18mm');
      expect(prepared.materials.doorMaterialCode, 'mdf_walnut_18mm');
    });

    test('applies last preset when project has no cabinets', () {
      const uuid = Uuid();
      final fresh = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
      const lastPreset = MaterialPreset(
        id: 'grey',
        label: '灰',
        bodyMaterialCode: 'mdf_grey_18mm',
        doorMaterialCode: 'mdf_grey_18mm',
        handleCode: 'handle_modern_black',
      );

      final prepared = MaterialPresetStore.prepareNewCabinet(
        cabinet: fresh,
        existingInProject: [],
        lastPreset: lastPreset,
      );

      expect(prepared.materials.bodyMaterialCode, 'mdf_grey_18mm');
    });

    test('last preset id persists and resolves', () async {
      MaterialPresetCatalog.setCustomPresets(const [
        MaterialPreset(
          id: 'warm_oak',
          label: '暖橡木',
          bodyMaterialCode: 'mdf_oak_18mm',
          doorMaterialCode: 'mdf_oak_18mm',
          handleCode: 'handle_modern_silver',
        ),
      ]);
      await store.setLastPresetId('warm_oak');
      expect(await store.getLastPresetId(), 'warm_oak');
      expect((await store.getLastPreset())?.id, 'warm_oak');
    });
  });
}
