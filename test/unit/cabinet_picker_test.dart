import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/services/photo_fusion/cabinet_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('CabinetPicker', () {
    test('pickAt returns cabinet when point inside bounds', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      final positions = {cabinet.id: (x: 0.5, y: 0.0)};

      final picked = CabinetPicker.pickAt(
        worldX: 0.5,
        worldY: 0.0,
        cabinets: [cabinet],
        positions: positions,
      );

      expect(picked, cabinet.id);
    });

    test('pickAt returns null when point outside all cabinets', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      final positions = {cabinet.id: (x: 0.0, y: 0.0)};

      final picked = CabinetPicker.pickAt(
        worldX: 5.0,
        worldY: 5.0,
        cabinets: [cabinet],
        positions: positions,
      );

      expect(picked, isNull);
    });

    test('pickAt prefers nearest when overlapping', () {
      const uuid = Uuid();
      final c1 = Cabinet.defaultWardrobe(id: uuid.v4());
      final c2 = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase);
      final positions = {
        c1.id: (x: 0.0, y: 0.0),
        c2.id: (x: 0.1, y: 0.0),
      };

      final picked = CabinetPicker.pickAt(
        worldX: 0.05,
        worldY: 0.0,
        cabinets: [c1, c2],
        positions: positions,
      );

      expect(picked, isNotNull);
    });

    test('pickAt respects Y rotation footprint on X axis', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      final positions = {cabinet.id: (x: 0.0, y: 0.0)};
      const rot90 = 1.5707963267948966;

      final inside = CabinetPicker.pickAt(
        worldX: 0.0,
        worldY: 0.0,
        cabinets: [cabinet],
        positions: positions,
        rotationsY: {cabinet.id: rot90},
      );
      expect(inside, cabinet.id);

      final halfD = cabinet.dimensions.depth / 2000;
      final outside = CabinetPicker.pickAt(
        worldX: halfD + 0.5,
        worldY: 0.0,
        cabinets: [cabinet],
        positions: positions,
        rotationsY: {cabinet.id: rot90},
      );
      expect(outside, isNull);
    });

    test('screenToWorld maps center to origin', () {
      final world = CabinetPicker.screenToWorld(
        localX: 100,
        localY: 50,
        canvasWidth: 200,
        canvasHeight: 100,
        worldWidth: 4,
        worldHeight: 2,
      );

      expect(world.x, closeTo(0, 0.001));
      expect(world.y, closeTo(0, 0.001));
    });
  });
}
