import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../goals/presentation/goals_screen.dart';
import '../../insights/presentation/analytics_screen.dart';
import '../../insights/presentation/dashboard_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../transactions/presentation/transactions_screen.dart';

enum HomeTab { dashboard, transactions, analytics, goals, profile }

/// Selected bottom-navigation tab. A provider (rather than local state) lets
/// any screen switch tabs, e.g. the dashboard's "See all" buttons.
final homeTabProvider = NotifierProvider<HomeTabController, HomeTab>(HomeTabController.new);

class HomeTabController extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.dashboard;

  void select(HomeTab tab) => state = tab;
}

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.space_dashboard_outlined),
      selectedIcon: Icon(Icons.space_dashboard_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Activity',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights_rounded),
      label: 'Insights',
    ),
    NavigationDestination(
      icon: Icon(Icons.savings_outlined),
      selectedIcon: Icon(Icons.savings_rounded),
      label: 'Goals',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    return PopScope(
      // Back on any other tab returns to Home instead of closing the app.
      canPop: tab == HomeTab.dashboard,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(homeTabProvider.notifier).select(HomeTab.dashboard);
      },
      child: Scaffold(
        // IndexedStack keeps every tab alive, so scroll positions and search
        // text survive switching tabs.
        body: IndexedStack(
          index: tab.index,
          children: const [
            DashboardScreen(),
            TransactionsScreen(),
            AnalyticsScreen(),
            GoalsScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          destinations: _destinations,
          onDestinationSelected: (i) =>
              ref.read(homeTabProvider.notifier).select(HomeTab.values[i]),
        ),
      ),
    );
  }
}
