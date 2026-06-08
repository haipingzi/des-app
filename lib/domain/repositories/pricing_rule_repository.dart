import '../entities/pricing_rules.dart';
import '../entities/showcase_item.dart';

abstract class PricingRuleRepository {
  Future<PricingRules> getRules();
  Future<void> updateLocalCache(PricingRules rules);
}

abstract class ShowcaseRepository {
  Future<List<ShowcaseItem>> getPublished({
    String? style,
    String? roomType,
  });
}
