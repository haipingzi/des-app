enum DesignType {
  inStore,
  onSite;

  String get value => switch (this) {
        inStore => 'in_store',
        onSite => 'on_site',
      };

  static DesignType fromValue(String value) =>
      DesignType.values.firstWhere((e) => e.value == value, orElse: () => onSite);
}

enum ProjectStatus {
  draft,
  designed,
  quoted,
  ordered;

  String get value => switch (this) {
        draft => 'draft',
        designed => 'designed',
        quoted => 'quoted',
        ordered => 'ordered',
      };

  static ProjectStatus fromValue(String value) =>
      ProjectStatus.values.firstWhere((e) => e.value == value, orElse: () => draft);

  String get label => switch (this) {
        draft => '草稿',
        designed => '已设计',
        quoted => '已报价',
        ordered => '已下单',
      };
}

enum CabinetType {
  wardrobe,
  bookcase,
  tvStand,
  cabinet,
  other;

  String get label => switch (this) {
        wardrobe => '衣柜',
        bookcase => '书柜',
        tvStand => '电视柜',
        cabinet => '橱柜',
        other => '其他',
      };
}

enum BoardType {
  side,
  top,
  bottom,
  shelf,
  back,
  door;

  String get label => switch (this) {
        side => '侧板',
        top => '顶板',
        bottom => '底板',
        shelf => '层板',
        back => '背板',
        door => '门板',
      };
}

enum BoardEdgeType { none, thin, thick }

enum HardwareType { hinge, handle, drawerSlide, rail, other }

extension HardwareTypeLabel on HardwareType {
  String get label => switch (this) {
        HardwareType.hinge => '铰链',
        HardwareType.handle => '拉手',
        HardwareType.drawerSlide => '导轨',
        HardwareType.rail => '挂轨',
        HardwareType.other => '五金',
      };
}

enum SyncStatus { idle, syncing, synced, error }
