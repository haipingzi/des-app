import 'package:freezed_annotation/freezed_annotation.dart';

part 'quotation.freezed.dart';
part 'quotation.g.dart';

@freezed
class BOMItem with _$BOMItem {
  const factory BOMItem({
    required String name,
    required String materialCode,
    required double quantity,
    required String unit,
    required double unitPrice,
    required double amount,
  }) = _BOMItem;

  factory BOMItem.fromJson(Map<String, dynamic> json) => _$BOMItemFromJson(json);
}

@freezed
class QuotationResult with _$QuotationResult {
  const factory QuotationResult({
    required List<BOMItem> items,
    required double subtotal,
    required double discount,
    required double total,
    required DateTime calculatedAt,
  }) = _QuotationResult;

  factory QuotationResult.fromJson(Map<String, dynamic> json) =>
      _$QuotationResultFromJson(json);
}

@freezed
class BOMResult with _$BOMResult {
  const factory BOMResult({
    required List<BOMItem> items,
    required DateTime calculatedAt,
  }) = _BOMResult;

  factory BOMResult.fromJson(Map<String, dynamic> json) => _$BOMResultFromJson(json);
}
