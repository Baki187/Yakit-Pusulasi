import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_app/core/providers/providers.dart';
import 'package:mobile_app/core/services/geocoding_service.dart';

class AddressSearchBar extends ConsumerStatefulWidget {
  final LatLng? currentLocation;
  final ValueChanged<GeocodingResult> onResultSelected;

  const AddressSearchBar({
    this.currentLocation,
    required this.onResultSelected,
    super.key,
  });

  @override
  ConsumerState<AddressSearchBar> createState() => _AddressSearchBarState();
}

class _AddressSearchBarState extends ConsumerState<AddressSearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;
  List<GeocodingResult> _results = [];
  bool _isLoading = false;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _isExpanded = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    final text = query.trim();
    if (text.isEmpty) {
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      setState(() {
        _results = [];
        _isLoading = false;
      });
      return;
    }

    // 1. Koordinat yapıştırma kontrolü (örn: 41.015, 28.979)
    final coordRegExp = RegExp(r'^(\-?\d+(?:\.\d+)?)\s*,\s*(\-?\d+(?:\.\d+)?)$');
    var match = coordRegExp.firstMatch(text);
    
    // 2. Google Maps URL yapıştırma kontrolü (örn: maps.google.com/?q=41.015,28.979)
    if (match == null) {
      final urlRegExp = RegExp(r'[?&]q=(\-?\d+(?:\.\d+)?),(\-?\d+(?:\.\d+)?)');
      match = urlRegExp.firstMatch(text);
    }

    if (match != null) {
      final lat = double.tryParse(match.group(1)!);
      final lng = double.tryParse(match.group(2)!);
      if (lat != null && lng != null) {
        setState(() {
          _results = [
            GeocodingResult(
              displayName: 'Girilen Koordinat',
              location: LatLng(lat, lng),
            )
          ];
          _isLoading = false;
        });
        return;
      }
    }

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final service = ref.read(geocodingServiceProvider);
        final results = await service.searchAddress(query,
            currentLocation: widget.currentLocation);
        if (mounted) {
          setState(() {
            _results = results;
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _isLoading = false);
      }
    });
  }

  void _selectResult(GeocodingResult result) {
    _focusNode.unfocus();
    _controller.clear();
    setState(() {
      _results = [];
      _isExpanded = false;
    });
    widget.onResultSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Arama Çubuğu
        Container(
          decoration: BoxDecoration(
            color: const Color.fromRGBO(26, 26, 46, 0.95),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.3),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            style: const TextStyle(color: Colors.white),
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Adres veya mekan ara (örn: Kadıköy Moda)',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              suffixIcon: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Color(0xFF6C63FF)),
                        ),
                      ),
                    )
                  : (_controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white54),
                          onPressed: () {
                            _controller.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),

        // Sonuç Listesi
        if (_isExpanded && _results.isNotEmpty)
          Container(
            margin: const EdgeInsets.top(8),
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              color: const Color.fromRGBO(26, 26, 46, 0.95),
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _results.length,
              separatorBuilder: (_, __) => const Divider(
                color: Colors.white12,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final r = _results[index];
                return ListTile(
                  leading: const Icon(Icons.location_on, color: Color(0xFF6C63FF)),
                  title: Text(
                    r.displayName,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _selectResult(r),
                );
              },
            ),
          ),
      ],
    );
  }
}
