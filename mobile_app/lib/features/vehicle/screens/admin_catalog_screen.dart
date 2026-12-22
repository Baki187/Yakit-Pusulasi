// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../models/brand.dart';
import '../models/car_model.dart';
import '../models/trim.dart';
import '../providers/catalog_providers.dart';
import '../providers/user_vehicles_provider.dart';
import '../services/catalog_admin_api.dart';
import '../utils/fuel_type_rules.dart';
import '../utils/vehicle_format.dart';
import '../widgets/trim_form.dart';
import '../widgets/vehicle_form_field.dart';

/// S26 Katalog yönetimi (`CATALOG_MANAGE`): markalar → modeller → donanımlar.
class AdminCatalogScreen extends StatelessWidget {
  const AdminCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) => _gated(const _BrandsScreen());
}

Widget _gated(Widget child) =>
    PermissionGate(permission: AppPermission.catalogManage, child: child);

void _open(BuildContext context, Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _gated(screen)),
    );

String? _codeOf(Object error) => ApiException.from(error).code;

/// Yöneticinin kendi araçları da değişen kaydı gösteriyor olabilir.
void _refreshCatalog(WidgetRef ref, ProviderOrFamily changed) {
  ref.invalidate(changed);
  ref.invalidate(userVehiclesProvider);
}

Future<void> _showInUseDialog(BuildContext context, String message) =>
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(dialogContext).ok),
          ),
        ],
      ),
    );

Future<void> _confirmDelete(
  BuildContext context, {
  required String name,
  required Future<void> Function() delete,
  required VoidCallback onDeleted,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    title: l10n.delete,
    message: l10n.deleteConfirm(name),
    confirmLabel: l10n.delete,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  try {
    await delete();
    if (context.mounted) onDeleted();
  } catch (e) {
    if (!context.mounted) return;
    if (_codeOf(e) == 'CATALOG_IN_USE') {
      await _showInUseDialog(context, apiErrorText(l10n, e));
    } else {
      showApiErrorSnackBar(context, e);
    }
  }
}

class _BrandsScreen extends ConsumerWidget {
  const _BrandsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(catalogAdminApiProvider);
    void refresh() => _refreshCatalog(ref, brandsProvider);

    Future<void> edit([Brand? brand]) => showDialog<void>(
          context: context,
          builder: (_) => _CatalogDialog(
            title: brand == null ? l10n.brandAdd : l10n.brandEdit,
            onSaved: refresh,
            fields: [
              _DialogField(l10n.vehicleBrand, brand?.name, maxLength: 100),
              _DialogField(l10n.optional(l10n.brandCountry), brand?.country,
                  maxLength: 50),
            ],
            onSave: (values) {
              final name = values[0]!;
              return brand == null
                  ? api.addBrand(name: name, country: values[1])
                  : api.updateBrand(brand.id, name: name, country: values[1]);
            },
          ),
        );

    return _CatalogList<Brand>(
      title: l10n.adminCatalogTitle,
      addLabel: l10n.brandAdd,
      value: ref.watch(brandsProvider),
      onRetry: refresh,
      nameOf: (brand) => brand.name,
      subtitleOf: (brand) => brand.country,
      onTap: (brand) => _open(context, _ModelsScreen(brand: brand)),
      onAdd: edit,
      onEdit: edit,
      onDelete: (brand) => _confirmDelete(
        context,
        name: brand.name,
        delete: () => api.deleteBrand(brand.id),
        onDeleted: refresh,
      ),
    );
  }
}

class _ModelsScreen extends ConsumerWidget {
  final Brand brand;

  const _ModelsScreen({required this.brand});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(catalogAdminApiProvider);
    final provider = modelsByBrandProvider(brand.id);
    void refresh() => _refreshCatalog(ref, provider);
    String? year(String? v) => VehicleValidators.year(l10n, v);

