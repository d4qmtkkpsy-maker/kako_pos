import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/kasir/kasir_screen.dart';
import '../screens/menu/menu_manajemen_screen.dart';
import '../screens/shift/shift_screen.dart';
import '../screens/laporan/laporan_screen.dart';
import '../screens/pengaturan/pengaturan_screen.dart';
import '../utils/app_theme.dart';

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier() {
    FirebaseAuth.instance.authStateChanges().listen((_) => notifyListeners());
  }
}

class AppRouter {
  static final _authListenable = _AuthChangeNotifier();

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: _authListenable,
    redirect: (context, state) {
      final loggedIn = FirebaseAuth.instance.currentUser != null;
      final isLogin = state.matchedLocation == '/login';
      if (!loggedIn && !isLogin) return '/login';
      if (loggedIn && isLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => _AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/kasir', builder: (_, __) => const KasirScreen()),
          GoRoute(path: '/menu', builder: (_, __) => const MenuManajemenScreen()),
          GoRoute(path: '/shift', builder: (_, __) => const ShiftScreen()),
          GoRoute(path: '/laporan', builder: (_, __) => const LaporanScreen()),
          GoRoute(path: '/pengaturan', builder: (_, __) => const PengaturanScreen()),
        ],
      ),
    ],
  );
}

class _AppShell extends StatelessWidget {
  final Widget child;
  const _AppShell({required this.child});

  int _idx(BuildContext ctx) => switch (GoRouterState.of(ctx).matchedLocation) {
    '/' => 0, '/kasir' => 1, '/menu' => 2, '/shift' => 3, '/laporan' => 4, '/pengaturan' => 5, _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final idx = _idx(context);
    final wide = MediaQuery.of(context).size.width > 900;

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            backgroundColor: AppColors.surfaceLow,
            selectedIndex: idx.clamp(0, 4),
            onDestinationSelected: (i) => _nav(context, i),
            labelType: NavigationRailLabelType.all,
            selectedIconTheme: const IconThemeData(color: AppColors.primary),
            selectedLabelTextStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 11),
            unselectedIconTheme: const IconThemeData(color: AppColors.outline),
            unselectedLabelTextStyle: const TextStyle(color: AppColors.outline, fontSize: 11),
            indicatorColor: AppColors.primaryContainer,
            leading: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('🧋', style: TextStyle(fontSize: 22))),
              ),
            ),
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Dashboard')),
              NavigationRailDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: Text('Kasir')),
              NavigationRailDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: Text('Menu')),
              NavigationRailDestination(icon: Icon(Icons.schedule_outlined), selectedIcon: Icon(Icons.schedule), label: Text('Shift')),
              NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Laporan')),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    color: idx == 5 ? AppColors.primary : AppColors.outline,
                    onPressed: () => context.go('/pengaturan'),
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ]),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx.clamp(0, 4),
        onDestinationSelected: (i) => _nav(context, i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Kasir'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Menu'),
          NavigationDestination(icon: Icon(Icons.schedule_outlined), selectedIcon: Icon(Icons.schedule), label: 'Shift'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Laporan'),
        ],
      ),
    );
  }

  void _nav(BuildContext ctx, int i) => ctx.go(switch(i) { 0 => '/', 1 => '/kasir', 2 => '/menu', 3 => '/shift', 4 => '/laporan', _ => '/' });
}
