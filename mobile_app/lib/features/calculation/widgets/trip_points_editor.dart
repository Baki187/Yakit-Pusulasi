// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/geo_point.dart';
import '../providers/trip_form_provider.dart';
import 'my_location_button.dart';
import 'route_map.dart';

/// Başlangıç, sıralanabilir duraklar ve varış.
class TripPointsEditor extends ConsumerWidget {
  final VoidCallback onPickOrigin;

  /// Sıra numarası; durak sayısına eşitse yeni durak eklenir.
  final ValueChanged<int> onPickStop;
  final VoidCallback onPickDestination;
  final ValueChanged<GeoPoint> onMyLocation;

  const TripPointsEditor({
    super.key,
    required this.onPickOrigin,
    required this.onPickStop,
    required this.onPickDestination,
    required this.onMyLocation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final trip = ref.watch(tripFormProvider);
    final canAddStop = ref.watch(canAddStopProvider);
    final notifier = ref.read(tripFormProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PointTile(
          mark: l10n.tripOriginMark,
          role: l10n.tripOrigin,
          point: trip.origin,
          onTap: onPickOrigin,
          trailing: [MyLocationButton(onLocated: onMyLocation)],
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: trip.stops.length,
          onReorderItem: notifier.moveStop,
          itemBuilder: (_, i) => _PointTile(
            key: ObjectKey(trip.stops[i]),
            mark: '${i + 1}',
            role: l10n.tripStop('${i + 1}'),
            point: trip.stops[i],
            isEnd: false,
            onTap: () => onPickStop(i),
            trailing: [
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: l10n.tripRemoveStop,
                onPressed: () => notifier.removeStop(i),
              ),
              ReorderableDragStartListener(
                index: i,
                child: Tooltip(
                  message: l10n.tripReorderStop,
                  // Uzun basma sürüklemeyi engellemesin.
                  triggerMode: TooltipTriggerMode.manual,
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Icon(Icons.drag_handle),
                  ),
                ),
              ),
            ],
          ),
        ),
        _PointTile(
          mark: l10n.tripDestinationMark,
          role: l10n.tripDestination,
          point: trip.destination,
          onTap: onPickDestination,
          trailing: [
            IconButton(
              icon: const Icon(Icons.swap_vert),
              tooltip: l10n.tripSwap,
              onPressed: trip.origin == null && trip.destination == null
                  ? null
                  : notifier.swapEnds,
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed:
                canAddStop ? () => onPickStop(trip.stops.length) : null,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(l10n.tripAddStop),
          ),
        ),
        if (!canAddStop)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              l10n.tripStopLimit(ref.watch(appLimitsProvider).maxRouteStops),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.mutedText),
            ),
          ),
      ],
    );
  }
}

class _PointTile extends StatelessWidget {
  final String mark;
  final String role;
  final GeoPoint? point;
  final bool isEnd;
  final VoidCallback onTap;
  final List<Widget> trailing;

  const _PointTile({
    super.key,
    required this.mark,
    required this.role,
    required this.point,
    this.isEnd = true,
    required this.onTap,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = colors.mutedText;
    final point = this.point;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              PointMark(mark: mark, end: isEnd),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(role, style: theme.labelMedium?.copyWith(color: muted)),
                    Text(
                      point?.displayName ??
                          AppLocalizations.of(context).tripPickPoint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyLarge
                          ?.copyWith(color: point == null ? muted : null),
                    ),
                  ],
                ),
              ),
              ...trailing,
            ],
          ),
        ),
      ),
    );
  }
}
