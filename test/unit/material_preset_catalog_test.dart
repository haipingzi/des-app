import 'package:des_app/domain/catalog/material_preset_catalog.dart';
import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('MaterialPreset', () {
    test('applyTo syncs board materials and handle hardware', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
      const preset = MaterialPreset(
        id: 'test',
        label: '测试',
        bodyMaterialCode: 'mdf_oak_18mm',
        doorMaterialCode: 'mdf_walnut_18mm',
        handleCode: 'handle_modern_black',
      );

      final applied = preset.applyTo(cabinet);

      expect(applied.materials.bodyMaterialCode, 'mdf_oak_18mm');
      expect(applied.materials.doorMaterialCode, 'mdf_walnut_18mm');
      for (final board in applied.boards) {
        if (board.type == BoardType.door) {
          expect(board.materialCode, 'mdf_walnut_18mm');
        } else if (board.type != BoardType.back) {
          expect(board.materialCode, 'mdf_oak_18mm');
        }
      }
      expect(
        applied.hardware.where((h) => h.type == HardwareType.handle).first.code,
        'handle_modern_black',
      );
    });

    test('applyToAll updates every cabinet', () {
      const uuid = Uuid();
      final c1 = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
      final c2 = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase);
      const preset = MaterialPreset(
        id: 'grey',
        label: '灰',
        bodyMaterialCode: 'mdf_grey_18mm',
        doorMaterialCode: 'mdf_grey_18mm',
        handleCode: 'handle_modern_silver',
      );

      final result = preset.applyToAll([c1, c2]);
      expect(result.length, 2);
      expect(result.every((c) => c.materials.bodyMaterialCode == 'mdf_grey_18mm'), isTrue);
    });
  });
}
