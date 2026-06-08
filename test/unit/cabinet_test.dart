import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('withAppliedMaterials syncs board material codes from materials', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe).copyWith(
      materials: const MaterialAssignment(
        bodyMaterialCode: 'mdf_oak_18mm',
        doorMaterialCode: 'mdf_walnut_18mm',
      ),
    );

    final applied = cabinet.withAppliedMaterials();

    for (final board in applied.boards) {
      if (board.type == BoardType.door) {
        expect(board.materialCode, 'mdf_walnut_18mm');
      } else if (board.type != BoardType.back) {
        expect(board.materialCode, 'mdf_oak_18mm');
      }
    }
  });

  test('defaultBoardsFor includes shelf for bookcase', () {
    const uuid = Uuid();
    final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase);
    expect(cabinet.boards.any((b) => b.type == BoardType.shelf), isTrue);
  });

  test('modelIdForType maps each cabinet type', () {
    expect(Cabinet.modelIdForType(CabinetType.wardrobe), 'wardrobe_basic');
    expect(Cabinet.modelIdForType(CabinetType.bookcase), 'bookcase_basic');
    expect(Cabinet.modelIdForType(CabinetType.tvStand), 'tv_stand_basic');
    expect(Cabinet.modelIdForType(CabinetType.cabinet), 'cabinet_basic');
    expect(Cabinet.modelIdForType(CabinetType.other), 'generic_basic');
  });
}
