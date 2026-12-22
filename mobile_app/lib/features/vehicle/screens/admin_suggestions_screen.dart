// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../models/vehicle_suggestion.dart';
import '../providers/suggestion_providers.dart';
import '../services/suggestion_api.dart';
import '../utils/fuel_type_rules.dart';
import '../utils/vehicle_format.dart';
import '../widgets/suggestion_status_badge.dart';
import '../widgets/trim_form.dart';
import '../widgets/vehicle_form_field.dart';

/// S25 Araç önerileri (`SUGGESTION_REVIEW`).
class AdminSuggestionsScreen extends StatelessWidget {
  const AdminSuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PermissionGate(
        permission: AppPermission.suggestionReview,
        child: _SuggestionListScreen(),
      );
}

String _submitterName(AppLocalizations l10n, VehicleSuggestion suggestion) =>
    suggestion.submittedBy?.displayName ?? l10n.deletedAccount;

/// İnceleme bitince (veya başkası önce incelediyse) `true` döner; ekranlar
/// listeye kadar kapanır.
void _finishReview(BuildContext context, WidgetRef ref, String message) {
  ref.invalidate(adminSuggestionsProvider);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  Navigator.pop(context, true);
}

bool _isAlreadyReviewed(Object error) =>
    ApiException.from(error).code == 'SUGGESTION_ALREADY_REVIEWED';

class _SuggestionListScreen extends ConsumerStatefulWidget {
  const _SuggestionListScreen();

  @override
  ConsumerState<_SuggestionListScreen> createState() =>
      _SuggestionListScreenState();
}

class _SuggestionListScreenState extends ConsumerState<_SuggestionListScreen> {
  SuggestionFilter _filter = SuggestionFilter.pending;

  Future<void> _refresh() async {
    try {
      ref.invalidate(adminSuggestionsProvider(_filter));
      await ref.read(adminSuggestionsProvider(_filter).future);
    } catch (_) {
      // Hata, listenin üstünde şerit olarak gösterilir.
    }
  }

