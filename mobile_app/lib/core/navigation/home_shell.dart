// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../../features/auth/providers/permission_provider.dart';
import '../../features/auth/screens/guest_account_screen.dart';
import '../../features/auth/screens/profile_screen.dart';
import '../../features/calculation/screens/calculate_screen.dart';
import '../../features/fuel/screens/fuel_prices_screen.dart';
import '../../features/fuel_log/screens/fuel_log_screen.dart';
import '../../features/notification/providers/notification_providers.dart';
import '../../features/route/screens/saved_routes_screen.dart';
import '../../features/vehicle/screens/my_vehicles_screen.dart';
import '../../l10n/app_localizations.dart';
import 'home_tab.dart';

class _TabDefinition {
  final HomeTab tab;
  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations l10n) label;

  /// `null` ise sekme yetkiyle değil [guestOnly] ile sınırlanır.
  final String? permission;
  final bool guestOnly;

  /// Ekran, sekme ilk açıldığında oluşur; verisi o zaman istenir.
  final bool lazy;

  const _TabDefinition({
    required this.tab,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.permission,
    this.guestOnly = false,
    this.lazy = false,
  });

  bool isVisible({required bool isGuest, required Set<String> permissions}) {
    if (guestOnly && !isGuest) return false;
    return permission == null || permissions.contains(permission);
  }
}

final List<_TabDefinition> _definitions = [
  _TabDefinition(
    tab: HomeTab.calculate,
    icon: Icons.map_outlined,
    selectedIcon: Icons.map,
    label: (l10n) => l10n.tabCalculate,
    permission: AppPermission.calcRun,
  ),
  _TabDefinition(
    tab: HomeTab.prices,
    icon: Icons.local_gas_station_outlined,
    selectedIcon: Icons.local_gas_station,
    label: (l10n) => l10n.tabPrices,
    guestOnly: true,
  ),
  _TabDefinition(
    tab: HomeTab.routes,
    icon: Icons.route_outlined,
    selectedIcon: Icons.route,
    label: (l10n) => l10n.tabRoutes,
    permission: AppPermission.routeOwnManage,
    lazy: true,
  ),
  _TabDefinition(
    tab: HomeTab.fuelLog,
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
    label: (l10n) => l10n.tabFuelLog,
    permission: AppPermission.fuelLogOwnManage,
    lazy: true,
  ),
  _TabDefinition(
    tab: HomeTab.vehicles,
    icon: Icons.directions_car_outlined,
    selectedIcon: Icons.directions_car,
    label: (l10n) => l10n.tabVehicles,
    permission: AppPermission.vehicleOwnManage,
  ),
  _TabDefinition(
    tab: HomeTab.guestAccount,
    icon: Icons.account_circle_outlined,
    selectedIcon: Icons.account_circle,
    label: (l10n) => l10n.tabGuestAccount,
    guestOnly: true,
  ),
  _TabDefinition(
    tab: HomeTab.profile,
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    label: (l10n) => l10n.tabProfile,
    permission: AppPermission.profileOwnManage,
  ),
];

/// Ana gezinme: sekmeler kullanıcının yetkilerine göre oluşur.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  static const double _railBreakpoint = 600;
  static const Duration _exitWindow = Duration(seconds: 3);

  DateTime? _lastBackPress;

  /// En az bir kez açılan sekmeler.
  final Set<HomeTab> _opened = {};

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshUnread);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshUnread() =>
      ref.read(unreadCountProvider.notifier).refreshIfStale();

  void _selectTab(HomeTab tab) =>
      ref.read(homeTabProvider.notifier).state = tab;

  void _onBack() {
    final now = DateTime.now();
    final last = _lastBackPress;
    if (last != null && now.difference(last) < _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPress = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).exitHint),
        duration: _exitWindow,
      ));
  }

  Widget _screen(HomeTab tab) => switch (tab) {
        HomeTab.calculate => const CalculateScreen(),
        HomeTab.prices => const FuelPricesScreen(),
        HomeTab.routes => const SavedRoutesScreen(),
        HomeTab.fuelLog => FuelLogScreen(
            onOpenVehicles: () => _selectTab(HomeTab.vehicles),
          ),
        HomeTab.vehicles => MyVehiclesScreen(
            onVehicleSelected: () => _selectTab(HomeTab.calculate),
          ),
        HomeTab.guestAccount => const GuestAccountScreen(),
        HomeTab.profile => const ProfileScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionProvider);
    final isGuest =
        ref.watch(authControllerProvider.select((s) => s is AuthGuest));
    final tabs = [
      for (final definition in _definitions)
        if (definition.isVisible(isGuest: isGuest, permissions: permissions))
          definition,
    ];
    final selected = ref.watch(homeTabProvider);
    ref.listen(homeTabProvider, (_, __) => _refreshUnread());
    // Seçili sekme artık görünmüyorsa ilk sekmeye düşülür.
    final found = tabs.indexWhere((t) => t.tab == selected);
    final index = found < 0 ? 0 : found;
    if (tabs.isNotEmpty) _opened.add(tabs[index].tab);
    void select(int i) => _selectTab(tabs[i].tab);

    // Gezinme bileşenleri en az iki sekme ister.
    final hasNavigation = tabs.length >= 2;
    final wide = MediaQuery.sizeOf(context).width >= _railBreakpoint;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: Row(
          children: [
            if (wide && hasNavigation)
              SafeArea(
                right: false,
                child: NavigationRail(
                  scrollable: true,
                  labelType: NavigationRailLabelType.all,
                  selectedIndex: index,
                  onDestinationSelected: select,
                  destinations: [
                    for (final t in tabs)
                      NavigationRailDestination(
                        icon: Icon(t.icon),
                        selectedIcon: Icon(t.selectedIcon),
                        label: Text(t.label(l10n)),
                      ),
                  ],
                ),
              ),
            // Anahtar: ekran döndürülünce sekmelerin durumu korunur.
            Expanded(
              key: const ValueKey('content'),
              child: IndexedStack(
                index: index,
                children: [
                  for (final t in tabs)
                    KeyedSubtree(
                      key: ValueKey(t.tab),
                      child: t.lazy && !_opened.contains(t.tab)
                          ? const SizedBox.shrink()
                          : _screen(t.tab),
                    ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide || !hasNavigation
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: [
                  for (final t in tabs)
                    NavigationDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.selectedIcon),
                      label: t.label(l10n),
                    ),
                ],
              ),
      ),
    );
  }
}
