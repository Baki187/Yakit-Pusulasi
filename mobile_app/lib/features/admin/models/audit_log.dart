/// Olayın ayrıntısı; alanların hepsi isteğe bağlıdır.
class AuditDetails {
  final String? operation;
  final String? name;
  final String? from;
  final String? to;

  const AuditDetails({this.operation, this.name, this.from, this.to});

  factory AuditDetails.fromJson(Map<String, dynamic> json) => AuditDetails(
        operation: json['operation'] as String?,
        name: json['name'] as String?,
        from: json['from'] as String?,
        to: json['to'] as String?,
      );
}

/// Denetim kaydının bir satırı (`GET /api/admin/audit-logs`).
class AuditLog {
  /// Sunucunun yazdığı olaylar; filtre seçenekleri bu sıradadır.
  static const List<String> actions = [
    'REGISTER',
    'LOGIN',
    'LOGIN_FAILED',
    'LOGOUT',
    'PASSWORD_CHANGED',
    'ACCOUNT_DELETED',
    'ROLE_ASSIGNED',
    'USER_BLOCKED',
    'USER_UNBLOCKED',
    'FUEL_PRICE_UPDATED',
    'TOLL_UPDATED',
    'CATALOG_CHANGED',
    'SUGGESTION_APPROVED',
    'SUGGESTION_REJECTED',
    'SETTING_CHANGED',
    'TOKEN_REUSE_DETECTED',
  ];

  final int id;
  final String action;

  /// Otomatik işlemde veya hesap silindiyse `null`.
  final String? actorName;
  final String? targetType;

  /// Kimlik, yakıt türü veya ayar anahtarı.
  final String? targetId;
  final String? targetName;
  final AuditDetails details;
  final DateTime createdAt;

  const AuditLog({
    required this.id,
    required this.action,
    this.actorName,
    this.targetType,
    this.targetId,
    this.targetName,
    this.details = const AuditDetails(),
    required this.createdAt,
  });

  factory AuditLog.fromJson(Map<String, dynamic> json) => AuditLog(
        id: json['id'] as int,
        action: json['action'] as String,
        actorName: json['actorName'] as String?,
        targetType: json['targetType'] as String?,
        targetId: json['targetId'] as String?,
        targetName: json['targetName'] as String?,
        details: json['details'] == null
            ? const AuditDetails()
            : AuditDetails.fromJson(json['details'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
