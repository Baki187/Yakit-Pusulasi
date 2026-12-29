// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_info/utils/app_info.dart';
import '../models/geo_point.dart';
import '../models/geocode_result.dart';
import '../providers/geocoding_providers.dart';
import '../widgets/my_location_button.dart';
import '../widgets/route_map.dart';

/// S05 Adres arama. Seçilen noktayla ([GeoPoint]) kapanır; konumdan veya
/// haritadan seçilen noktanın etiketi yoktur.
class AddressSearchScreen extends ConsumerStatefulWidget {
  /// Hangi noktanın seçildiği.
  final String title;
  final GeoPoint? initial;

  const AddressSearchScreen({super.key, required this.title, this.initial});

  @override
  ConsumerState<AddressSearchScreen> createState() =>
      _AddressSearchScreenState();
}

class _AddressSearchScreenState extends ConsumerState<AddressSearchScreen> {
  final _controller = TextEditingController();

  /// Kullanıcının başlattığı arama; metin değişince silinir.
  AddressQuery? _query;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _text => _controller.text.trim();

  bool get _canSearch => _text.length >= minAddressQueryLength;

  /// Yazarken istek gönderilmez: adres servisinin kullanım kuralı.
  void _search() {
    if (!_canSearch) return;
    FocusScope.of(context).unfocus();
    final query = (text: _text, lang: AppLocalizations.of(context).localeName);
    // Hata veren arama aynı metinle yeniden başlatılabilir.
    if (query == _query && ref.read(addressSearchProvider(query)).hasError) {
      ref.invalidate(addressSearchProvider(query));
    }
    setState(() => _query = query);
  }

  void _clear() => setState(() {
        _controller.clear();
        _query = null;
      });

  void _close(GeoPoint point) => Navigator.pop(context, point);

  /// Yalnızca aramayla bulunan noktalar son aramalara yazılır.
  void _closeWithSearched(GeoPoint point) {
    ref.read(recentSearchesProvider.notifier).add(point);
    _close(point);
  }

  Future<void> _pickOnMap() async {
    final point = await Navigator.push<GeoPoint>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _MapPickScreen(title: widget.title, initial: widget.initial),
      ),
    );
    if (point != null && mounted) _close(point);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Arama sürerken de izlenir: seçim anında kayıt hazır olsun.
    final recents = ref.watch(recentSearchesProvider).valueOrNull ?? const [];
    final query = _query;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (_) => setState(() => _query = null),
                onSubmitted: (_) => _search(),
                textInputAction: TextInputAction.search,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                decoration: InputDecoration(
                  hintText: l10n.addressSearchHint,
                  helperText: _text.isNotEmpty && !_canSearch
                      ? l10n.searchMinLength
                      : null,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_controller.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          tooltip: l10n.clear,
                          onPressed: _clear,
                        ),
                      IconButton(
                        icon: const Icon(Icons.search),
                        tooltip: l10n.search,
                        onPressed: _canSearch ? _search : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: query != null
                  ? _results(l10n, query)
                  : _shortcuts(l10n, recents),
            ),
          ],
        ),
      ),
    );
  }

  Widget _results(AppLocalizations l10n, AddressQuery query) {
    return AsyncStateView<List<GeocodeResult>>(
      key: ValueKey(query),
      value: ref.watch(addressSearchProvider(query)),
      isEmpty: (list) => list.isEmpty,
      empty: EmptyView(message: l10n.searchEmpty),
      onRetry: () => ref.invalidate(addressSearchProvider(query)),
      data: (list) => ListView.builder(
        itemCount: list.length + 1,
        itemBuilder: (_, i) {
          if (i == list.length) return const _GeoapifyAttribution();
          final result = list[i];
          final point = result.toPoint();
          return ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(point.displayName),
            subtitle: result.displayAddress.isEmpty
                ? null
                : Text(
                    result.displayAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            onTap: () => _closeWithSearched(point),
          );
        },
      ),
    );
  }

  Widget _shortcuts(AppLocalizations l10n, List<GeoPoint> recents) {
    return ListView(
      children: [
        MyLocationButton(asTile: true, onLocated: _close),
        ListTile(
          leading: const Icon(Icons.map_outlined),
          title: Text(l10n.pickOnMap),
          onTap: _pickOnMap,
        ),
        if (recents.isNotEmpty) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(l10n.recentSearches,
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                TextButton(
                  onPressed: ref.read(recentSearchesProvider.notifier).clear,
                  child: Text(l10n.clear),
                ),
              ],
            ),
          ),
          for (final point in recents)
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(
                point.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => _closeWithSearched(point),
            ),
        ],
      ],
    );
  }
}

/// Sonuç listesinin altındaki kaynak gösterimi; ücretsiz planın koşuludur ve
/// çevrilmez.
class _GeoapifyAttribution extends ConsumerWidget {
  const _GeoapifyAttribution();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: TextButton(
          onPressed: () => openExternalLink(
            context,
            ref,
            AppInfo.geoapifyUri,
            failureText: AppLocalizations.of(context).openLinkFailed,
          ),
          child: const Text('Powered by Geoapify'),
        ),
      ),
    );
  }
}

/// Harita ortasındaki işaretle nokta seçimi.
class _MapPickScreen extends StatefulWidget {
  final String title;
  final GeoPoint? initial;

  const _MapPickScreen({required this.title, this.initial});

  @override
  State<_MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<_MapPickScreen> {
  static const double _pinSize = 48;

  final _controller = MapController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.initial;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FlutterMap(
                    mapController: _controller,
                    options: MapOptions(
                      initialCenter: initial?.latLng ?? defaultMapCenter,
                      initialZoom: initial == null ? defaultMapZoom : 14,
                      interactionOptions: mapInteraction,
                    ),
                    children: const [MapTiles(), MapAttribution()],
                  ),
                  // Simgenin ucu harita ortasına gelir.
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: _pinSize),
                      child: Icon(
                        Icons.location_pin,
                        size: _pinSize,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    GeoPoint.fromLatLng(_controller.camera.center),
                  ),
                  child: Text(AppLocalizations.of(context).pickThisPoint),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
