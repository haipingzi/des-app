import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/entities/quotation.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/board_stats.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('BoardStats', () {
    test('summarize counts board types', () {
      const uuid = Uuid();
      final cabinet = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.wardrobe);

      final summary = BoardStats.summarize(cabinet.boards);
      expect(summary, contains('侧板'));
      expect(summary, contains('背板'));
    });

    test('projectTotals aggregates across cabinets', () {
      const uuid = Uuid();
      final cabinets = [
        Cabinet.defaultWardrobe(id: uuid.v4()),
        Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase),
      ];

      final totals = BoardStats.projectTotals(cabinets);
      expect(totals[BoardType.side]!, greaterThanOrEqualTo(4));
      expect(totals[BoardType.shelf]!, greaterThanOrEqualTo(1));
    });
  });

  group('QuotationHistoryEntry', () {
    test('json roundtrip preserves total', () {
      const uuid = Uuid();
      final engine = QuotationEngine(_FakePricingRuleRepo());
      final result = engine.calculateSync(
        [Cabinet.defaultWardrobe(id: uuid.v4())],
        PricingRules.defaults(),
      );
      final entry = QuotationHistoryEntry(
        result: result,
        savedAt: DateTime(2026, 6, 8, 12),
        trigger: 'pdf',
      );

      final restored = QuotationHistoryEntry.fromJson(entry.toJson());
      expect(restored.result.total, result.total);
      expect(restored.trigger, 'pdf');
    });
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
