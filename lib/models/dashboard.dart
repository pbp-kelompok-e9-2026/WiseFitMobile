/// Model data Modul 5: Dashboard, Profile & Eco Challenge.
///
/// Field mengikuti serializer di app Django `dashboard`
/// (`/api/dashboard/summary/`, `/api/dashboard/profile/detail/`,
/// `/api/dashboard/challenges/`).
library;

typedef Json = Map<String, dynamic>;

/// Statistik ringkas dari `/api/dashboard/summary/`.
class DashboardStats {
  const DashboardStats({
    required this.itemCount,
    required this.wearsLogged,
    required this.totalSpent,
    required this.avgCostPerWear,
    required this.sustainabilityScore,
    required this.moneySaved,
    required this.carbonSavedKg,
    required this.activeChallenges,
    required this.completedChallenges,
  });

  factory DashboardStats.fromJson(Json json) => DashboardStats(
    itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
    wearsLogged: (json['wears_logged'] as num?)?.toInt() ?? 0,
    totalSpent: (json['total_spent'] as num?)?.toDouble() ?? 0,
    avgCostPerWear: (json['avg_cost_per_wear'] as num?)?.toDouble() ?? 0,
    sustainabilityScore: (json['sustainability_score'] as num?)?.toInt() ?? 0,
    moneySaved: (json['money_saved'] as num?)?.toDouble() ?? 0,
    carbonSavedKg: (json['carbon_saved_kg'] as num?)?.toDouble() ?? 0,
    activeChallenges: (json['active_challenges'] as num?)?.toInt() ?? 0,
    completedChallenges: (json['completed_challenges'] as num?)?.toInt() ?? 0,
  );

  final int itemCount;
  final int wearsLogged;
  final double totalSpent;
  final double avgCostPerWear;
  final int sustainabilityScore;
  final double moneySaved;
  final double carbonSavedKg;
  final int activeChallenges;
  final int completedChallenges;
}

/// Profil user + statistik, gabungan response summary.
class UserProfile {
  const UserProfile({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.address,
  });

  factory UserProfile.fromJson(Json json) => UserProfile(
    username: json['username'] as String? ?? '',
    firstName: json['first_name'] as String? ?? '',
    lastName: json['last_name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    address: json['address'] as String? ?? '',
  );

  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String address;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? username : name;
  }
}

/// Hasil lengkap `/api/dashboard/summary/`.
class DashboardSummary {
  const DashboardSummary({required this.stats, required this.profile});

  factory DashboardSummary.fromJson(Json json) => DashboardSummary(
    stats: DashboardStats.fromJson(json['stats'] as Json? ?? const {}),
    profile: UserProfile.fromJson(json['profile'] as Json? ?? const {}),
  );

  final DashboardStats stats;
  final UserProfile profile;
}

/// Input edit profil (PUT/PATCH `/api/dashboard/profile/detail/`).
class ProfileInput {
  const ProfileInput({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.address,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String address;

  Json toJson() {
    final data = <String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'address': address,
    };
    if (email.trim().isNotEmpty) data['email'] = email.trim();
    return data;
    }
}

/// Satu eco challenge dari `/api/dashboard/challenges/`.
class EcoChallenge {
  const EcoChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.unit,
    required this.unitLabel,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.joined,
    required this.myProgress,
    required this.myStatus,
    required this.myStatusLabel,
    required this.participantCount,
  });

  factory EcoChallenge.fromJson(Json json) => EcoChallenge(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: json['title'] as String? ?? '-',
    description: json['description'] as String? ?? '',
    target: (json['target'] as num?)?.toInt() ?? 0,
    unit: json['unit'] as String? ?? '',
    unitLabel: json['unit_label'] as String? ?? '',
    startDate: json['start_date'] as String? ?? '',
    endDate: json['end_date'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? true,
    joined: (json['joined'] as bool? ?? false) && json['my_status'] != 'left',
    myProgress: (json['my_progress'] as num?)?.toInt() ?? 0,
    myStatus: json['my_status'] as String? ?? '',
    myStatusLabel: json['my_status_label'] as String? ?? '',
    participantCount: (json['participant_count'] as num?)?.toInt() ?? 0,
  );

  final int id;
  final String title;
  final String description;
  final int target;
  final String unit;
  final String unitLabel;
  final String startDate;
  final String endDate;
  final bool isActive;
  final bool joined;
  final int myProgress;
  final String myStatus;
  final String myStatusLabel;
  final int participantCount;

  double get progressRatio =>
      target == 0 ? 0 : (myProgress / target).clamp(0, 1).toDouble();

  bool get isCompleted => myStatus == 'completed';
  bool get isLeft => myStatus == 'left';
}

/// Input create challenge (admin only). POST `/api/dashboard/challenges/`.
class EcoChallengeInput {
  const EcoChallengeInput({
    required this.title,
    required this.description,
    required this.target,
    required this.unit,
    required this.startDate,
    required this.endDate,
  });

  final String title;
  final String description;
  final int target;
  final String unit;
  final String startDate;
  final String endDate;

  Json toJson() => {
    'title': title,
    'description': description,
    'target': target,
    'unit': unit,
    'start_date': startDate,
    'end_date': endDate,
  };
}

/// Pilihan unit untuk form challenge.
class ChallengeUnit {
  const ChallengeUnit(this.value, this.label);
  final String value;
  final String label;
}

const challengeUnits = [
  ChallengeUnit('wears', 'Kali pakai'),
  ChallengeUnit('items', 'Item'),
  ChallengeUnit('days', 'Hari'),
  ChallengeUnit('kg_co2e', 'kg CO2e'),
];