import '../../domain/entities/enums.dart';

class HardwareOption {
  const HardwareOption({
    required this.code,
    required this.label,
    required this.type,
  });

  final String code;
  final String label;
  final HardwareType type;
}

abstract final class HardwareCatalog {
  static const options = [
    HardwareOption(
      code: 'handle_modern_silver',
      label: '现代银色拉手',
      type: HardwareType.handle,
    ),
    HardwareOption(
      code: 'handle_modern_black',
      label: '现代黑色拉手',
      type: HardwareType.handle,
    ),
    HardwareOption(
      code: 'hinge_soft_close',
      label: '缓冲铰链',
      type: HardwareType.hinge,
    ),
    HardwareOption(
      code: 'drawer_slide_soft',
      label: '缓冲导轨',
      type: HardwareType.drawerSlide,
    ),
  ];

  static List<HardwareOption> forType(HardwareType type) =>
      options.where((o) => o.type == type).toList();

  static HardwareOption? find(String code) {
    for (final o in options) {
      if (o.code == code) return o;
    }
    return null;
  }
}
