// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../features/admin/screens/admin_users_screen.dart';
import '../../features/admin/screens/app_settings_screen.dart';
import '../../features/admin/screens/audit_log_screen.dart';
import '../../features/auth/providers/permission_provider.dart';
import '../../features/fuel/screens/admin_fuel_prices_screen.dart';
import '../../features/toll/screens/admin_tolls_screen.dart';
import '../../features/vehicle/screens/admin_catalog_screen.dart';
import '../../features/vehicle/screens/admin_suggestions_screen.dart';
import '../../l10n/app_localizations.dart';

/// Yönetim panelindeki (S22) bir kısayol.
class AdminShortcut {
  final String permission;
  final IconData icon;
  final String Function(AppLocalizations l10n) label;
  final WidgetBuilder screen;

  const AdminShortcut({
    required this.permission,
    required this.icon,
    required this.label,
    required this.screen,
  });
}

/// Yeni yönetim ekranları bu listeye eklenir.
final List<AdminShortcut> _shortcuts = [
  AdminShortcut(
    permission: AppPermission.userView,
    icon: Icons.group_outlined,
    label: (l10n) => l10n.adminUsersTitle,
    screen: (_) => const AdminUsersScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.suggestionReview,
    icon: Icons.rate_review_outlined,
    label: (l10n) => l10n.adminSuggestionsTitle,
    screen: (_) => const AdminSuggestionsScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.catalogManage,
    icon: Icons.library_books_outlined,
    label: (l10n) => l10n.adminCatalogTitle,
    screen: (_) => const AdminCatalogScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.fuelPriceUpdate,
    icon: Icons.local_gas_station_outlined,
    label: (l10n) => l10n.adminFuelTitle,
    screen: (_) => const AdminFuelPricesScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.tollEdit,
    icon: Icons.toll_outlined,
    label: (l10n) => l10n.adminTollsTitle,
    screen: (_) => const AdminTollsScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.auditView,
    icon: Icons.history,
    label: (l10n) => l10n.auditTitle,
    screen: (_) => const AuditLogScreen(),
  ),
  AdminShortcut(
    permission: AppPermission.settingsEdit,
    icon: Icons.tune,
    label: (l10n) => l10n.adminSettingsTitle,
    screen: (_) => const AppSettingsScreen(),
  ),
];

List<AdminShortcut> adminShortcutsFor(Set<String> permissions) => [
      for (final shortcut in _shortcuts)
        if (permissions.contains(shortcut.permission)) shortcut,
    ];

/// En az bir kısayolu veya istatistikleri görebilen kullanıcı paneli açabilir.
bool canOpenAdminPanel(Set<String> permissions) =>
    permissions.contains(AppPermission.statsView) ||
    adminShortcutsFor(permissions).isNotEmpty;
