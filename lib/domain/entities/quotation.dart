import 'package:freezed_annotation/freezed_annotation.dart';

part 'quotation.freezed.dart';
part 'quotation.g.dart';

@freezed
abstract class QuotationHistoryEntry with _$QuotationHistoryEntry {
  const factory QuotationHistoryEntry({
    required QuotationResult result,
    required DateTime savedAt,
    @Default('manual') String trigger,
  }) = _QuotationHistoryEntry;

  factory QuotationHistoryEntry.fromJson(Map<String, dynamic> json) =>
      _$QuotationHistoryEntryFromJson(json);
}

@freezed
abstract class BOMItem with _$BOMItem {
  const factory BOMItem({
    required String name,
    required String materialCode,
    required double quantity,
    required String unit,
    required double unitPrice,
    required double amount,
    @Default('') String cabinetId,
    @Default('') String cabinetLabel,
  }) = _BOMItem;

  factory BOMItem.fromJson(Map<String, dynamic> json) => _$BOMItemFromJson(json);
}

@freezed
abstract class QuotationResult with _$QuotationResult {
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
abstract class BOMResult with _$BOMResult {
  const factory BOMResult({
    required List<BOMItem> items,
    required DateTime calculatedAt,
  }) = _BOMResult;

  factory BOMResult.fromJson(Map<String, dynamic> json) => _$BOMResultFromJson(json);
}
