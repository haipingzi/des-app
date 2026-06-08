import '../../core/constants.dart';
import '../../domain/entities/cabinet.dart';
import '../../domain/entities/pricing_rules.dart';
import '../../domain/entities/quotation.dart';
import '../../domain/repositories/pricing_rule_repository.dart';

class QuotationEngine {
  QuotationEngine(this._ruleRepo);

  final PricingRuleRepository _ruleRepo;

  Future<QuotationResult> calculate(List<Cabinet> cabinets) async {
    final rules = await _ruleRepo.getRules();
    return calculateSync(cabinets, rules);
  }

  QuotationResult calculateSync(List<Cabinet> cabinets, [PricingRules? rulesOverride]) {
    final rules = rulesOverride ?? PricingRules.defaults();
    final items = <BOMItem>[];

    for (final cabinet in cabinets) {
      for (final board in cabinet.boards) {
        final area = (board.width * board.height) / 1_000_000;
        final unitPrice = rules.getBoardPrice(board.materialCode, board.thickness);
        final quantity = area * AppConstants.boardWasteFactor;
        items.add(
          BOMItem(
            name: '${board.type.label} (${cabinet.type.label})',
            materialCode: board.materialCode,
            quantity: quantity,
            unit: 'm²',
            unitPrice: unitPrice,
            amount: quantity * unitPrice,
          ),
        );
      }

      final backArea =
          (cabinet.dimensions.width * cabinet.dimensions.height) / 1_000_000;
      final backPrice = rules.getBoardPrice('back_board_5mm', 5);
      final backQty = backArea * AppConstants.boardWasteFactor;
      items.add(
        BOMItem(
          name: '背板 (${cabinet.type.label})',
          materialCode: 'back_board_5mm',
          quantity: backQty,
          unit: 'm²',
          unitPrice: backPrice,
          amount: backQty * backPrice,
        ),
      );

      for (final hw in cabinet.hardware) {
        final price = rules.getHardwarePrice(hw.code);
        items.add(
          BOMItem(
            name: hw.type.name,
            materialCode: hw.code,
            quantity: hw.quantity.toDouble(),
            unit: '件',
            unitPrice: price,
            amount: price * hw.quantity,
          ),
        );
      }
    }

    final subtotal = items.fold<double>(0, (sum, item) => sum + item.amount);
    final discount = rules.getDiscount(subtotal);
    return QuotationResult(
      items: items,
      subtotal: subtotal,
      discount: discount,
      total: subtotal - discount,
      calculatedAt: DateTime.now(),
    );
  }
}
