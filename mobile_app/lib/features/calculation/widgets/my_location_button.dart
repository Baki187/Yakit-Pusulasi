// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../models/geo_point.dart';
import '../services/location_service.dart';

/// Cihaz konumunu alır: izin açıklaması, izin, konum. S04'te simge, S05'te
/// satır olarak görünür.
class MyLocationButton extends ConsumerStatefulWidget {
  final ValueChanged<GeoPoint> onLocated;
  final bool asTile;

  const MyLocationButton({
    super.key,
    required this.onLocated,
    this.asTile = false,
  });

  @override
  ConsumerState<MyLocationButton> createState() => _MyLocationButtonState();
}

class _MyLocationButtonState extends ConsumerState<MyLocationButton> {
  bool _busy = false;

  /// Gösterge yalnızca konum beklenirken döner, izin sorulurken dönmez.
  bool _locating = false;

  Future<void> _locate() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final service = ref.read(locationServiceProvider);
    try {
      var access = await service.checkAccess();
      if (access == LocationAccess.denied) {
        if (!mounted) return;
        // İzin penceresinden önce neden istendiği açıklanır (docs/05 Bölüm 11).
        final accepted = await showConfirmDialog(
          context,
          title: l10n.myLocation,
          message: l10n.locationRationale,
        );
        if (accepted) access = await service.requestAccess();
      }
      if (access != LocationAccess.granted) {
        _showHint(
          l10n.locationDenied,
          canOpenSettings: access == LocationAccess.deniedForever,
        );
        return;
      }
      if (!mounted) return;
      setState(() => _locating = true);
      final point = await service.current();
      if (mounted) widget.onLocated(point);
    } catch (_) {
      _showHint(l10n.locationUnavailable);
    } finally {
      if (mounted) setState(() => _busy = _locating = false);
    }
  }

  void _showHint(String message, {bool canOpenSettings = false}) {
    if (!mounted) return;
    final service = ref.read(locationServiceProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        persist: false,
        action: canOpenSettings
            ? SnackBarAction(
                label: AppLocalizations.of(context).locationOpenSettings,
                onPressed: service.openSettings,
              )
            : null,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).myLocation;
    final icon = _locating
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.my_location);
    final onPressed = _busy ? null : _locate;
    return widget.asTile
        ? ListTile(leading: icon, title: Text(label), onTap: onPressed)
        : IconButton(icon: icon, tooltip: label, onPressed: onPressed);
  }
}