    Future<void> edit([CarModel? model]) => showDialog<void>(
          context: context,
          builder: (_) => _CatalogDialog(
            title: model == null ? l10n.modelAdd : l10n.modelEdit,
            onSaved: refresh,
            fields: [
              _DialogField(l10n.vehicleModel, model?.name, maxLength: 150),
              _DialogField(l10n.optional(l10n.modelStartYear),
                  model?.startYear?.toString(),
                  kind: VehicleFieldKind.integer, validator: (v, _) => year(v)),
              _DialogField(
                l10n.optional(l10n.modelEndYear),
                model?.endYear?.toString(),
                kind: VehicleFieldKind.integer,
                validator: (v, values) {
                  final start = int.tryParse(values[1] ?? '');
                  final end = int.tryParse(v ?? '');
                  final reversed = start != null && end != null && start > end;
                  return year(v) ??
                      (reversed ? l10n.validationYearOrder : null);
                },
              ),
            ],
            onSave: (values) {
              final name = values[0]!;
              final startYear = int.tryParse(values[1] ?? '');
              final endYear = int.tryParse(values[2] ?? '');
              return model == null
                  ? api.addModel(brand.id,
                      name: name, startYear: startYear, endYear: endYear)
                  : api.updateModel(model.id,
                      name: name, startYear: startYear, endYear: endYear);
            },
          ),
        );

    return _CatalogList<CarModel>(
      title: brand.name,
      addLabel: l10n.modelAdd,
      value: ref.watch(provider),
      onRetry: refresh,
      nameOf: (model) => model.name,
      subtitleOf: (model) => modelYears(l10n, model),
      onTap: (model) => _open(
        context,
        _TrimsScreen(model: model, title: '${brand.name} ${model.name}'),
      ),
      onAdd: edit,
      onEdit: edit,
      onDelete: (model) => _confirmDelete(
        context,
        name: model.name,
        delete: () => api.deleteModel(model.id),
        onDeleted: refresh,
      ),
    );
  }
}

class _TrimsScreen extends ConsumerWidget {
  final CarModel model;
  final String title;

  const _TrimsScreen({required this.model, required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(catalogAdminApiProvider);
    final provider = trimsByModelProvider(model.id);
    void refresh() => _refreshCatalog(ref, provider);
    void edit([Trim? trim]) =>
        _open(context, _TrimEditScreen(modelId: model.id, trim: trim));

    return _CatalogList<Trim>(
      title: title,
      addLabel: l10n.trimAdd,
      value: ref.watch(provider),
      onRetry: refresh,
      nameOf: (trim) => trim.displayName,
      subtitleOf: (trim) => [
        fuelTypeLabel(l10n, trim.engineFuelType),
        trimConsumptionText(l10n, trim),
      ].nonNulls.join(' • '),
      onTap: edit,
      onAdd: edit,
      onEdit: edit,
      onDelete: (trim) => _confirmDelete(
        context,
        name: trim.displayName,
        delete: () => api.deleteTrim(trim.id),
        onDeleted: refresh,
      ),
    );
  }
}

/// Üç seviyenin ortak listesi: yerel arama, ekle düğmesi ve öğe menüsü.
class _CatalogList<T> extends StatefulWidget {
  final String title;
  final String addLabel;
  final AsyncValue<List<T>> value;
  final VoidCallback onRetry;
  final String Function(T item) nameOf;
  final String? Function(T item) subtitleOf;
  final ValueChanged<T> onTap;
  final VoidCallback onAdd;
  final ValueChanged<T> onEdit;
  final ValueChanged<T> onDelete;

