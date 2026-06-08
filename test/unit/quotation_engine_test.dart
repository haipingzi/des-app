import 'package:des_app/domain/entities/cabinet.dart';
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
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
