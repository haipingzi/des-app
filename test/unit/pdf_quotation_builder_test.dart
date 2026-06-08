import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/bom_grouping.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('grouped sections count matches cabinet count', () {
    const uuid = Uuid();
    final engine = QuotationEngine(_FakePricingRuleRepo());
    final cabinets = [
      Cabinet.defaultWardrobe(id: uuid.v4()),
      Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase),
    ];
    final quotation = engine.calculateSync(cabinets, PricingRules.defaults());
    final groups = BomGrouping.byCabinet(quotation.items);

    expect(groups.length, 2);
    expect(groups.keys, containsAll(['衣柜 1', '书柜 2']));
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
