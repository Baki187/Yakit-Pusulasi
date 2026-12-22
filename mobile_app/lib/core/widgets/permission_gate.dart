// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/permission_provider.dart';
import '../network/api_exception.dart';
import 'error_view.dart';

/// Yetki yoksa [child] ekranını hiç oluşturmaz, yetki hatasını gösterir.
/// Yalnızca kullanım kolaylığıdır; asıl denetim backend'dedir.
class PermissionGate extends ConsumerWidget {
  final String permission;
  final Widget child;

  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (hasPermission(ref, permission)) return child;
    return Scaffold(
      appBar: AppBar(),
      body: const ErrorView(error: ApiException(code: 'FORBIDDEN')),
    );
  }
}
