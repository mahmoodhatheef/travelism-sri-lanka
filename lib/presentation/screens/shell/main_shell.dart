import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/navigation_provider.dart';
import '../../widgets/travel_nav_bar.dart';
import '../explore/explore_screen.dart';
import '../home/home_screen.dart';
import '../planner/planner_screen.dart';
import '../profile/profile_screen.dart';
import '../trips/my_trips_screen.dart';

/// The main app frame after login: 5 tabs + the custom [TravelNavBar].
///
/// IndexedStack keeps every tab alive, so switching tabs does not lose
/// scroll position or typed search text.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const List<TravelNavItem> _items = [
    TravelNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home'),
    TravelNavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore,
        label: 'Explore'),
    TravelNavItem(icon: Icons.route, activeIcon: Icons.route, label: 'Plan'),
    TravelNavItem(
        icon: Icons.luggage_outlined,
        activeIcon: Icons.luggage,
        label: 'My Trips'),
    TravelNavItem(
        icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<NavigationProvider>();

    return PopScope(
      // Android back button:
      //  - on Home: the app is allowed to close;
      //  - anywhere else: go back to the previous main screen (or Home).
      // Open bottom sheets and dialogs close first, before this runs.
      canPop: navigation.isOnHome,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) navigation.goBack();
      },
      child: Scaffold(
        body: IndexedStack(
          index: navigation.index,
          children: const [
            HomeScreen(),
            ExploreScreen(),
            PlannerScreen(),
            MyTripsScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: TravelNavBar(
          items: _items,
          currentIndex: navigation.index,
          onTap: navigation.goTo,
        ),
      ),
    );
  }
}