  const _CatalogList({
    required this.title,
    required this.addLabel,
    required this.value,
    required this.onRetry,
    required this.nameOf,
    required this.subtitleOf,
    required this.onTap,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_CatalogList<T>> createState() => _CatalogListState<T>();
}

class _CatalogListState<T> extends State<_CatalogList<T>> {
  String _filter = '';

  /// Türkçe I/İ/ı farkı aramayı etkilemez.
  static String _fold(String text) =>
      text.replaceAll(RegExp('[İIı]'), 'i').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: FloatingActionButton(
        tooltip: widget.addLabel,
        onPressed: widget.onAdd,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (text) => setState(() => _filter = _fold(text.trim())),
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: AsyncStateView<List<T>>(
              value: widget.value,
              isEmpty: (list) => list.isEmpty,
              empty: EmptyView(message: l10n.catalogEmpty),
              onRetry: widget.onRetry,
              data: (list) {
                final items = [
                  for (final item in list)
                    if (_fold(widget.nameOf(item)).contains(_filter)) item,
                ];
                if (items.isEmpty) return EmptyView(message: l10n.searchEmpty);
                return ListView.builder(
                  // Son öğe ekle düğmesinin altında kalmasın.
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final subtitle = widget.subtitleOf(item);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        title: Text(widget.nameOf(item)),
                        subtitle: subtitle == null ? null : Text(subtitle),
                        onTap: () => widget.onTap(item),
                        trailing: PopupMenuButton<ValueChanged<T>>(
                          tooltip: l10n.moreActions,
                          onSelected: (action) => action(item),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: widget.onEdit,
                              child: Text(l10n.edit),
                            ),
                            PopupMenuItem(
                              value: widget.onDelete,
                              child: Text(l10n.delete,
                                  style: TextStyle(color: error)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogField {
  final String label;
  final String? initialValue;
  final VehicleFieldKind kind;
  final int? maxLength;

  /// İkinci parametre diyalogdaki tüm alanların güncel değerleridir.
  final String? Function(String? value, List<String?> values)? validator;

  const _DialogField(
    this.label,
    this.initialValue, {
    this.kind = VehicleFieldKind.text,
    this.maxLength,
    this.validator,
  });
}

/// Marka ve model formu. İlk alan addır ve zorunludur; aynı ad hatası onun
/// altında gösterilir.
class _CatalogDialog extends StatefulWidget {
  final String title;
  final List<_DialogField> fields;

  /// Değerler alan sırasındadır; boş alan `null` gelir.
  final Future<void> Function(List<String?> values) onSave;
  final VoidCallback onSaved;

  const _CatalogDialog({
    required this.title,
    required this.fields,
    required this.onSave,
    required this.onSaved,
  });

  @override
  State<_CatalogDialog> createState() => _CatalogDialogState();
}

class _CatalogDialogState extends State<_CatalogDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initialValue),
  ];
  bool _busy = false;
  Object? _error;

  List<String?> get _values =>
      [for (final controller in _controllers) textOrNull(controller.text)];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    // Sunucu hatası doğrulamayı da geçersiz sayar; önce temizlenir.
    if (_busy) return;
    if (_error != null) {
      setState(() => _error = null);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!validateForm(_formKey)) return;
    setState(() => _busy = true);
    try {
      await widget.onSave(_values);
      if (!mounted) return;
      widget.onSaved();
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    final duplicate = error != null && _codeOf(error) == 'CATALOG_DUPLICATE';
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Form(
            key: _formKey,
            child: Column(
              children: [
                for (final (i, field) in widget.fields.indexed)
                  VehicleFormField(
                    controller: _controllers[i],
                    label: field.label,
                    kind: field.kind,
                    maxLength: field.maxLength,
                    serverError: i == 0 && duplicate
                        ? l10n.errorCatalogDuplicate
                        : null,
                    onChanged: error == null
                        ? null
                        : (_) => setState(() => _error = null),
                    validator: (v) => i == 0
                        ? VehicleValidators.requiredText(l10n, v)
                        : field.validator?.call(v, _values),
                  ),
              ],
            ),
          ),
          if (error != null && !duplicate)
            Text(
              apiErrorText(l10n, error),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
      ],
    );
  }
}

/// Tam ekran donanım formu; [trim] `null` ise yeni donanım eklenir.
class _TrimEditScreen extends ConsumerStatefulWidget {
  final int modelId;
  final Trim? trim;

  const _TrimEditScreen({required this.modelId, this.trim});

  @override
  ConsumerState<_TrimEditScreen> createState() => _TrimEditScreenState();
}

class _TrimEditScreenState extends ConsumerState<_TrimEditScreen> {
  final _formKey = GlobalKey<FormState>();
  // İlk kez `build` içinde okunur; o sırada dil bilgisi hazırdır.
  late final _form =
      TrimFormController.fromTrim(AppLocalizations.of(context), widget.trim);
  bool _busy = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !validateForm(_formKey)) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final api = ref.read(catalogAdminApiProvider);
    final existing = widget.trim;
    try {
      existing == null
          ? await api.addTrim(widget.modelId, _form.value())
          : await api.updateTrim(existing.id, _form.value());
      if (!mounted) return;
      _refreshCatalog(ref, trimsByModelProvider(widget.modelId));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.saved)));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      // Güncellemede bu kod yalnızca yakıt türü değişikliğinde döner.
      if (_codeOf(e) == 'CATALOG_IN_USE') {
        await _showInUseDialog(context, l10n.trimFuelInUse);
      } else {
        showApiErrorSnackBar(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trim == null ? l10n.trimAdd : l10n.trimEdit),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUnfocus,
        child: AuthFormBody(
          children: [
            TrimForm(controller: _form),
            SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
