import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/navigation_provider.dart';
import '../../widgets/connection_status_chip.dart';
import 'expenses_tab.dart';
import 'trips_tab.dart';

/// MAIN SCREEN 4 - MY TRIPS.
///
/// Two internal tabs instead of separate pages:
///   Trips    - view, edit, re-plan, change status, delete (trip sheet)
///   Expenses - add, edit, delete expenses; budget vs actual
class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final NavigationProvider _navigation;

  @override
  void initState() {
    super.initState();
    _navigation = context.read<NavigationProvider>();
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: _navigation.myTripsTab,
    );
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) _navigation.setMyTripsTab(_tabs.index);
    });
    // e.g. "Manage expenses" in a trip sheet switches to the Expenses tab.
    _navigation.addListener(_followNavigation);
  }

  void _followNavigation() {
    if (_tabs.index != _navigation.myTripsTab) {
      _tabs.animateTo(_navigation.myTripsTab);
    }
  }

  @override
  void dispose() {
    _navigation.removeListener(_followNavigation);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Trips'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: ConnectionStatusChip(
                onTap: () => _navigation.openProfile(
                  tab: NavigationProvider.profileOffline,
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.charcoal,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.olive,
          tabs: const [
            Tab(icon: Icon(Icons.luggage_outlined), text: 'Trips'),
            Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Expenses'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [TripsTab(), ExpensesTab()],
      ),
    );
  }
}
