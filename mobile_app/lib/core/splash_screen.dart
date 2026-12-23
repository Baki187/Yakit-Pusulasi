import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/providers/auth_controller.dart';
import '../l10n/app_localizations.dart';
import 'network/server_waker.dart';
import 'widgets/error_view.dart';

/// S01 Açılış: sunucunun uyanmasını bekler, sonra oturumu denetler. Sonraki
/// ekranı uygulama kökü seçer.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const _wakingDelay = Duration(seconds: 5);

  Timer? _wakingTimer;
  bool _waking = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _wakingTimer?.cancel();
    super.dispose();
  }

  void _start() {
    _error = null;
    _waking = false;
    _wakingTimer = Timer(_wakingDelay, () => setState(() => _waking = true));
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      await ref.read(serverWakerProvider).waitUntilAwake();
      if (!mounted) return;
      await ref.read(authControllerProvider.notifier).bootstrap();
    } catch (e) {
      if (!mounted) return;
      _wakingTimer?.cancel();
      setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = _error;
    return Scaffold(
      body: SafeArea(
        child: error != null
            ? ErrorView(error: error, onRetry: () => setState(_start))
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/app_icon.png',
                          width: 104,
                          height: 104,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 32),
                      CircularProgressIndicator(semanticsLabel: l10n.loading),
                      if (_waking) ...[
                        const SizedBox(height: 24),
                        Text(l10n.serverWaking, textAlign: TextAlign.center),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
