import 'package:des_app/domain/entities/cabinet.dart';
import 'package:des_app/domain/entities/enums.dart';
import 'package:des_app/domain/entities/pricing_rules.dart';
import 'package:des_app/domain/repositories/pricing_rule_repository.dart';
import 'package:des_app/services/bom_grouping.dart';
import 'package:des_app/services/photo_fusion/mesh_preset_loader.dart';
import 'package:des_app/services/quotation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('BomGrouping', () {
    test('groups items by cabinetLabel preserving order', () {
      const uuid = Uuid();
      final engine = QuotationEngine(_FakePricingRuleRepo());
      final c1 = Cabinet.defaultWardrobe(id: uuid.v4());
      final c2 = Cabinet.defaultForType(id: uuid.v4(), type: CabinetType.bookcase);
      final result = engine.calculateSync([c1, c2], PricingRules.defaults());

      final groups = BomGrouping.byCabinet(result.items);
      expect(groups.keys.toList(), ['衣柜 1', '书柜 2']);
      expect(groups['衣柜 1']!.isNotEmpty, isTrue);
      expect(BomGrouping.subtotalFor(groups['衣柜 1']!), greaterThan(0));
    });
  });

  group('MeshPreset', () {
    test('fromJson parses parts', () {
      final preset = MeshPreset.fromJson({
        'modelId': 'wardrobe_basic',
        'parts': [
          {
            'id': 'crown',
            'wRatio': 1.02,
            'hMm': 80,
            'dRatio': 1.0,
            'yRatioFromBottom': 0.98,
          },
        ],
      });

      expect(preset.modelId, 'wardrobe_basic');
      expect(preset.parts.single.id, 'crown');
      expect(preset.parts.single.yRatioFromBottom, 0.98);
    });
  });
}

class _FakePricingRuleRepo implements PricingRuleRepository {
  @override
  Future<PricingRules> getRules() async => PricingRules.defaults();

  @override
  Future<void> updateLocalCache(PricingRules rules) async {}
}
