import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/services/showcase_preset_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('duplicateWithNewId assigns unique board and hardware ids', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);
    final copy = cabinet.duplicateWithNewId(uuid.v4());

    expect(copy.id, isNot(cabinet.id));
    expect(copy.boards.length, cabinet.boards.length);
    expect(copy.hardware.length, cabinet.hardware.length);

    final boardIds = copy.boards.map((b) => b.id).toSet();
    expect(boardIds.length, copy.boards.length);

    expect(copy.position.x, greaterThan(cabinet.position.x));
  });

  group('ShowcasePresetLoader', () {
    test('parses cabinet type and count from snapshot', () {
      final cabinets = ShowcasePresetLoader.cabinetsFromSnapshot(
        const {'cabinetType': 'bookcase', 'count': 2},
      );

      expect(cabinets.length, 2);
      expect(cabinets.every((c) => c.type == CabinetType.bookcase), isTrue);
    });

    test('returns empty list for unknown type', () {
      final cabinets = ShowcasePresetLoader.cabinetsFromSnapshot(
        const {'cabinetType': 'unknown', 'count': 1},
      );
      expect(cabinets, isEmpty);
    });

    test('describeSnapshot formats type and count', () {
      expect(
        ShowcasePresetLoader.describeSnapshot(const {'cabinetType': 'wardrobe', 'count': 1}),
        '衣柜',
      );
      expect(
        ShowcasePresetLoader.describeSnapshot(const {'cabinetType': 'bookcase', 'count': 2}),
        '书柜 × 2',
      );
      expect(ShowcasePresetLoader.describeSnapshot(const {}), '无预置柜体');
    });

    test('applies custom dimensions and materials from snapshot', () {
      final cabinets = ShowcasePresetLoader.cabinetsFromSnapshot(const {
        'cabinetType': 'wardrobe',
        'count': 1,
        'dimensions': {'width': 2400, 'height': 2600, 'depth': 550},
        'materials': {'bodyMaterialCode': 'mdf_oak_18mm', 'doorMaterialCode': 'mdf_oak_18mm'},
      });

      expect(cabinets.length, 1);
      expect(cabinets.first.dimensions.width, 2400);
      expect(cabinets.first.dimensions.height, 2600);
      expect(cabinets.first.materials.bodyMaterialCode, 'mdf_oak_18mm');
      expect(cabinets.first.boards.every((b) => b.materialCode.contains('oak') || b.type == BoardType.back), isTrue);

      expect(
        ShowcasePresetLoader.describeSnapshot(const {
          'cabinetType': 'wardrobe',
          'count': 1,
          'dimensions': {'width': 2400, 'height': 2600, 'depth': 550},
        }),
        '衣柜 · 2400×2600×550 mm',
      );
    });

    test('spaces multiple cabinets by spacing', () {
      final cabinets = ShowcasePresetLoader.cabinetsFromSnapshot(const {
        'cabinetType': 'bookcase',
        'count': 2,
        'spacing': 0.4,
      });

      expect(cabinets[1].position.x - cabinets[0].position.x, closeTo(0.4, 0.001));
    });
  });
}
