import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('QuotationEngine', () {
    late QuotationEngine engine;

    setUp(() {
      engine = QuotationEngine(_FakePricingRuleRepo());
    });

    test('计算单个衣柜报价应返回正数总价', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      final result = engine.calculateSync([cabinet], PricingRules.defaults());

      expect(result.total, greaterThan(0));
      expect(result.items, isNotEmpty);
      expect(result.subtotal, greaterThanOrEqualTo(result.total));
    });

    test('空柜体列表总价为0', () {
      final result = engine.calculateSync([], PricingRules.defaults());

      expect(result.total, 0);
      expect(result.items, isEmpty);
    });

    test('两个柜体总价应大于单个柜体', () {
      const uuid = Uuid();
      final cabinet1 = Cabinet.defaultWardrobe(id: uuid.v4());
      final cabinet2 = Cabinet.defaultWardrobe(id: uuid.v4());

      final single = engine.calculateSync([cabinet1], PricingRules.defaults());
      final double = engine.calculateSync([cabinet1, cabinet2], PricingRules.defaults());

      expect(double.total, greaterThan(single.total));
    });

    test('阶梯折扣应在大额订单生效', () {
      const uuid = Uuid();
      final cabinets = List.generate(
        8,
        (_) => Cabinet.defaultWardrobe(id: uuid.v4()),
      );
      final result = engine.calculateSync(cabinets, PricingRules.defaults());

      expect(result.discount, greaterThan(0));
      expect(result.total, lessThan(result.subtotal));
    });

    test('boards 含背板时不重复计价背板', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      expect(cabinet.boards.any((b) => b.type == BoardType.back), isTrue);

      final result = engine.calculateSync([cabinet], PricingRules.defaults());
      final backItems =
          result.items.where((i) => i.materialCode == 'back_board_5mm').toList();

      expect(backItems.length, 1);
    });

    test('无背板 board 时自动补计背板', () {
      const uuid = Uuid();
      final base = Cabinet.defaultWardrobe(id: uuid.v4());
      final cabinet = base.copyWith(
        boards: base.boards.where((b) => b.type != BoardType.back).toList(),
      );

      final result = engine.calculateSync([cabinet], PricingRules.defaults());
      final backItems =
          result.items.where((i) => i.materialCode == 'back_board_5mm').toList();

      expect(backItems.length, 1);
      expect(backItems.single.name, contains('背板'));
    });

    test('BOM 项包含柜体分组标签', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
      final result = engine.calculateSync([cabinet], PricingRules.defaults());

      expect(result.items.every((i) => i.cabinetLabel == '衣柜 1'), isTrue);
      expect(result.items.every((i) => i.cabinetId == cabinet.id), isTrue);
    });
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
