// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/providers.dart';
import '../../../core/widgets/error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';

/// 3 adımlı araç seçim akışı: Marka → Model → Trim
class VehicleSelectionScreen extends ConsumerStatefulWidget {
  const VehicleSelectionScreen({super.key});

  @override
  ConsumerState<VehicleSelectionScreen> createState() =>
      _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState
    extends ConsumerState<VehicleSelectionScreen> {
  Brand? _selectedBrand;
  CarModel? _selectedModel;
  Trim? _selectedTrim;
  String? _activeFuelType;
  final _nicknameController = TextEditingController();

  bool _saving = false;
  int _step = 0; // 0=marka, 1=model, 2=trim, 3=yakıt/kaydet

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSave = hasPermission(ref, AppPermission.vehicleOwnManage);
    return Scaffold(
      appBar: AppBar(
        title: canSave
            ? const Text('Araç Ekle')
            : Text(AppLocalizations.of(context).vehicleChoose),
        leading: _step > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _step--),
              )
            : const CloseButton(),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: [
          _BrandStep(
            key: const ValueKey(0),
            onSelected: (brand) {
              _selectedBrand = brand;
              ref.read(selectedBrandIdProvider.notifier).state = brand.id;
              setState(() => _step = 1);
            },
          ),
          _ModelStep(
            key: const ValueKey(1),
            onSelected: (model) {
              _selectedModel = model;
              ref.read(selectedModelIdProvider.notifier).state = model.id;
              setState(() => _step = 2);
            },
          ),
          _TrimStep(
            key: const ValueKey(2),
            onSelected: (trim) {
              _selectedTrim = trim;
              _activeFuelType = trim.allowedActiveFuels.first;
              setState(() => _step = 3);
            },
          ),
          _SaveStep(
            key: const ValueKey(3),
            trim: _selectedTrim,
            activeFuelType: _activeFuelType,
            nicknameController: _nicknameController,
            onFuelChanged: (f) => setState(() => _activeFuelType = f),
            saveLabel: canSave
                ? 'Aracı Kaydet'
                : AppLocalizations.of(context).vehicleUse,
            onSave: _saving ? null : (canSave ? _saveVehicle : _useUnsaved),
          ),
        ][_step],
      ),
    );
  }

  String? get _nickname {
    final text = _nicknameController.text.trim();
    return text.isEmpty ? null : text;
  }

  /// Misafir: seçim sunucuya gönderilmeden yalnızca bellekte tutulur.
  void _useUnsaved() {
    final trim = _selectedTrim;
    final fuel = _activeFuelType;
    if (trim == null || fuel == null) return;
    ref.read(selectedUserVehicleProvider.notifier).state = UserVehicle.unsaved(
      trim: trim,
      activeFuelType: fuel,
      nickname: _nickname,
      brandName: _selectedBrand?.name,
      modelName: _selectedModel?.name,
    );
    Navigator.pop(context);
  }

  Future<void> _saveVehicle() async {
    if (_selectedTrim == null || _activeFuelType == null) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(vehicleRepositoryProvider);
      await repo.addUserVehicle(
        trimId: _selectedTrim!.id,
        activeFuelType: _activeFuelType!,
        nickname: _nickname,
      );
      ref.invalidate(userVehiclesProvider);
      // Bu ekran Araçlarım'dan açılır; geri dönünce yenilenen liste görünür.
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

// ─── Adım 1: Marka ──────────────────────────────────────────────────
class _BrandStep extends ConsumerWidget {
  final ValueChanged<Brand> onSelected;
  const _BrandStep({required this.onSelected, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brands = ref.watch(brandsProvider);
    return brands.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(brandsProvider),
      ),
      data: (list) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, i) => _ListTile(
          title: list[i].name,
          subtitle: list[i].country,
          icon: Icons.directions_car_outlined,
          onTap: () => onSelected(list[i]),
        ),
      ),
    );
  }
}

// ─── Adım 2: Model ──────────────────────────────────────────────────
class _ModelStep extends ConsumerWidget {
  final ValueChanged<CarModel> onSelected;
  const _ModelStep({required this.onSelected, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final models = ref.watch(modelsProvider);
    return models.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(modelsProvider),
      ),
      data: (list) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, i) => _ListTile(
          title: list[i].name,
          subtitle: list[i].yearRange,
          icon: Icons.directions_car,
          onTap: () => onSelected(list[i]),
        ),
      ),
    );
  }
}

// ─── Adım 3: Trim ───────────────────────────────────────────────────
class _TrimStep extends ConsumerWidget {
  final ValueChanged<Trim> onSelected;
  const _TrimStep({required this.onSelected, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trims = ref.watch(trimsProvider);
    return trims.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(trimsProvider),
      ),
      data: (list) => ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (_, i) => _ListTile(
          title: list[i].displayName,
          subtitle: _fuelLabel(list[i].engineFuelType),
          icon: Icons.settings_outlined,
          onTap: () => onSelected(list[i]),
        ),
      ),
    );
  }

  String _fuelLabel(String t) {
    const map = {
      'diesel': 'Dizel',
      'petrol': 'Benzin',
      'electric': 'Elektrik',
      'phev': 'PHEV (Plug-in Hibrit)',
      'hev': 'HEV (Hibrit)',
    };
    return map[t] ?? t;
  }
}

// ─── Adım 4: Kaydet ─────────────────────────────────────────────────
class _SaveStep extends StatelessWidget {
  final Trim? trim;
  final String? activeFuelType;
  final TextEditingController nicknameController;
  final ValueChanged<String> onFuelChanged;
  final String saveLabel;
  final VoidCallback? onSave;

  const _SaveStep({
    required this.trim,
    required this.activeFuelType,
    required this.nicknameController,
    required this.onFuelChanged,
    required this.saveLabel,
    required this.onSave,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (trim == null) return const SizedBox();
    final allowedFuels = trim!.allowedActiveFuels;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(trim!.displayName,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 24),

          // Takma Ad
          TextField(
            controller: nicknameController,
            decoration: const InputDecoration(
              labelText: 'Araç takma adı (opsiyonel)',
              prefixIcon: Icon(Icons.label_outline),
            ),
          ),
          const SizedBox(height: 20),

          // Aktif Yakıt Türü
          Text('Aktif Yakıt Türü',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          RadioGroup<String>(
            groupValue: activeFuelType,
            onChanged: (v) => v != null ? onFuelChanged(v) : null,
            child: Column(
              children: [
                for (final fuel in allowedFuels)
                  RadioListTile<String>(
                    value: fuel,
                    title: Text(_fuelLabel(fuel)),
                  ),
              ],
            ),
          ),

          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.check),
              label: Text(saveLabel),
            ),
          ),
        ],
      ),
    );
  }

  String _fuelLabel(String t) {
    const map = {
      'diesel': 'Dizel',
      'petrol': 'Benzin',
      'lpg': 'LPG',
      'electric': 'Elektrik',
    };
    return map[t] ?? t;
  }
}

// ─── Shared List Tile ─────────────────────────────────────────────────
class _ListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ListTile({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: scheme.primary),
        title: Text(title),
        subtitle: subtitle != null && subtitle!.isNotEmpty
            ? Text(subtitle!)
            : null,
        trailing: Icon(Icons.chevron_right, color: colors.mutedText),
        onTap: onTap,
      ),
    );
  }
}