  Future<void> _loadMore() async {
    try {
      await ref.read(adminSuggestionsProvider(_filter).notifier).loadMore();
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = adminSuggestionsProvider(_filter);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminSuggestionsTitle)),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  for (final filter in SuggestionFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(switch (filter) {
                          SuggestionFilter.pending => l10n.filterPending,
                          SuggestionFilter.approved => l10n.filterApproved,
                          SuggestionFilter.rejected => l10n.filterRejected,
                          SuggestionFilter.all => l10n.filterAll,
                        }),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: AsyncStateView(
                key: ValueKey(_filter),
                value: ref.watch(provider),
                isEmpty: (list) => list.items.isEmpty,
                empty: EmptyView(
                  message: _filter == SuggestionFilter.pending
                      ? l10n.adminSuggestionsEmptyPending
                      : l10n.adminSuggestionsEmpty,
                ),
                onRetry: () => ref.invalidate(provider),
                data: (list) => RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final item in list.items)
                        _SuggestionTile(suggestion: item),
                      if (list.hasMore)
                        OutlinedButton(
                          onPressed: list.loadingMore ? null : _loadMore,
                          child: Text(
                              list.loadingMore ? l10n.loading : l10n.loadMore),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final VehicleSuggestion suggestion;

  const _SuggestionTile({required this.suggestion});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final submittedAt = suggestion.submittedAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(suggestion.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text([
              _submitterName(l10n, suggestion),
              if (submittedAt != null) formatDate(l10n, submittedAt),
            ].join(' • ')),
            const SizedBox(height: 4),
            SuggestionStatusBadge(status: suggestion.status),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PermissionGate(
              permission: AppPermission.suggestionReview,
              child: _SuggestionDetailScreen(suggestion: suggestion),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionDetailScreen extends StatelessWidget {
  final VehicleSuggestion suggestion;

  const _SuggestionDetailScreen({required this.suggestion});

  Future<void> _review(BuildContext context, Future<bool?> review) async {
    if (await review == true && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final fuelType = suggestion.fuelType;
    final consumption = suggestion.consumption;
    final electric = consumption?.electricKwh100km;
    final submittedAt = suggestion.submittedAt;
    final reviewedAt = suggestion.reviewedAt;
    final rows = <(String, String?)>[
      (l10n.vehicleBrand, suggestion.brandName),
      (l10n.vehicleModel, suggestion.modelName),
      (l10n.vehicleYear, suggestion.year?.toString()),
      (l10n.vehicleEngineInfo, suggestion.engineInfo),
      (
        l10n.vehicleFuelType,
        fuelType == null ? null : fuelTypeLabel(l10n, fuelType),
      ),
      (
        l10n.consumptionTitle,
        consumptionText(
          l10n,
          city: consumption?.cityL100km,
          highway: consumption?.highwayL100km,
          electric: fuelType == 'electric',
        ),
      ),
      (
        l10n.consumptionElectric,
        electric == null
            ? null
            : '${formatDecimal(l10n, electric)} ${l10n.unitKwh100km}',
      ),
      (l10n.suggestionSubmitter, _submitterName(l10n, suggestion)),
      (
        l10n.suggestionDate,
        submittedAt == null ? null : formatDate(l10n, submittedAt),
      ),
      (l10n.suggestionReviewer, suggestion.reviewedBy?.displayName),
      (
        l10n.suggestionReviewDate,
        reviewedAt == null ? null : formatDate(l10n, reviewedAt),
      ),
      (l10n.adminNote, suggestion.adminNote),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.suggestionDetailTitle)),
      body: AuthFormBody(
        children: [
          SuggestionStatusBadge(status: suggestion.status),
          const SizedBox(height: 12),
          for (final (label, value) in rows)
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(color: colors.mutedText)),
                    Text(value),
                  ],
                ),
              ),
          if (suggestion.isPending) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _review(
                context,
                Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PermissionGate(
                      permission: AppPermission.suggestionReview,
                      child: _ApproveScreen(suggestion: suggestion),
                    ),
                  ),
                ),
              ),
              child: Text(l10n.approve),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
              onPressed: () => _review(
                context,
                showDialog<bool>(
                  context: context,
                  builder: (_) => _RejectDialog(suggestionId: suggestion.id),
                ),
              ),
              child: Text(l10n.reject),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ret notu zorunludur; istek diyalogdan gönderilir ki hatada not kaybolmasın.
class _RejectDialog extends ConsumerStatefulWidget {
  final int suggestionId;

  const _RejectDialog({required this.suggestionId});

  @override
  ConsumerState<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends ConsumerState<_RejectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _reject() async {
    if (_busy || !validateForm(_formKey)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(suggestionApiProvider)
          .reject(widget.suggestionId, _note.text.trim());
      if (mounted) _finishReview(context, ref, l10n.suggestionRejectedDone);
    } catch (e) {
      if (!mounted) return;
      if (_isAlreadyReviewed(e)) {
        _finishReview(context, ref, apiErrorText(l10n, e));
      } else {
        setState(() => _error = e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    return AlertDialog(
      title: Text(l10n.rejectTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Form(
            key: _formKey,
            child: VehicleFormField(
              controller: _note,
              label: l10n.adminNote,
              helper: l10n.rejectNoteHint,
              maxLength: 500,
              maxLines: 3,
              validator: (v) => VehicleValidators.requiredText(l10n, v),
            ),
          ),
          if (error != null)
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
        SubmitButton(
          label: l10n.reject,
          busy: _busy,
          destructive: true,
          onPressed: _reject,
        ),
      ],
    );
  }
}

/// Öneriden doldurulan onay formu; yönetici eksikleri tamamlar.
class _ApproveScreen extends ConsumerStatefulWidget {
  final VehicleSuggestion suggestion;

  const _ApproveScreen({required this.suggestion});

  @override
  ConsumerState<_ApproveScreen> createState() => _ApproveScreenState();
}

class _ApproveScreenState extends ConsumerState<_ApproveScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _brand = TextEditingController(text: widget.suggestion.brandName);
  late final _model = TextEditingController(text: widget.suggestion.modelName);
  final _country = TextEditingController();
  final _note = TextEditingController();
  // İlk kez `build` içinde okunur; o sırada dil bilgisi hazırdır.
  late final _trim = TrimFormController.fromSuggestion(
      AppLocalizations.of(context), widget.suggestion);
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [_brand, _model, _country, _note]) {
      controller.dispose();
    }
    _trim.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (_busy || !validateForm(_formKey)) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(suggestionApiProvider).approve(
            widget.suggestion.id,
            brandName: _brand.text.trim(),
            brandCountry: textOrNull(_country.text),
            modelName: _model.text.trim(),
            trim: _trim.value(),
            adminNote: textOrNull(_note.text),
          );
      if (mounted) _finishReview(context, ref, l10n.suggestionApprovedDone);
    } catch (e) {
      if (!mounted) return;
      if (_isAlreadyReviewed(e)) {
        _finishReview(context, ref, apiErrorText(l10n, e));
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
    final engineInfo = widget.suggestion.engineInfo;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.approveTitle)),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUnfocus,
        child: AuthFormBody(
          children: [
            VehicleFormField(
              controller: _brand,
              label: l10n.vehicleBrand,
              maxLength: 100,
              validator: (v) => VehicleValidators.requiredText(l10n, v),
            ),
            VehicleFormField(
              controller: _country,
              label: l10n.optional(l10n.brandCountry),
              helper: l10n.brandCountryHint,
              maxLength: 50,
            ),
            VehicleFormField(
              controller: _model,
              label: l10n.vehicleModel,
              maxLength: 150,
              validator: (v) => VehicleValidators.requiredText(l10n, v),
            ),
            if (engineInfo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text('${l10n.vehicleEngineInfo}: $engineInfo'),
              ),
            TrimForm(controller: _trim),
            VehicleFormField(
              controller: _note,
              label: l10n.optional(l10n.adminNote),
              maxLength: 500,
              maxLines: 2,
            ),
            SubmitButton(
              label: l10n.approve,
              busy: _busy,
              onPressed: _approve,
            ),
          ],
        ),
      ),
    );
  }
}
