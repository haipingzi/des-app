import 'package:freezed_annotation/freezed_annotation.dart';

part 'showcase_item.freezed.dart';
part 'showcase_item.g.dart';

@freezed
abstract class ShowcaseItem with _$ShowcaseItem {
  const factory ShowcaseItem({
    required String id,
    required String title,
    String? description,
    required String style,
    required String roomType,
    String? areaRange,
    required String thumbnailUrl,
    required Map<String, dynamic> modelSnapshot,
    double? referencePrice,
    @Default(true) bool isPublished,
    @Default(0) int sortOrder,
  }) = _ShowcaseItem;

  factory ShowcaseItem.fromJson(Map<String, dynamic> json) =>
      _$ShowcaseItemFromJson(json);
}
