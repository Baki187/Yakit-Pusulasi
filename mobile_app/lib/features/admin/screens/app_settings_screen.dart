// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/app_setting.dart';
import '../providers/admin_providers.dart';
import '../utils/audit_text.dart';

/// S30 Uygulama ayarları (`SETTINGS_EDIT`).
class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PermissionGate(
        permission: AppPermission.settingsEdit,
        child: _LoadingGate(),
      );
}

class _LoadingGate extends ConsumerWidget {
  const _LoadingGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(adminSettingsProvider);
    final list = settings.valueOrNull;
    if (list != null && list.isNotEmpty) return _SettingsForm(initial: list);
    return Scaffold(
      appBar:
          AppBar(title: Text(AppLocalizations.of(context).adminSettingsTitle)),
      body: AsyncStateView<List<AppSetting>>(
        value: settings,
        isEmpty: (list) => list.isEmpty,
        onRetry: () => ref.invalidate(adminSettingsProvider),
        data: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

class _SettingEntry {
  final AppSetting saved;
  final TextEditingController controller;

  _SettingEntry(this.saved)
      : controller = TextEditingController(text: '${saved.value}');

  int? get value => int.tryParse(controller.text);

  bool get isChanged => value != saved.value;
}

class _SettingsForm extends ConsumerStatefulWidget {
  final List<AppSetting> initial;

  const _SettingsForm({required this.initial});

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _formKey = GlobalKey<FormState>();
  late List<_SettingEntry> _entries = _entriesOf(widget.initial);
  bool _busy = false;

  /// Sunucunun hatalı bildirdiği ayar anahtarları.
  Set<String> _invalidKeys = const {};

  bool get _isDirty => _entries.any((entry) => entry.isChanged);

  @override
  void dispose() {
    _disposeEntries(_entries);
    super.dispose();
  }

  static List<_SettingEntry> _entriesOf(List<AppSetting> settings) =>
      [for (final setting in settings) _SettingEntry(setting)];

  static void _disposeEntries(List<_SettingEntry> entries) {
    for (final entry in entries) {
      entry.controller.dispose();
    }
  }

  Future<void> _onBack() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final leave = await showConfirmDialog(
      context,
      title: l10n.unsavedChangesTitle,
      message: l10n.unsavedChangesMessage,
      confirmLabel: l10n.leave,
      destructive: true,
    );
    if (leave && mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_busy || !validateForm(_formKey)) return;
    final changes = {
      for (final entry in _entries)
        if (entry.isChanged) entry.saved.key: entry.value!,
    };
    setState(() {
      _busy = true;
      _invalidKeys = const {};
    });
    try {
      final settings =
          await ref.read(adminSettingsProvider.notifier).save(changes);
      if (!mounted) return;
      final old = _entries;
      setState(() => _entries = _entriesOf(settings));
      // Alanlar yeni denetleyicilere geçtikten sonra kapatılır.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _disposeEntries(old));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).saved)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _invalidKeys = ApiException.from(e).fields.toSet());
      showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String? _hint(AppLocalizations l10n, String key) => switch (key) {
        AppSetting.maxVehicles => l10n.settingMaxVehiclesHint,
        AppSetting.maxStops => l10n.settingMaxStopsHint,
        AppSetting.fuelPriceMaxAge => l10n.settingFuelPriceAgeHint,
        AppSetting.statsRetention => l10n.settingStatsRetentionHint,
        _ => null,
      };

  Widget _field(AppLocalizations l10n, _SettingEntry entry) {
    final setting = entry.saved;
    final hint = _hint(l10n, setting.key);
    final updatedAt = setting.updatedAt;
    final colors = context.appColors;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: colors.mutedText);
    return Padding(
      key: ObjectKey(entry),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(hint),
            ),
          VehicleFormField(
            controller: entry.controller,
            label: settingLabel(l10n, setting.key),
            helper: l10n.settingRange(
              '${setting.min}',
              '${setting.max}',
              '${setting.defaultValue}',
            ),
            kind: VehicleFieldKind.integer,
            serverError: serverFieldError(l10n, _invalidKeys, setting.key),
            validator: (value) => VehicleValidators.integer(l10n, value,
                min: setting.min, max: setting.max, required: true),
            onChanged: (_) => setState(() => _invalidKeys = const {}),
          ),
          if (updatedAt != null)
            Text(l10n.fuelPriceUpdated(formatDate(l10n, updatedAt)),
                style: muted),
          Text(
            l10n.fuelPriceUpdatedBy(
                setting.updatedByName ?? l10n.notSpecified),
            style: muted,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_isDirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.adminSettingsTitle)),
        body: AbsorbPointer(
          absorbing: _busy,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: AuthFormBody(
              children: [
                for (final entry in _entries) _field(l10n, entry),
                SubmitButton(
                  label: l10n.save,
                  busy: _busy,
                  onPressed: _isDirty ? _save : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
