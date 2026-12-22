/// Kullanıcı listesinin satırı.
class AdminUserSummary {
  final int id;
  final String email;
  final String displayName;
  final String role;
  final String status;

  const AdminUserSummary({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
  });

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) =>
      AdminUserSummary(
        id: json['id'] as int,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        role: json['role'] as String,
        status: json['status'] as String,
      );
}

/// `GET /api/admin/users/{id}` yanıtı.
class AdminUserDetail {
  static const String roleUser = 'USER';
  static const String roleAdmin = 'ADMIN';
  static const String roleSuperAdmin = 'SUPER_ADMIN';
  static const String blocked = 'blocked';

  final int id;
  final String email;
  final String displayName;
  final String role;
  final String status;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
  final int vehicleCount;

  const AdminUserDetail({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    this.createdAt,
    this.lastLoginAt,
    required this.vehicleCount,
  });

  factory AdminUserDetail.fromJson(Map<String, dynamic> json) =>
      AdminUserDetail(
        id: json['id'] as int,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        role: json['role'] as String,
        status: json['status'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
        lastLoginAt: DateTime.tryParse(json['lastLoginAt'] as String? ?? ''),
        vehicleCount: json['vehicleCount'] as int,
      );

  bool get isBlocked => status == blocked;
}
