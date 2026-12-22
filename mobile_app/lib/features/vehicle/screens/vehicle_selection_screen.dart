import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../../auth/widgets/login_required_sheet.dart';
import '../models/brand.dart';
import '../models/car_model.dart';
import '../models/trim.dart';
import '../models/trim_search_result.dart';
import '../models/user_vehicle.dart';
import '../providers/catalog_providers.dart';
import '../providers/selected_vehicle_provider.dart';
import '../providers/user_vehicles_provider.dart';
import '../utils/fuel_type_rules.dart';
import '../utils/vehicle_format.dart';
import '../widgets/fuel_type_chip.dart';
import 'vehicle_edit_screen.dart';
import 'vehicle_suggestion_screen.dart';

/// S07 Araç seçimi: marka → model → donanım → yakıt türü, veya arama.
///
/// Kullanıcıda seçilen araç kaydedilir; misafirde yalnızca bellekte tutulur.
class VehicleSelectionScreen extends ConsumerStatefulWidget {
  /// Verilirse ekran bu aramanın sonuçlarıyla açılır.
  final String? initialQuery;

  const VehicleSelectionScreen({super.key, this.initialQuery});

  @override
  ConsumerState<VehicleSelectionScreen> createState() =>
      _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState
    extends ConsumerState<VehicleSelectionScreen> {
  static const int _minQueryLength = 2;
  static const int _maxQueryLength = 100;
  static const Duration _debounce = Duration(milliseconds: 400);

  final _searchController = TextEditingController();
  Timer? _debounceTimer;

  /// Boşsa arama yapılmaz, adımlar gösterilir.
  String _query = '';

  Brand? _brand;
  CarModel? _model;

  /// Yakıt türü bekleyen donanım; marka ve model adı içinde değildir.
  ({Trim trim, String brandName, String modelName})? _picked;
  bool _saving = false;

  bool get _atStart => _picked == null && _brand == null && _query.isEmpty;

  @override
  void initState() {
    super.initState();
    var query = widget.initialQuery?.trim() ?? '';
    if (query.length > _maxQueryLength) {
      query = query.substring(0, _maxQueryLength).trim();
    }
    if (query.length < _minQueryLength) return;
    _searchController.text = query;
    _query = query;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounceTimer?.cancel();
    final query = text.trim();
    if (query.length < _minQueryLength) {
      setState(() => _query = '');
      return;
    }
    // Temizle düğmesi ve ipucu yazarken de güncellenir.
    setState(() {});
    _debounceTimer = Timer(_debounce, () => setState(() => _query = query));
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  void _back() {
    if (_saving) return;
    if (_picked != null) {
      setState(() => _picked = null);
    } else if (_query.isNotEmpty) {
      _clearSearch();
    } else {
      setState(() => _model != null ? _model = null : _brand = null);
    }
  }

  void _pickTrim(Trim trim, String brandName, String modelName) {
    FocusScope.of(context).unfocus();
    // Bekleyen arama, yakıt adımından dönünce ekranı değiştirmesin.
    _debounceTimer?.cancel();
    final picked = (trim: trim, brandName: brandName, modelName: modelName);
    final fuels = allowedActiveFuels(trim.engineFuelType);
    if (fuels.length == 1) {
      _finish(picked, fuels.single);
    } else {
      setState(() => _picked = picked);
    }
  }

  Future<void> _finish(
    ({Trim trim, String brandName, String modelName}) picked,
    String fuelType,
  ) async {
    if (_saving) return;
    final selection = ref.read(selectedVehicleProvider.notifier);
    final canSave = ref
        .read(permissionProvider)
        .contains(AppPermission.vehicleOwnManage);
    if (!canSave) {
      selection.select(UserVehicle.unsaved(
        trim: picked.trim,
        activeFuelType: fuelType,
        brandName: picked.brandName,
        modelName: picked.modelName,
      ));
      Navigator.pop(context);
      return;
    }

    setState(() => _saving = true);
    try {
      final vehicle = await ref
          .read(userVehiclesProvider.notifier)
          .add(trimId: picked.trim.id, activeFuelType: fuelType);
      if (!mounted) return;
      selection.select(vehicle);
      _closeWithEditOption(vehicle);
    } catch (e) {
      if (ApiException.from(e).code == 'MAX_VEHICLE_LIMIT_REACHED') {
        await _showVehicleLimit();
      } else if (mounted) {
        showApiErrorSnackBar(context, e);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Sınır sunucuda değişmiş olabilir; güncel değer okunup gösterilir.
  Future<void> _showVehicleLimit() async {
    if (!mounted) return;
    ref.invalidate(appConfigProvider);
    try {
      await ref.read(appConfigProvider.future);
    } catch (_) {
      // Bilinen son sınır gösterilir.
    }
    if (!mounted) return;
    final limit = ref.read(appLimitsProvider).maxVehiclesPerUser;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).vehicleLimit(limit)),
      ));
  }

  void _closeWithEditOption(UserVehicle vehicle) {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.vehicleAdded),
        persist: false,
        action: SnackBarAction(
          label: l10n.edit,
          onPressed: () => navigator.push(MaterialPageRoute<void>(
            builder: (_) => VehicleEditScreen(vehicle: vehicle),
          )),
        ),
      ));
    navigator.pop();
  }

  Future<void> _openSuggestion() async {
    if (!await requireSignIn(context, ref) || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const VehicleSuggestionScreen()),
    );
  }

  String _title(AppLocalizations l10n) {
    final picked = _picked;
    final path = picked != null
        ? [picked.brandName, picked.modelName, picked.trim.displayName]
        : _query.isNotEmpty
            ? const <String>[]
            : [
                if (_brand != null) _brand!.name,
                if (_model != null) _model!.name,
              ];
    return path.isEmpty ? l10n.vehicleChoose : path.join(' › ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Geri dönülen adım yeniden yüklenmesin diye önceki adımlar da izlenir.
    final brands = ref.watch(brandsProvider);
    final brand = _brand;
    final models =
        brand == null ? null : ref.watch(modelsByBrandProvider(brand.id));
    final model = _model;
    final trims =
        model == null ? null : ref.watch(trimsByModelProvider(model.id));
    final results =
        _query.isEmpty ? null : ref.watch(trimSearchProvider(_query));
    final isGuest =
        ref.watch(authControllerProvider.select((s) => s is AuthGuest));
    final canSuggest =
        isGuest || hasPermission(ref, AppPermission.suggestionCreate);
    final picked = _picked;

    return PopScope(
      canPop: _atStart && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title(l10n)),
          leading: _atStart ? const CloseButton() : BackButton(onPressed: _back),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: Column(
              children: [
                if (_saving) const LinearProgressIndicator(minHeight: 2),
                if (picked == null) _searchField(l10n),
                Expanded(
                  child: picked != null
                      ? _FuelStep(
                          fuels:
                              allowedActiveFuels(picked.trim.engineFuelType),
                          onSelected: (fuel) => _finish(picked, fuel),
                        )
                      : results != null
                          ? _searchResults(l10n, results)
                          : _catalogStep(l10n, brands, models, trims),
                ),
                if (picked == null && canSuggest)
                  TextButton.icon(
                    onPressed: _openSuggestion,
                    icon: const Icon(Icons.help_outline),
                    label: Text(l10n.vehicleNotListed),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchField(AppLocalizations l10n) {
    final length = _searchController.text.trim().length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        inputFormatters: [LengthLimitingTextInputFormatter(_maxQueryLength)],
        decoration: InputDecoration(
          hintText: l10n.vehicleSearchHint,
          helperText: length > 0 && length < _minQueryLength
              ? l10n.searchMinLength
              : null,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  tooltip: l10n.clear,
                  onPressed: _clearSearch,
                ),
        ),
      ),
    );
  }

  Widget _searchResults(
    AppLocalizations l10n,
    AsyncValue<List<TrimSearchResult>> results,
  ) {
    return AsyncStateView(
      key: ValueKey(_query),
      value: results,
      isEmpty: (list) => list.isEmpty,
      empty: EmptyView(message: l10n.searchEmpty),
      onRetry: () => ref.invalidate(trimSearchProvider(_query)),
      data: (list) => _StepList(
        itemCount: list.length,
        itemBuilder: (i) {
          final result = list[i];
          final trim = result.toTrim();
          return _StepTile(
            title: '${result.brandName} ${result.modelName}',
            subtitle: trim.displayName,
            fuelType: result.engineFuelType,
            onTap: () => _pickTrim(trim, result.brandName, result.modelName),
          );
        },
      ),
    );
  }

  Widget _catalogStep(
    AppLocalizations l10n,
    AsyncValue<List<Brand>> brands,
    AsyncValue<List<CarModel>>? models,
    AsyncValue<List<Trim>>? trims,
  ) {
    final brand = _brand;
    final model = _model;
    if (brand == null || models == null) {
      return AsyncStateView(
        key: const ValueKey('brands'),
        value: brands,
        isEmpty: (list) => list.isEmpty,
        onRetry: () => ref.invalidate(brandsProvider),
        data: (list) => _StepList(
          itemCount: list.length,
          itemBuilder: (i) => _StepTile(
            title: list[i].name,
            subtitle: list[i].country,
            onTap: () => setState(() => _brand = list[i]),
          ),
        ),
      );
    }
    if (model == null || trims == null) {
      return AsyncStateView(
        key: const ValueKey('models'),
        value: models,
        isEmpty: (list) => list.isEmpty,
        empty: EmptyView(message: l10n.modelsEmpty),
        onRetry: () => ref.invalidate(modelsByBrandProvider(brand.id)),
        data: (list) => _StepList(
          itemCount: list.length,
          itemBuilder: (i) => _StepTile(
            title: list[i].name,
            subtitle: modelYears(l10n, list[i]),
            onTap: () => setState(() => _model = list[i]),
          ),
        ),
      );
    }
    return AsyncStateView(
      key: const ValueKey('trims'),
      value: trims,
      isEmpty: (list) => list.isEmpty,
      empty: EmptyView(message: l10n.trimsEmpty),
      onRetry: () => ref.invalidate(trimsByModelProvider(model.id)),
      data: (list) => _StepList(
        itemCount: list.length,
        itemBuilder: (i) => _StepTile(
          title: list[i].displayName,
          subtitle: trimConsumptionText(l10n, list[i]),
          fuelType: list[i].engineFuelType,
          onTap: () => _pickTrim(list[i], brand.name, model.name),
        ),
      ),
    );
  }
}

class _FuelStep extends StatelessWidget {
  final List<String> fuels;
  final ValueChanged<String> onSelected;

  const _FuelStep({required this.fuels, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.vehicleFuelQuestion,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        for (final fuel in fuels)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(fuelTypeIcon(fuel)),
              title: Text(fuelTypeLabel(l10n, fuel)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onSelected(fuel),
            ),
          ),
      ],
    );
  }
}

class _StepList extends StatelessWidget {
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  const _StepList({required this.itemCount, required this.itemBuilder});

  @override
  Widget build(BuildContext context) => ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: itemCount,
        itemBuilder: (_, i) => itemBuilder(i),
      );
}

class _StepTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? fuelType;
  final VoidCallback onTap;

  const _StepTile({
    required this.title,
    this.subtitle,
    this.fuelType,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final subtitle = this.subtitle;
    final fuelType = this.fuelType;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(title),
        subtitle: subtitle == null && fuelType == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (subtitle != null) Text(subtitle),
                  if (fuelType != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: FuelTypeChip(fuelType: fuelType),
                    ),
                ],
              ),
        trailing: Icon(Icons.chevron_right, color: colors.mutedText),
        onTap: onTap,
      ),
    );
  }
}
