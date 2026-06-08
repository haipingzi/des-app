import 'package:des_app/domain/entities/design_project.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/entities/quotation.dart';
import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('latestQuotedTotal returns most recent snapshot total', () {
    const uuid = Uuid();
    final engine = QuotationEngine(_FakePricingRuleRepo());
    final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
    final q1 = engine.calculateSync([cabinet], PricingRules.defaults());
    final q2 = engine.calculateSync([cabinet, cabinet], PricingRules.defaults());

    final project = DesignProject(
      id: 'p1',
      clientId: 'c1',
      createdBy: 'u1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      quotationHistory: [
        QuotationHistoryEntry(
          result: q1,
          savedAt: DateTime(2026, 1, 1),
          trigger: 'pdf',
        ),
        QuotationHistoryEntry(
          result: q2,
          savedAt: DateTime(2026, 6, 1),
          trigger: 'pdf',
        ),
      ],
    );

    expect(project.latestQuotedTotal, q2.total);
  });

  test('latestQuotedTotal is null when history empty', () {
    final project = DesignProject(
      id: 'p1',
      clientId: 'c1',
      createdBy: 'u1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    expect(project.latestQuotedTotal, isNull);
    expect(project.sortedQuotationHistory, isEmpty);
  });

  test('sortedQuotationHistory returns newest first', () {
    const uuid = Uuid();
    final engine = QuotationEngine(_FakePricingRuleRepo());
    final cabinet = Cabinet.defaultWardrobe(id: uuid.v4());
    final q1 = engine.calculateSync([cabinet], PricingRules.defaults());
    final q2 = engine.calculateSync([cabinet, cabinet], PricingRules.defaults());

    final project = DesignProject(
      id: 'p1',
      clientId: 'c1',
      createdBy: 'u1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      quotationHistory: [
        QuotationHistoryEntry(
          result: q1,
          savedAt: DateTime(2026, 1, 1),
        ),
        QuotationHistoryEntry(
          result: q2,
          savedAt: DateTime(2026, 6, 1),
        ),
      ],
    );

    expect(project.sortedQuotationHistory.first.result.total, q2.total);
    expect(project.sortedQuotationHistory.last.result.total, q1.total);
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
