// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../models/vehicle_suggestion.dart';
import '../providers/suggestion_providers.dart';
import '../services/suggestion_api.dart';
import '../utils/vehicle_format.dart';
import '../widgets/suggestion_status_badge.dart';
import '../widgets/trim_form.dart';
import '../widgets/vehicle_form_field.dart';

/// S10 Araç öner: form ve kullanıcının önerileri.
class VehicleSuggestionScreen extends ConsumerStatefulWidget {
  const VehicleSuggestionScreen({super.key});

  @override
  ConsumerState<VehicleSuggestionScreen> createState() =>
      _VehicleSuggestionScreenState();
}

class _VehicleSuggestionScreenState
    extends ConsumerState<VehicleSuggestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _engine = TextEditingController();
  final _city = TextEditingController();
  final _highway = TextEditingController();
  final _electric = TextEditingController();
  String? _fuelType;
  bool _busy = false;
  Set<String> _invalidFields = const {};

  List<TextEditingController> get _controllers =>
      [_brand, _model, _year, _engine, _city, _highway, _electric];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !validateForm(_formKey)) return;
    setState(() {
      _busy = true;
      _invalidFields = const {};
    });
    final consumption = SuggestedConsumption(
      cityL100km: parseDecimal(_city.text),
      highwayL100km: parseDecimal(_highway.text),
      electricKwh100km: parseDecimal(_electric.text),
    );
    try {
      await ref.read(suggestionApiProvider).submit(
            brandName: _brand.text.trim(),
            modelName: _model.text.trim(),
            year: int.tryParse(_year.text),
            engineInfo: textOrNull(_engine.text),
            fuelType: _fuelType,
            consumption: consumption.isEmpty ? null : consumption,
          );
      if (!mounted) return;
      ref.invalidate(mySuggestionsProvider);
      _clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(AppLocalizations.of(context).suggestionSent)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _invalidFields = ApiException.from(e).fields.toSet());
      showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clear() {
    FocusScope.of(context).unfocus();
    _formKey.currentState!.reset();
    for (final controller in _controllers) {
      controller.clear();
    }
    setState(() => _fuelType = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unit = consumptionUnit(l10n, electric: _fuelType == 'electric');

    Widget field(
      TextEditingController controller,
      String name,
      String label, {
      VehicleFieldKind kind = VehicleFieldKind.text,
      String? suffix,
      int? maxLength,
      int maxLines = 1,
      FormFieldValidator<String>? validator,
    }) =>
        VehicleFormField(
          controller: controller,
          label: label,
          kind: kind,
          suffix: suffix,
          maxLength: maxLength,
          maxLines: maxLines,
          validator: validator,
          serverError: serverFieldError(l10n, _invalidFields, name),
          onChanged: _invalidFields.contains(name)
              ? (_) => setState(() =>
                  _invalidFields = _invalidFields.difference({name}))
              : null,
        );
    Widget consumption(
      TextEditingController controller,
      String name,
      String label,
      String suffix,
    ) =>
        field(
          controller,
          'consumption.$name',
          label,
          suffix: suffix,
          kind: VehicleFieldKind.decimal,
          validator: (v) => VehicleValidators.consumption(l10n, v),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.suggestionTitle)),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUnfocus,
        child: AuthFormBody(
          children: [
            Text(l10n.suggestionIntro),
            const SizedBox(height: 16),
            field(_brand, 'brandName', l10n.vehicleBrand,
                maxLength: 100,
                validator: (v) => VehicleValidators.requiredText(l10n, v)),
            field(_model, 'modelName', l10n.vehicleModel,
                maxLength: 150,
                validator: (v) => VehicleValidators.requiredText(l10n, v)),
            field(_year, 'year', l10n.optional(l10n.vehicleYear),
                kind: VehicleFieldKind.integer,
                validator: (v) => VehicleValidators.year(l10n, v)),
            field(_engine, 'engineInfo', l10n.optional(l10n.vehicleEngineInfo),
                maxLength: 500, maxLines: 2),
            FuelTypeField(
              key: ValueKey(_fuelType == null),
              value: _fuelType,
              onChanged: (v) => setState(() => _fuelType = v),
            ),
            consumption(_city, 'cityL100km',
                l10n.optional(l10n.consumptionCity), unit),
            consumption(_highway, 'highwayL100km',
                l10n.optional(l10n.consumptionHighway), unit),
            consumption(_electric, 'electricKwh100km',
                l10n.optional(l10n.consumptionElectric), l10n.unitKwh100km),
            SubmitButton(
              label: l10n.suggestionSend,
              busy: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 32),
            Text(l10n.mySuggestions, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            const _MySuggestions(),
          ],
        ),
      ),
    );
  }
}

class _MySuggestions extends ConsumerWidget {
  const _MySuggestions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestions = ref.watch(mySuggestionsProvider);
    final list = suggestions.valueOrNull ?? const [];
    if (list.isNotEmpty && !suggestions.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final item in list) _SuggestionCard(suggestion: item)],
      );
    }
    // Kaydırılan sayfanın içinde olduğu için yüksekliği sınırlanır.
    return SizedBox(
      height: 280,
      child: AsyncStateView(
        value: suggestions,
        isEmpty: (list) => list.isEmpty,
        empty: EmptyView(message: AppLocalizations.of(context).suggestionsEmpty),
        onRetry: () => ref.invalidate(mySuggestionsProvider),
        data: (list) => ListView(
          children: [
            for (final item in list) _SuggestionCard(suggestion: item),
          ],
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final VehicleSuggestion suggestion;

  const _SuggestionCard({required this.suggestion});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final submittedAt = suggestion.submittedAt;
    final note = suggestion.adminNote;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(suggestion.title,
                style: Theme.of(context).textTheme.titleMedium),
            if (submittedAt != null) Text(formatDate(l10n, submittedAt)),
            const SizedBox(height: 8),
            SuggestionStatusBadge(status: suggestion.status),
            if (suggestion.status == VehicleSuggestion.rejected &&
                note != null) ...[
              const SizedBox(height: 8),
              Text(l10n.suggestionNote(note)),
            ],
          ],
        ),
      ),
    );
  }
}
