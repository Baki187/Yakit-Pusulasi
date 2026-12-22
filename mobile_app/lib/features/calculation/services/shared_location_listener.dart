import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import '../../../core/navigation/home_tab.dart';
import '../../auth/providers/permission_provider.dart';
import '../models/geocode_result.dart';
import '../providers/trip_form_provider.dart';
import 'geocoding_api.dart';

/// Başka uygulamadan paylaşılan metinler; testte sahtesi verilir.
abstract interface class SharedTextSource {
  /// Uygulama paylaşımla açıldıysa o metin.
  Future<String?> initialText();

  /// Uygulama açıkken gelenler.
  Stream<String> get texts;
}

final sharedTextSourceProvider = Provider<SharedTextSource>((ref) =>
    Platform.isAndroid ? const _IntentTextSource() : const _NoTextSource());

class _NoTextSource implements SharedTextSource {
  const _NoTextSource();

  @override
  Future<String?> initialText() async => null;

  @override
  Stream<String> get texts => const Stream.empty();
}

class _IntentTextSource implements SharedTextSource {
  const _IntentTextSource();

  static String? _text(List<SharedMediaFile> files) {
    for (final file in files) {
      if (file.type == SharedMediaType.text ||
          file.type == SharedMediaType.url) {
        return file.path;
      }
    }
    return null;
  }

  @override
  Future<String?> initialText() async {
    final files = await ReceiveSharingIntent.instance.getInitialMedia();
    await ReceiveSharingIntent.instance.reset();
    return _text(files);
  }

  @override
  Stream<String> get texts => ReceiveSharingIntent.instance
      .getMediaStream()
      .map(_text)
      .where((text) => text != null)
      .cast<String>();
}

/// Son paylaşımın sonucu; her paylaşımda yeni nesnedir.
class SharedLocationEvent {
  /// `false`: bağlantıdan konum okunamadı.
  final bool success;

  SharedLocationEvent({required this.success});
}

/// Uygulama kökünde izlenir.
final sharedLocationListenerProvider =
    NotifierProvider<SharedLocationListener, SharedLocationEvent?>(
        SharedLocationListener.new);

/// Paylaşılan konumu varış noktası yapar ve Hesapla sekmesine geçer.
class SharedLocationListener extends Notifier<SharedLocationEvent?> {
  static final RegExp _url = RegExp(r'https?://\S+');

  /// Giriş ekranı açıkken gelen paylaşım, oturum hazır olana kadar bekler.
  String? _waiting;
  int _generation = 0;

  @override
  SharedLocationEvent? build() {
    final source = ref.watch(sharedTextSourceProvider);
    final subscription = source.texts.listen(_receive, onError: (_) {});
    ref.onDispose(() {
      _generation++;
      subscription.cancel();
    });
    ref.listen(permissionProvider, (_, __) => _process());
    unawaited(_readInitial(source));
    return null;
  }

  Future<void> _readInitial(SharedTextSource source) async {
    final generation = _generation;
    try {
      final text = await source.initialText();
      // Bu arada yeni paylaşım geldiyse o geçerlidir.
      if (text != null && generation == _generation) _receive(text);
    } catch (_) {
      // Paylaşım okunamazsa uygulama olağan biçimde açılır.
    }
  }

  void _receive(String text) {
    _generation++;
    _waiting = text;
    _process();
  }

  Future<void> _process() async {
    final text = _waiting;
    if (text == null ||
        !ref.read(permissionProvider).contains(AppPermission.calcRun)) {
      return;
    }
    _waiting = null;
    final generation = _generation;
    final url = _url.stringMatch(text);
    GeocodeResult? result;
    if (url != null) {
      try {
        result = await ref.read(geocodingApiProvider).resolveSharedLink(url);
      } catch (_) {
        // Aşağıda "okunamadı" olarak bildirilir.
      }
    }
    if (generation != _generation) return;
    if (result != null) {
      ref.read(tripFormProvider.notifier).setDestination(result.toPoint());
      ref.read(homeTabProvider.notifier).state = HomeTab.calculate;
    }
    state = SharedLocationEvent(success: result != null);
  }
}
