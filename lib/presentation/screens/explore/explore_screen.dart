import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/navigation_provider.dart';
import 'destinations_tab.dart';
import 'hidden_gems_tab.dart';
import 'rainy_day_tab.dart';

/// MAIN SCREEN 2 - EXPLORE.
///
/// Three internal tabs instead of separate pages:
///   Destinations | Hidden Gems | Rainy Day
/// Destination details open in a bottom sheet.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final NavigationProvider _navigation;

  @override
  void initState() {
    super.initState();
    _navigation = context.read<NavigationProvider>();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: _navigation.exploreTab,
    );
    // Tab tapped by the user -> remember it.
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) _navigation.setExploreTab(_tabs.index);
    });
    // Another screen asked for a tab (e.g. "Rainy day" from a trip).
    _navigation.addListener(_followNavigation);
  }

  void _followNavigation() {
    if (_tabs.index != _navigation.exploreTab) {
      _tabs.animateTo(_navigation.exploreTab);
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
        title: const Text('Explore Sri Lanka'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.charcoal,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.olive,
          tabs: const [
            Tab(icon: Icon(Icons.travel_explore), text: 'Destinations'),
            Tab(icon: Icon(Icons.diamond_outlined), text: 'Hidden Gems'),
            Tab(icon: Icon(Icons.umbrella_outlined), text: 'Rainy Day'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          DestinationsTab(),
          HiddenGemsTab(),
          RainyDayTab(),
        ],
      ),
    );
  }
}
