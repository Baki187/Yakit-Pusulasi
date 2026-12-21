/// `GET /api/me` yanıtı.
class UserProfile {
  final int id;
  final String email;
  final String displayName;
  final String preferredLanguage;
  final String routeRetention;

  /// Yalnızca gösterim içindir; menü ve ekran kararları [permissions] ile verilir.
  final String role;
  final Set<String> permissions;

  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.preferredLanguage,
    required this.routeRetention,
    required this.role,
    required this.permissions,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as int,
        email: json['email'] as String,
        displayName: json['displayName'] as String,
        preferredLanguage: json['preferredLanguage'] as String,
        routeRetention: json['routeRetention'] as String,
        role: json['role'] as String,
        permissions: (json['permissions'] as List).cast<String>().toSet(),
      );

  bool hasPermission(String code) => permissions.contains(code);
}
