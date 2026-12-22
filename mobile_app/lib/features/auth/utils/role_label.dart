import '../../../l10n/app_localizations.dart';

/// Rolün gösterilen adı; tanınmayan kod olduğu gibi yazılır.
String roleLabel(AppLocalizations l10n, String role) => switch (role) {
      'SUPER_ADMIN' => l10n.roleSuperAdmin,
      'ADMIN' => l10n.roleAdmin,
      'USER' => l10n.roleUser,
      _ => role,
    };
