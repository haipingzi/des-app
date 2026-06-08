import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/pricing_rules.dart';
import '../../domain/entities/showcase_item.dart';
import '../../domain/repositories/pricing_rule_repository.dart';
import '../local/app_database.dart';

class PricingRuleRepositoryImpl implements PricingRuleRepository {
  PricingRuleRepositoryImpl({
    required AppDatabase localDb,
    SupabaseClient? remoteDb,
  })  : _localDb = localDb,
        _remoteDb = remoteDb;

  final AppDatabase _localDb;
  final SupabaseClient? _remoteDb;

  @override
  Future<PricingRules> getRules() async {
    final cache = await _localDb.getPricingRulesCache();
    if (cache != null) {
      return PricingRules.fromJson(jsonDecode(cache.rulesJson) as Map<String, dynamic>);
    }
    return PricingRules.defaults();
  }

  @override
  Future<void> updateLocalCache(PricingRules rules) async {
    await _localDb.savePricingRulesCache(jsonEncode(rules.toJson()));
  }

  Future<PricingRules> syncFromRemote() async {
    if (_remoteDb == null) {
      return getRules();
    }

    final boards = await _remoteDb!
        .from('pricing_rules_boards')
        .select()
        .then((rows) => (rows as List)
            .map((r) => BoardPricingRule(
                  materialCode: r['material_code'] as String,
                  materialName: r['material_name'] as String,
                  thickness: (r['thickness'] as num).toDouble(),
                  unitPricePerM2: (r['unit_price_per_m2'] as num).toDouble(),
                  effectiveDate: DateTime.parse(r['effective_date'] as String),
                  expiredDate: r['expired_date'] != null
                      ? DateTime.parse(r['expired_date'] as String)
                      : null,
                ))
            .toList());

    final hardware = await _remoteDb!
        .from('pricing_rules_hardware')
        .select()
        .then((rows) => (rows as List)
            .map((r) => HardwarePricingRule(
                  hardwareType: r['hardware_type'] as String,
                  hardwareCode: r['hardware_code'] as String,
                  hardwareName: r['hardware_name'] as String,
                  unitPrice: (r['unit_price'] as num).toDouble(),
                  effectiveDate: DateTime.parse(r['effective_date'] as String),
                ))
            .toList());

    final rules = PricingRules(boards: boards, hardware: hardware);
    await updateLocalCache(rules);
    return rules;
  }
}

class ShowcaseRepositoryImpl implements ShowcaseRepository {
  ShowcaseRepositoryImpl({SupabaseClient? remoteDb}) : _remoteDb = remoteDb;

  final SupabaseClient? _remoteDb;

  @override
  Future<List<ShowcaseItem>> getPublished({
    String? style,
    String? roomType,
  }) async {
    if (_remoteDb == null) {
      return _mockShowcaseItems(style: style, roomType: roomType);
    }

    var filter = _remoteDb!.from('showcase_items').select().eq('is_published', true);
    if (style != null) {
      filter = filter.eq('style', style);
    }
    if (roomType != null) {
      filter = filter.eq('room_type', roomType);
    }

    final rows = await filter.order('sort_order');
    return (rows as List).map((r) => ShowcaseItem.fromJson({
          'id': r['id'],
          'title': r['title'],
          'description': r['description'],
          'style': r['style'],
          'roomType': r['room_type'],
          'areaRange': r['area_range'],
          'thumbnailUrl': r['thumbnail_url'],
          'modelSnapshot': r['model_snapshot'] ?? {},
          'referencePrice': r['reference_price'],
          'isPublished': r['is_published'],
          'sortOrder': r['sort_order'],
        })).toList();
  }

  List<ShowcaseItem> _mockShowcaseItems({String? style, String? roomType}) {
    final items = [
      ShowcaseItem(
        id: 'mock-1',
        title: '现代简约卧室衣柜',
        description: '2000×2400×600 平板门衣柜',
        style: '现代',
        roomType: '卧室',
        areaRange: '15-20m²',
        thumbnailUrl: '',
        modelSnapshot: const {'cabinetType': 'wardrobe', 'count': 1},
        referencePrice: 5800,
      ),
      ShowcaseItem(
        id: 'mock-2',
        title: '北欧风客厅电视柜',
        description: '1800×450×400 悬浮电视柜',
        style: '北欧',
        roomType: '客厅',
        areaRange: '20-30m²',
        thumbnailUrl: '',
        modelSnapshot: const {'cabinetType': 'tvStand', 'count': 1},
      ),
      ShowcaseItem(
        id: 'mock-3',
        title: '新中式书房书柜',
        description: '1200×2200×350 开放式书柜',
        style: '新中式',
        roomType: '书房',
        areaRange: '10-15m²',
        thumbnailUrl: '',
        modelSnapshot: const {'cabinetType': 'bookcase', 'count': 1},
      ),
    ];

    return items.where((item) {
      final styleMatch = style == null || item.style == style;
      final roomMatch = roomType == null || item.roomType == roomType;
      return styleMatch && roomMatch;
    }).toList();
  }
}
