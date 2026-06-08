import 'package:freezed_annotation/freezed_annotation.dart';

part 'vector3.freezed.dart';
part 'vector3.g.dart';

@freezed
class Vector3 with _$Vector3 {
  const factory Vector3({
    @Default(0) double x,
    @Default(0) double y,
    @Default(0) double z,
  }) = _Vector3;

  factory Vector3.fromJson(Map<String, dynamic> json) => _$Vector3FromJson(json);
}

@freezed
class CabinetDimensions with _$CabinetDimensions {
  const factory CabinetDimensions({
    required double width,
    required double height,
    required double depth,
  }) = _CabinetDimensions;

  factory CabinetDimensions.fromJson(Map<String, dynamic> json) =>
      _$CabinetDimensionsFromJson(json);

  factory CabinetDimensions.defaultWardrobe() => const CabinetDimensions(
        width: 2000,
        height: 2400,
        depth: 600,
      );
}
