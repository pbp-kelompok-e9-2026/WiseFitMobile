/// Model data modul Carbon Footprint. Bentuknya mengikuti respons REST API Django
/// (`/api/carbon/...` dan `/api/auth/...`). Angka desimal dikirim server sebagai
/// angka JSON, tapi parser di sini juga menerima string supaya tidak rapuh.
typedef CarbonJson = Map<String, dynamic>;

double _d(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

double? _dn(Object? v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int _i(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String _s(Object? v) => v?.toString() ?? '';

List<CarbonJson> _list(Object? v) {
  if (v is! List) return <CarbonJson>[];
  return v.whereType<Map<String, dynamic>>().toList();
}

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;

// ---------------------------------------------------------------- pengguna

class CarbonUser {
  const CarbonUser({
    required this.id,
    required this.username,
    required this.role,
    required this.canOpenAnalyzer,
  });

  factory CarbonUser.fromJson(CarbonJson json) => CarbonUser(
        id: _i(json['id']),
        username: _s(json['username']),
        role: _s(json['role']),
        canOpenAnalyzer: json['can_open_analyzer'] == true,
      );

  final int id;
  final String username;

  /// `user`, `analyzer`, atau `superuser`.
  final String role;
  final bool canOpenAnalyzer;

  bool get isAnalyzer => role == 'analyzer';
  bool get isSuperuser => role == 'superuser';

  /// Akun Analyzer ditolak (403) di halaman pribadi, sama seperti versi web.
  bool get canUsePersonalPages => !isAnalyzer;

  String get initial =>
      username.isEmpty ? '?' : username.substring(0, 1).toUpperCase();

  String get roleLabel => switch (role) {
        'analyzer' => 'ANALYZER',
        'superuser' => 'SUPERUSER',
        _ => 'MY ACCOUNT',
      };
}

// ----------------------------------------------------------------- pilihan

class CarbonChoice {
  const CarbonChoice(this.value, this.label);

  factory CarbonChoice.fromJson(CarbonJson json) =>
      CarbonChoice(_s(json['value']), _s(json['label']));

  final String value;
  final String label;
}

class CarbonCategory extends CarbonChoice {
  const CarbonCategory(super.value, super.label, this.defaultWeightKg);

  factory CarbonCategory.fromJson(CarbonJson json) => CarbonCategory(
        _s(json['value']),
        _s(json['label']),
        _dn(json['default_weight_kg']),
      );

  final double? defaultWeightKg;
}

class CarbonOptions {
  const CarbonOptions({
    required this.materials,
    required this.categories,
    required this.sorts,
    required this.sources,
    required this.currency,
  });

  factory CarbonOptions.fromJson(CarbonJson json) => CarbonOptions(
        materials: _list(json['materials']).map(CarbonChoice.fromJson).toList(),
        categories:
            _list(json['categories']).map(CarbonCategory.fromJson).toList(),
        sorts: _list(json['sorts']).map(CarbonChoice.fromJson).toList(),
        sources: _list(json['sources']).map(CarbonChoice.fromJson).toList(),
        currency: _s(json['currency']).isEmpty ? 'Rp' : _s(json['currency']),
      );

  final List<CarbonChoice> materials;
  final List<CarbonCategory> categories;
  final List<CarbonChoice> sorts;
  final List<CarbonChoice> sources;
  final String currency;

  String materialLabel(String value) => _labelOf(materials, value);
  String categoryLabel(String value) => _labelOf(categories, value);

  double? defaultWeight(String? category) {
    for (final c in categories) {
      if (c.value == category) return c.defaultWeightKg;
    }
    return null;
  }

  static String _labelOf(List<CarbonChoice> list, String value) {
    for (final c in list) {
      if (c.value == value) return c.label;
    }
    return value;
  }
}

// --------------------------------------------------------------- estimasi

class CarbonEstimate {
  const CarbonEstimate({
    required this.id,
    required this.name,
    required this.category,
    required this.material,
    required this.weightKg,
    required this.price,
    required this.estimatedWears,
    required this.co2eKg,
    required this.source,
    required this.costPerWear,
    required this.score,
    required this.barPct,
    required this.updatedAt,
  });

  factory CarbonEstimate.fromJson(CarbonJson json) => CarbonEstimate(
        id: _i(json['id']),
        name: _s(json['name']),
        category: _s(json['category']),
        material: _s(json['material']),
        weightKg: _d(json['weight_kg']),
        price: _dn(json['price']),
        estimatedWears: _i(json['estimated_wears'], 1),
        co2eKg: _d(json['co2e_kg']),
        source: _s(json['source']),
        costPerWear: _dn(json['cost_per_wear']),
        score: _i(json['score']),
        barPct: _i(json['bar_pct']),
        updatedAt: _date(json['updated_at']),
      );

  final int id;
  final String name;
  final String category;
  final String material;
  final double weightKg;
  final double? price;
  final int estimatedWears;
  final double co2eKg;

  /// `climatiq` atau `fallback` (estimasi offline).
  final String source;
  final double? costPerWear;
  final int score;

  /// Panjang batang 0 sampai 100, relatif terhadap nilai tertinggi di hasil filter.
  final int barPct;
  final DateTime? updatedAt;

  bool get isClimatiq => source == 'climatiq';
}

class CarbonPage<T> {
  const CarbonPage({
    required this.items,
    required this.count,
    required this.page,
    required this.totalPages,
    required this.hasNext,
  });

  factory CarbonPage.fromJson(CarbonJson json, T Function(CarbonJson) parse) =>
      CarbonPage<T>(
        items: _list(json['results']).map(parse).toList(),
        count: _i(json['count']),
        page: _i(json['page'], 1),
        totalPages: _i(json['total_pages'], 1),
        hasNext: json['next'] != null,
      );

  final List<T> items;
  final int count;
  final int page;
  final int totalPages;
  final bool hasNext;
}

// ---------------------------------------------------------------- Numbers

class NumbersStats {
  const NumbersStats({
    required this.wears,
    required this.dots,
    required this.costPerWear,
    required this.costPct,
    required this.carbonKg,
    required this.carbonPct,
    required this.score,
    required this.scorePct,
  });

  factory NumbersStats.fromJson(CarbonJson json) => NumbersStats(
        wears: _i(json['wears']),
        dots: (json['dots'] is List)
            ? (json['dots'] as List).map((e) => e == true).toList()
            : <bool>[],
        costPerWear: _dn(json['cost_per_wear']),
        costPct: _i(json['cost_pct']),
        carbonKg: _d(json['carbon_kg']),
        carbonPct: _i(json['carbon_pct']),
        score: _i(json['score']),
        scorePct: _i(json['score_pct']),
      );

  final int wears;
  final List<bool> dots;
  final double? costPerWear;
  final int costPct;
  final double carbonKg;
  final int carbonPct;
  final int score;
  final int scorePct;
}

class NumbersItemRef {
  const NumbersItemRef(this.id, this.name);
  final int id;
  final String name;
}

class NumbersData {
  const NumbersData({
    required this.item,
    required this.stats,
    required this.items,
    required this.currency,
  });

  factory NumbersData.fromJson(CarbonJson json) {
    final item = json['item'];
    final stats = json['stats'];
    return NumbersData(
      item: item is Map<String, dynamic> ? CarbonEstimate.fromJson(item) : null,
      stats:
          stats is Map<String, dynamic> ? NumbersStats.fromJson(stats) : null,
      items: _list(json['items'])
          .map((e) => NumbersItemRef(_i(e['id']), _s(e['name'])))
          .toList(),
      currency: _s(json['currency']).isEmpty ? 'Rp' : _s(json['currency']),
    );
  }

  final CarbonEstimate? item;
  final NumbersStats? stats;
  final List<NumbersItemRef> items;
  final String currency;
}

// --------------------------------------------------------------- pratinjau

class CarbonPreview {
  const CarbonPreview({
    required this.co2e,
    required this.weight,
    required this.wears,
    required this.costPerWear,
    required this.score,
    required this.willUseClimatiq,
    required this.currency,
  });

  factory CarbonPreview.fromJson(CarbonJson json) => CarbonPreview(
        co2e: _d(json['co2e']),
        weight: _d(json['weight']),
        wears: _i(json['wears']),
        costPerWear: _dn(json['cost_per_wear']),
        score: _i(json['score']),
        willUseClimatiq: json['will_use_climatiq'] == true,
        currency: _s(json['currency']).isEmpty ? 'Rp' : _s(json['currency']),
      );

  final double co2e;
  final double weight;
  final int wears;
  final double? costPerWear;
  final int score;
  final bool willUseClimatiq;
  final String currency;
}

// ---------------------------------------------------------------- Analyzer

class GroupStat {
  const GroupStat({
    required this.label,
    required this.count,
    required this.avgCo2e,
    required this.avgPerWear,
    required this.barPct,
  });

  factory GroupStat.fromJson(CarbonJson json) => GroupStat(
        label: _s(json['label']),
        count: _i(json['count']),
        avgCo2e: _d(json['avg_co2e']),
        avgPerWear: _d(json['avg_per_wear']),
        barPct: _i(json['bar_pct']),
      );

  final String label;
  final int count;
  final double avgCo2e;
  final double avgPerWear;
  final int barPct;
}

class TopEmission {
  const TopEmission({
    required this.categoryLabel,
    required this.materialLabel,
    required this.source,
    required this.co2e,
    required this.perWear,
    required this.score,
  });

  factory TopEmission.fromJson(CarbonJson json) => TopEmission(
        categoryLabel: _s(json['category_label']),
        materialLabel: _s(json['material_label']),
        source: _s(json['source']),
        co2e: _d(json['co2e']),
        perWear: _d(json['per_wear']),
        score: _i(json['score']),
      );

  final String categoryLabel;
  final String materialLabel;
  final String source;
  final double co2e;
  final double perWear;
  final int score;
}

class CarbonAnalysis {
  const CarbonAnalysis({
    required this.total,
    required this.users,
    required this.avgCo2e,
    required this.avgScore,
    required this.climatiqPct,
    required this.fallbackPct,
    required this.scoreLow,
    required this.scoreMid,
    required this.scoreHigh,
    required this.byMaterial,
    required this.byCategory,
    required this.top,
    required this.filtered,
  });

  /// [json] adalah isi respons penuh: `{analysis: {...}, filters: {...}, filtered: bool}`.
  factory CarbonAnalysis.fromJson(CarbonJson json) {
    final a = json['analysis'] is Map<String, dynamic>
        ? json['analysis'] as CarbonJson
        : <String, dynamic>{};
    return CarbonAnalysis(
      total: _i(a['total']),
      users: _i(a['users']),
      avgCo2e: _d(a['avg_co2e']),
      avgScore: _i(a['avg_score']),
      climatiqPct: _i(a['climatiq_pct']),
      fallbackPct: _i(a['fallback_pct']),
      scoreLow: _i(a['score_low']),
      scoreMid: _i(a['score_mid']),
      scoreHigh: _i(a['score_high']),
      byMaterial: _list(a['by_material']).map(GroupStat.fromJson).toList(),
      byCategory: _list(a['by_category']).map(GroupStat.fromJson).toList(),
      top: _list(a['top']).map(TopEmission.fromJson).toList(),
      filtered: json['filtered'] == true,
    );
  }

  final int total;
  final int users;
  final double avgCo2e;
  final int avgScore;
  final int climatiqPct;
  final int fallbackPct;
  final int scoreLow;
  final int scoreMid;
  final int scoreHigh;
  final List<GroupStat> byMaterial;
  final List<GroupStat> byCategory;
  final List<TopEmission> top;
  final bool filtered;
}

class FactorRow {
  const FactorRow({
    required this.key,
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.changed,
  });

  factory FactorRow.fromJson(CarbonJson json) => FactorRow(
        key: _s(json['key']),
        label: _s(json['label']),
        value: _d(json['value']),
        defaultValue: _d(json['default']),
        changed: json['changed'] == true,
      );

  final String key;
  final String label;
  final double value;
  final double defaultValue;
  final bool changed;
}

class CarbonFactors {
  const CarbonFactors({
    required this.materials,
    required this.categories,
    required this.offlineCount,
    this.recalculated = 0,
    this.message,
  });

  factory CarbonFactors.fromJson(CarbonJson json) => CarbonFactors(
        materials: _list(json['materials']).map(FactorRow.fromJson).toList(),
        categories: _list(json['categories']).map(FactorRow.fromJson).toList(),
        offlineCount: _i(json['offline_count']),
        recalculated: _i(json['recalculated']),
        message: json['message'] is String ? json['message'] as String : null,
      );

  final List<FactorRow> materials;
  final List<FactorRow> categories;

  /// Jumlah estimasi offline yang bisa dihitung ulang.
  final int offlineCount;
  final int recalculated;
  final String? message;
}
