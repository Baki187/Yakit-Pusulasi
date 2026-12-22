// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/audit_log.dart';
import '../providers/admin_providers.dart';
import '../utils/audit_text.dart';
import '../widgets/paged_list_view.dart';

/// S29 Denetim kaydı (`AUDIT_VIEW`).
class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  @override
  Widget build(BuildContext context) => const PermissionGate(
        permission: AppPermission.auditView,
        child: _AuditListScreen(),
      );
}

class _AuditListScreen extends ConsumerStatefulWidget {
  const _AuditListScreen();

  @override
  ConsumerState<_AuditListScreen> createState() => _AuditListScreenState();
}

class _AuditListScreenState extends ConsumerState<_AuditListScreen> {
  static const AuditFilter _noFilter = (action: null, from: null, to: null);
  static final DateTime _firstDate = DateTime(2000);

  /// Alanlarda görünen filtre; tarih sırası hatalı olabilir.
  AuditFilter _filter = _noFilter;

  /// Listenin gösterdiği son geçerli filtre.
  AuditFilter _applied = _noFilter;

  static bool _isValid(AuditFilter filter) {
    final (action: _, :from, :to) = filter;
    return from == null || to == null || !from.isAfter(to);
  }

  void _setFilter(AuditFilter filter) => setState(() {
        _filter = filter;
        if (_isValid(filter)) _applied = filter;
      });

  Future<DateTime?> _pickDate(DateTime? current) {
    final today = DateUtils.dateOnly(DateTime.now());
    return showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: _firstDate,
      lastDate: today,
    );
  }

  Future<void> _pickFrom() async {
    final date = await _pickDate(_filter.from);
    if (date == null || !mounted) return;
    _setFilter((action: _filter.action, from: date, to: _filter.to));
  }

  Future<void> _pickTo() async {
    final date = await _pickDate(_filter.to);
    if (date == null || !mounted) return;
    _setFilter((action: _filter.action, from: _filter.from, to: date));
  }

  Widget _filters(AppLocalizations l10n) {
    final (:action, :from, :to) = _filter;
    String dateText(DateTime? date) =>
        date == null ? l10n.auditAnyDate : formatDate(l10n, date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String?>(
            // Filtre temizlenince alan da ilk seçeneğe döner.
            key: ValueKey(action),
            initialValue: action,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.auditActionFilter),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.filterAll)),
              for (final code in AuditLog.actions)
                DropdownMenuItem(
                  value: code,
                  child: Text(auditActionLabel(l10n, code),
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) =>
                _setFilter((action: value, from: from, to: to)),
          ),
          const SizedBox(height: 12),
          DateField(
            label: l10n.auditFrom,
            text: dateText(from),
            error: _isValid(_filter) ? null : l10n.auditDateOrder,
            onTap: _pickFrom,
          ),
          const SizedBox(height: 12),
          DateField(
            label: l10n.auditTo,
            text: dateText(to),
            onTap: _pickTo,
          ),
          if (_filter != _noFilter)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => _setFilter(_noFilter),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(l10n.auditClearFilters),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = auditLogsProvider(_applied);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.auditTitle)),
      body: SafeArea(
        child: PagedListView<AuditLog>(
          filters: _filters(l10n),
          filterKey: _applied,
          value: ref.watch(provider),
          emptyMessage: l10n.auditEmpty,
          onRetry: () => ref.invalidate(provider),
          onRefresh: () => ref.refresh(provider.future),
          onLoadMore: () => ref.read(provider.notifier).loadMore(),
          itemBuilder: (log) => _AuditTile(log: log),
        ),
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  final AuditLog log;

  const _AuditTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final target = auditTargetText(l10n, log);
    final change = auditChangeText(l10n, log);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(auditActionLabel(l10n, log.action),
                  style: theme.titleMedium),
              if (change != null) Text(change, style: theme.bodyLarge),
              const SizedBox(height: 4),
              Text(l10n.auditActor(log.actorName ?? l10n.auditNoActor)),
              if (target != null) Text(l10n.auditTarget(target)),
              Text(
                auditTimeText(l10n, log.createdAt),
                style: theme.bodySmall
                    ?.copyWith(color: colors.mutedText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
