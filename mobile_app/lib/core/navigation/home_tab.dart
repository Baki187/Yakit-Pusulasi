import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HomeTab {
  calculate,
  prices,
  routes,
  fuelLog,
  vehicles,
  guestAccount,
  profile,
}

/// Ana gezinmenin seçili sekmesi. Ana ekran kapanınca başa döner.
final homeTabProvider =
    StateProvider.autoDispose<HomeTab>((ref) => HomeTab.calculate);
