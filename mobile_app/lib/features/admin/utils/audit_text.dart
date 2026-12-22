import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/utils/role_label.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../models/app_setting.dart';
import '../models/audit_log.dart';

// Aşağıdaki metinlerde tanınmayan kod olduğu gibi yazılır.

String auditActionLabel(AppLocalizations l10n, String action) =>
    switch (action) {
      'REGISTER' => l10n.auditActionRegister,
      'LOGIN' => l10n.auditActionLogin,
      'LOGIN_FAILED' => l10n.auditActionLoginFailed,
      'LOGOUT' => l10n.auditActionLogout,
      'PASSWORD_CHANGED' => l10n.auditActionPasswordChanged,
      'ACCOUNT_DELETED' => l10n.auditActionAccountDeleted,
      'ROLE_ASSIGNED' => l10n.auditActionRoleAssigned,
      'USER_BLOCKED' => l10n.auditActionUserBlocked,
      'USER_UNBLOCKED' => l10n.auditActionUserUnblocked,
      'FUEL_PRICE_UPDATED' => l10n.auditActionFuelPriceUpdated,
      'TOLL_UPDATED' => l10n.auditActionTollUpdated,
      'CATALOG_CHANGED' => l10n.auditActionCatalogChanged,
      'SUGGESTION_APPROVED' => l10n.auditActionSuggestionApproved,
      'SUGGESTION_REJECTED' => l10n.auditActionSuggestionRejected,
      'SETTING_CHANGED' => l10n.auditActionSettingChanged,
      'TOKEN_REUSE_DETECTED' => l10n.auditActionTokenReuse,
      _ => action,
    };

String settingLabel(AppLocalizations l10n, String key) => switch (key) {
      AppSetting.maxVehicles => l10n.settingMaxVehicles,
      AppSetting.maxStops => l10n.settingMaxStops,
      AppSetting.fuelPriceMaxAge => l10n.settingFuelPriceAge,
      AppSetting.statsRetention => l10n.settingStatsRetention,
      _ => key,
    };

String _targetTypeLabel(AppLocalizations l10n, String type) => switch (type) {
      'user' => l10n.auditTargetUser,
      'brand' => l10n.auditTargetBrand,
      'model' => l10n.auditTargetModel,
      'trim' => l10n.auditTargetTrim,
      'vehicle_suggestion' => l10n.auditTargetSuggestion,
      'fuel_price' => l10n.auditTargetFuelPrice,
      'toll_point' => l10n.auditTargetTollPoint,
      'toll_road' => l10n.auditTargetTollRoad,
      'setting' => l10n.auditTargetSetting,
      _ => type,
    };

String _operationLabel(AppLocalizations l10n, String operation) =>
    switch (operation) {
      'create' => l10n.auditOperationCreate,
      'update' => l10n.auditOperationUpdate,
      'delete' => l10n.auditOperationDelete,
      _ => operation,
    };

/// Hedefin adı; adı yoksa (ör. silinmiş hesap) kimliği.
String? _targetName(AppLocalizations l10n, AuditLog log) {
  final name = log.targetName ?? log.details.name;
  if (name != null) return name;
  final id = log.targetId;
  if (id == null) return null;
  return switch (log.targetType) {
    'fuel_price' => fuelTypeLabel(l10n, id),
    'setting' => settingLabel(l10n, id),
    _ => '#$id',
  };
}

/// "Kullanıcı • Ayşe"; olayın hedefi yoksa `null`.
String? auditTargetText(AppLocalizations l10n, AuditLog log) {
  final type = log.targetType;
  final text = [
    if (type != null) _targetTypeLabel(l10n, type),
    _targetName(l10n, log),
  ].nonNulls.join(' • ');
  return text.isEmpty ? null : text;
}

/// "LPG: 22,00 → 23,50", "Kullanıcı → Yönetici", "Güncellendi"; değişiklik
/// yazılmamışsa `null`.
String? auditChangeText(AppLocalizations l10n, AuditLog log) {
  final AuditDetails(:operation, :from, :to) = log.details;
  if (from == null && to == null) {
    return operation == null ? null : _operationLabel(l10n, operation);
  }
  String value(String? text) => text == null
      ? '–'
      : switch (log.targetType) {
          'user' => roleLabel(l10n, text),
          'fuel_price' => _price(l10n, text),
          _ => text,
        };
  final change = '${value(from)} → ${value(to)}';
  final name = switch (log.targetType) {
    'fuel_price' || 'setting' => _targetName(l10n, log),
    _ => null,
  };
  return name == null ? change : '$name: $change';
}

String _price(AppLocalizations l10n, String text) {
  final number = double.tryParse(text);
  return number == null
      ? text
      : NumberFormat('#,##0.00#', l10n.localeName).format(number);
}

/// `22 Ara 2026 14:05`.
String auditTimeText(AppLocalizations l10n, DateTime time) =>
    DateFormat.yMMMd(l10n.localeName).add_Hm().format(time);
