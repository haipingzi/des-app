import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/entities/quotation.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/bom_export_service.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('toCsv includes header rows and totals', () {
    const uuid = Uuid();
    final engine = QuotationEngine(_FakePricingRuleRepo());
    final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
    final quotation = engine.calculateSync([cabinet], PricingRules.defaults());

    final csv = BomExportService().toCsv(
      quotation: quotation,
      projectTitle: '测试方案',
      clientName: '张三',
      cabinets: [cabinet],
    );

    expect(csv, contains('定制家具 BOM'));
    expect(csv, contains('测试方案'));
    expect(csv, contains('张三'));
    expect(csv, contains('板件汇总'));
    expect(csv, contains('柜体,项目,物料编码,数量,单位,单价,金额'));
    expect(csv, contains('衣柜 1'));
    expect(csv, contains('总计,'));
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
