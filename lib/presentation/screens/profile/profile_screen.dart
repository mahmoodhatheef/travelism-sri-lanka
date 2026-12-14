import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/navigation_provider.dart';
import 'account_tab.dart';
import 'culture_tab.dart';
import 'favourites_tab.dart';
import 'offline_tab.dart';

/// MAIN SCREEN 5 - PROFILE.
///
/// Four internal tabs instead of separate pages:
///   Account     - user details, preferences, sync status, about, logout
///   Favourites  - saved destinations (add/remove)
///   Culture     - Local Culture Guide (phrases, customs, food...)
///   Offline     - Offline Travel Guide (saved data, essentials, sync)
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final NavigationProvider _navigation;

  @override
  void initState() {
    super.initState();
    _navigation = context.read<NavigationProvider>();
    _tabs = TabController(
      length: 4,
      vsync: this,
      initialIndex: _navigation.profileTab,
    );
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) _navigation.setProfileTab(_tabs.index);
    });
    _navigation.addListener(_followNavigation);
  }

  void _followNavigation() {
    if (_tabs.index != _navigation.profileTab) {
      _tabs.animateTo(_navigation.profileTab);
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
        title: const Text('Profile'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.charcoal,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.olive,
          tabs: const [
            Tab(icon: Icon(Icons.person_outline), text: 'Account'),
            Tab(icon: Icon(Icons.favorite_border), text: 'Favourites'),
            Tab(icon: Icon(Icons.translate), text: 'Culture'),
            Tab(icon: Icon(Icons.offline_pin_outlined), text: 'Offline'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          AccountTab(),
          FavouritesTab(),
          CultureTab(),
          OfflineTab(),
        ],
      ),
    );
  }
}
