/// Model data Modul 4: Repair & Clothing Lifecycle.
///
/// Field dan pilihan mengikuti `ConditionRecord` di app Django `lifecycle`
/// (`/api/lifecycle/records/`).
library;

/// Satu pilihan dropdown: nilai yang dikirim ke server dan labelnya.
class LifecycleChoice {
  const LifecycleChoice(this.value, this.label);

  final String value;
  final String label;
}

/// Pilihan kondisi, status, dan rekomendasi. Sama dengan `TextChoices` di
/// `lifecycle/models.py`.
class LifecycleChoices {
  const LifecycleChoices._();

  static const conditions = [
    LifecycleChoice('good', 'Masih bagus'),
    LifecycleChoice('minor', 'Rusak ringan'),
    LifecycleChoice('major', 'Rusak berat'),
    LifecycleChoice('worn_out', 'Tidak layak pakai'),
  ];

  static const statuses = [
    LifecycleChoice('pending', 'Belum ditindaklanjuti'),
    LifecycleChoice('in_progress', 'Sedang dikerjakan'),
    LifecycleChoice('done', 'Selesai'),
  ];

  static const recommendations = [
    LifecycleChoice('repair', 'Repair'),
    LifecycleChoice('reuse', 'Reuse'),
    LifecycleChoice('recycle', 'Recycle'),
  ];

  /// Pratinjau rekomendasi di formulir. Server tetap menentukan nilai akhirnya
  /// lewat `recommend()` di `lifecycle/services.py`.
  static String recommend(String condition) {
    switch (condition) {
      case 'good':
        return 'reuse';
      case 'worn_out':
        return 'recycle';
      default:
        return 'repair';
    }
  }

  /// Label untuk [value] dari daftar [choices], atau [value] itu sendiri.
  static String labelOf(List<LifecycleChoice> choices, String value) {
    for (final choice in choices) {
      if (choice.value == value) {
        return choice.label;
      }
    }
    return value;
  }
}

/// Catatan kondisi satu pakaian milik pengguna yang login.
class ConditionRecord {
  const ConditionRecord({
    required this.id,
    required this.item,
    required this.itemName,
    required this.condition,
    required this.conditionDisplay,
    required this.damageDescription,
    required this.notes,
    required this.recommendation,
    required this.recommendationDisplay,
    required this.status,
    required this.statusDisplay,
    this.createdAt,
  });

  factory ConditionRecord.fromJson(Map<String, dynamic> json) {
    final condition = json['condition'] as String? ?? '';
    final recommendation = json['recommendation'] as String? ?? '';
    final status = json['status'] as String? ?? 'pending';
    final createdAt = json['created_at'] as String?;
    return ConditionRecord(
      id: json['id'].toString(),
      item: json['item'].toString(),
      itemName: json['item_name'] as String? ?? '-',
      condition: condition,
      conditionDisplay:
          json['condition_display'] as String? ??
          LifecycleChoices.labelOf(LifecycleChoices.conditions, condition),
      damageDescription: json['damage_description'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      recommendation: recommendation,
      recommendationDisplay:
          json['recommendation_display'] as String? ??
          LifecycleChoices.labelOf(
            LifecycleChoices.recommendations,
            recommendation,
          ),
      status: status,
      statusDisplay:
          json['status_display'] as String? ??
          LifecycleChoices.labelOf(LifecycleChoices.statuses, status),
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }

  final String id;

  /// UUID pakaian di modul Wardrobe.
  final String item;
  final String itemName;
  final String condition;
  final String conditionDisplay;
  final String damageDescription;
  final String notes;

  /// `repair`, `reuse`, atau `recycle`; ditentukan server dari kondisi.
  final String recommendation;
  final String recommendationDisplay;
  final String status;
  final String statusDisplay;
  final DateTime? createdAt;

  /// Ringkasan di kartu, misalnya "Rusak ringan · Kancing lepas".
  String get summary => damageDescription.isEmpty
      ? conditionDisplay
      : '$conditionDisplay · $damageDescription';
}

/// Isian formulir yang dikirim saat membuat atau mengubah catatan. Hanya
/// field yang boleh ditulis menurut `ConditionRecordSerializer`.
class ConditionRecordInput {
  const ConditionRecordInput({
    required this.item,
    required this.condition,
    this.damageDescription = '',
    this.notes = '',
    this.status = 'pending',
  });

  final String item;
  final String condition;
  final String damageDescription;
  final String notes;
  final String status;

  Map<String, dynamic> toJson() => {
    'item': item,
    'condition': condition,
    'damage_description': damageDescription,
    'notes': notes,
    'status': status,
  };
}

/// Pakaian dari modul Wardrobe (`/api/wardrobe/`) untuk pilihan dropdown.
class ClothingOption {
  const ClothingOption({required this.id, required this.name, this.category});

  factory ClothingOption.fromJson(Map<String, dynamic> json) => ClothingOption(
    id: json['id'].toString(),
    name: json['name'] as String? ?? '-',
    category: json['category'] as String?,
  );

  final String id;
  final String name;
  final String? category;
}
