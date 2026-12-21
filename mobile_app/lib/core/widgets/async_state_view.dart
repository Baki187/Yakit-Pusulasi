import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/app_localizations.dart';
import '../network/api_error_text.dart';
import 'empty_view.dart';
import 'error_view.dart';
import 'loading_list.dart';
import 'status_banner.dart';

/// `AsyncValue`'u yükleniyor / hata / boş / dolu durumlarına çevirir.
///
/// Önceki veri varsa yenileme veya hata sırasında ekrandan silinmez; hata
/// üstte şerit olarak gösterilir. Yüksekliği sınırlı bir alanda kullanılır.
class AsyncStateView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final VoidCallback? onRetry;

  const AsyncStateView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.empty,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final error = value.error;

    if (value.hasValue) {
      final content = _content(value.requireValue);
      if (error == null) return content;
      return Column(
        children: [
          StatusBanner(
            message: apiErrorText(AppLocalizations.of(context), error),
            kind: StatusBannerKind.error,
          ),
          Expanded(child: content),
        ],
      );
    }

    // Hatadan sonra yeniden denenirken de yükleniyor durumu gösterilir.
    if (value.isLoading || error == null) return const _DelayedLoading();
    return ErrorView(error: error, onRetry: onRetry);
  }

  Widget _content(T value) {
    if (isEmpty?.call(value) ?? false) return empty ?? const EmptyView();
    return data(value);
  }
}

/// Kısa yüklemelerde titreme olmaması için göstergeyi 300 ms geciktirir.
class _DelayedLoading extends StatefulWidget {
  const _DelayedLoading();

  @override
  State<_DelayedLoading> createState() => _DelayedLoadingState();
}

class _DelayedLoadingState extends State<_DelayedLoading> {
  static const _delay = Duration(milliseconds: 300);

  late final Timer _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_delay, () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _visible ? const LoadingList() : const SizedBox();
}
