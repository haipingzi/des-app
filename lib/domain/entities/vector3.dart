import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'vector3.freezed.dart';
part 'vector3.g.dart';

@freezed
abstract class Vector3 with _$Vector3 {
  const factory Vector3({
    @Default(0) double x,
    @Default(0) double y,
    @Default(0) double z,
  }) = _Vector3;

  factory Vector3.fromJson(Map<String, dynamic> json) => _$Vector3FromJson(json);
}

@freezed
abstract class CabinetDimensions with _$CabinetDimensions {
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

  factory CabinetDimensions.forType(CabinetType type) => switch (type) {
        CabinetType.wardrobe => CabinetDimensions.defaultWardrobe(),
        CabinetType.bookcase => const CabinetDimensions(
            width: 1200,
            height: 2200,
            depth: 350,
          ),
        CabinetType.tvStand => const CabinetDimensions(
            width: 1800,
            height: 450,
            depth: 400,
          ),
        CabinetType.cabinet => const CabinetDimensions(
            width: 900,
            height: 850,
            depth: 580,
          ),
        CabinetType.other => const CabinetDimensions(
            width: 1000,
            height: 1000,
            depth: 500,
          ),
      };
}
