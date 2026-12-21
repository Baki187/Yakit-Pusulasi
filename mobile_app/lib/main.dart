// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/user_identity_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // UUID oluştur / mevcut UUID'yi oku
  await UserIdentityService.init();
  runApp(const ProviderScope(child: App()));
}
