import 'package:freezed_annotation/freezed_annotation.dart';

part 'pricing_rules.freezed.dart';
part 'pricing_rules.g.dart';

@freezed
abstract class BoardPricingRule with _$BoardPricingRule {
  const factory BoardPricingRule({
    required String materialCode,
    required String materialName,
    required double thickness,
    required double unitPricePerM2,
    required DateTime effectiveDate,
    DateTime? expiredDate,
  }) = _BoardPricingRule;

  factory BoardPricingRule.fromJson(Map<String, dynamic> json) =>
      _$BoardPricingRuleFromJson(json);
}

@freezed
abstract class HardwarePricingRule with _$HardwarePricingRule {
  const factory HardwarePricingRule({
    required String hardwareType,
    required String hardwareCode,
    required String hardwareName,
    required double unitPrice,
    required DateTime effectiveDate,
  }) = _HardwarePricingRule;

  factory HardwarePricingRule.fromJson(Map<String, dynamic> json) =>
      _$HardwarePricingRuleFromJson(json);
}

@freezed
abstract class PricingRules with _$PricingRules {
  const PricingRules._();

  const factory PricingRules({
    @Default([]) List<BoardPricingRule> boards,
    @Default([]) List<HardwarePricingRule> hardware,
    @Default([]) List<DiscountTier> discountTiers,
  }) = _PricingRules;

  factory PricingRules.fromJson(Map<String, dynamic> json) =>
      _$PricingRulesFromJson(json);

  factory PricingRules.defaults() => PricingRules(
        boards: [
          BoardPricingRule(
            materialCode: 'mdf_white_18mm',
            materialName: '18mm暖白中纤板',
            thickness: 18,
            unitPricePerM2: 198,
            effectiveDate: DateTime(2026),
          ),
          BoardPricingRule(
            materialCode: 'back_board_5mm',
            materialName: '5mm背板',
            thickness: 5,
            unitPricePerM2: 68,
            effectiveDate: DateTime(2026),
          ),
        ],
        hardware: [
          HardwarePricingRule(
            hardwareType: 'hinge',
            hardwareCode: 'hinge_soft_close',
            hardwareName: '缓冲铰链',
            unitPrice: 12,
            effectiveDate: DateTime(2026),
          ),
          HardwarePricingRule(
            hardwareType: 'handle',
            hardwareCode: 'handle_modern_silver',
            hardwareName: '现代银色拉手',
            unitPrice: 25,
            effectiveDate: DateTime(2026),
          ),
        ],
        discountTiers: const [
          DiscountTier(threshold: 10000, discountRate: 0.02),
          DiscountTier(threshold: 20000, discountRate: 0.05),
        ],
      );

  double getBoardPrice(String materialCode, double thickness) {
    final rule = boards.firstWhere(
      (r) => r.materialCode == materialCode && r.thickness == thickness,
      orElse: () => boards.firstWhere(
        (r) => r.materialCode == materialCode,
        orElse: () => boards.first,
      ),
    );
    return rule.unitPricePerM2;
  }

  double getHardwarePrice(String code) {
    return hardware
        .firstWhere(
          (h) => h.hardwareCode == code,
          orElse: () => hardware.first,
        )
        .unitPrice;
  }

  double getDiscount(double subtotal) {
    var rate = 0.0;
    for (final tier in discountTiers) {
      if (subtotal >= tier.threshold) {
        rate = tier.discountRate;
      }
    }
    return subtotal * rate;
  }
}

@freezed
abstract class DiscountTier with _$DiscountTier {
  const factory DiscountTier({
    required double threshold,
    required double discountRate,
  }) = _DiscountTier;

  factory DiscountTier.fromJson(Map<String, dynamic> json) =>
      _$DiscountTierFromJson(json);
}
