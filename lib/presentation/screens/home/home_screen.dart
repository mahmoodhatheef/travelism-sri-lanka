import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/destination.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/culture_provider.dart';
import '../../../providers/destination_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/trip_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../sheets/trip_sheet.dart';
import '../../widgets/connection_status_chip.dart';
import '../../widgets/culture_widgets.dart';
import '../../widgets/destination_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';
import '../../widgets/trip_card.dart';

/// Home dashboard: greeting, search, featured / popular / hidden-gem lists
/// and a shortcut to the Smart Trip Planner.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Opens the Explore tab, optionally with a search text or category.
  static void _openExplore(
    BuildContext context, {
    String query = '',
    String category = DestinationCategories.all,
  }) {
    final destinations = context.read<DestinationProvider>();
    destinations.setQuery(query);
    destinations.setCategory(category);
    context.read<NavigationProvider>().openExplore();
  }

  @override
  Widget build(BuildContext context) {
    final destinations = context.watch<DestinationProvider>();
    final firstName = context.watch<AuthProvider>().firstName;

    Widget body;
    if (destinations.isLoading && destinations.all.isEmpty) {
      body = const LoadingView(message: 'Loading destinations...');
    } else if (destinations.errorMessage != null && destinations.all.isEmpty) {
      body = ErrorState(
        message: destinations.errorMessage!,
        onRetry: destinations.load,
      );
    } else {
      body = RefreshIndicator(
        onRefresh: destinations.load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _Greeting(firstName: firstName),
            const SizedBox(height: 18),
            _SearchBox(onSearch: (text) => _openExplore(context, query: text)),
            const SizedBox(height: 20),
            const _QuickActions(),
            const _RecentTrips(),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Featured destinations',
              subtitle: 'Iconic places to start with',
              actionLabel: 'See all',
              onAction: () => _openExplore(context),
            ),
            const SizedBox(height: 12),
            _HorizontalDestinations(
              destinations: destinations.featured,
              cardWidth: 250,
              cardHeight: 230,
            ),
            const SizedBox(height: 26),
            _PlannerPromoCard(
              onStart: () => context
                  .read<NavigationProvider>()
                  .goTo(NavigationProvider.plan),
            ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Popular destinations',
              actionLabel: 'See all',
              onAction: () => _openExplore(context),
            ),
            const SizedBox(height: 12),
            _HorizontalDestinations(
              destinations: destinations.popular,
              cardWidth: 160,
              cardHeight: 200,
            ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Hidden gems',
              subtitle: 'Lesser-known places worth the journey',
              actionLabel: 'See all',
              onAction: () => context.read<NavigationProvider>().openExplore(
                    tab: NavigationProvider.exploreHiddenGems,
                  ),
            ),
            const SizedBox(height: 12),
            _HorizontalDestinations(
              destinations: destinations.hiddenGems,
              cardWidth: 160,
              cardHeight: 200,
            ),
            const SizedBox(height: 26),
            const _TravelTips(),
          ],
        ),
      );
    }

    return Scaffold(body: SafeArea(bottom: false, child: body));
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.firstName});

  final String firstName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ayubowan, $firstName',
                style:
                    const TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
              const SizedBox(height: 2),
              const Text(
                'Where to next?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        ConnectionStatusChip(
          onTap: () => context
              .read<NavigationProvider>()
              .openProfile(tab: NavigationProvider.profileOffline),
        ),
      ],
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return TextField(
      textInputAction: TextInputAction.search,
      onSubmitted: (value) {
        if (value.trim().isNotEmpty) onSearch(value.trim());
      },
      decoration: const InputDecoration(
        hintText: 'Search destinations or districts',
        prefixIcon: Icon(Icons.search),
      ),
    );
  }
}

class _HorizontalDestinations extends StatelessWidget {
  const _HorizontalDestinations({
    required this.destinations,
    required this.cardWidth,
    required this.cardHeight,
  });

  final List<Destination> destinations;
  final double cardWidth;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    if (destinations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No destinations in this list yet.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return SizedBox(
      height: cardHeight + 12, // extra space so the card shadow is not cut off
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: destinations.length,
        separatorBuilder: (context, index) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final destination = destinations[index];
          return Align(
            alignment: Alignment.topCenter,
            child: DestinationCard(
              destination: destination,
              width: cardWidth,
              height: cardHeight,
              onTap: () => showDestinationSheet(context, destination.id),
            ),
          );
        },
      ),
    );
  }
}

/// Charcoal card that sends the user to the Smart Trip Planner tab.
class _PlannerPromoCard extends StatelessWidget {
  const _PlannerPromoCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Trip Planner',
                  style: TextStyle(
                    color: AppColors.sage,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Plan a trip that fits your budget and days.',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: onStart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.sage,
                      foregroundColor: AppColors.charcoal,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    icon: const Icon(Icons.route, size: 18),
                    label: const Text('Start planning'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.map_outlined, color: AppColors.sage, size: 32),
          ),
        ],
      ),
    );
  }
}

/// Shortcuts to features inside the other main screens' tabs.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  static NavigationProvider _navigation(BuildContext context) =>
      context.read<NavigationProvider>();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _QuickAction(
          icon: Icons.diamond_outlined,
          label: 'Hidden gems',
          onTap: () => _navigation(context)
              .openExplore(tab: NavigationProvider.exploreHiddenGems),
        ),
        _QuickAction(
          icon: Icons.umbrella_outlined,
          label: 'Rainy day',
          onTap: () => _navigation(context).openRainyDay(null),
        ),
        _QuickAction(
          icon: Icons.translate,
          label: 'Culture',
          onTap: () => _navigation(context)
              .openProfile(tab: NavigationProvider.profileCulture),
        ),
        _QuickAction(
          icon: Icons.favorite_border,
          label: 'Favourites',
          onTap: () => _navigation(context)
              .openProfile(tab: NavigationProvider.profileFavourites),
        ),
        _QuickAction(
          icon: Icons.offline_pin_outlined,
          label: 'Offline',
          onTap: () => _navigation(context)
              .openProfile(tab: NavigationProvider.profileOffline),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: AppColors.charcoal),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontSize: 11, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Up to three saved trips, with a link to My Trips.
class _RecentTrips extends StatelessWidget {
  const _RecentTrips();

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripProvider>().trips.take(3).toList();
    final destinations = context.watch<DestinationProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final navigation = context.read<NavigationProvider>();

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Recent trips',
            actionLabel: trips.isEmpty ? null : 'See all',
            onAction: () => navigation.goTo(NavigationProvider.trips),
          ),
          const SizedBox(height: 10),
          if (trips.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.luggage_outlined, color: AppColors.olive),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No trips yet. Use the Smart Trip Planner to create '
                      'your first budget-friendly trip.',
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          for (final trip in trips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TripCard(
                trip: trip,
                destinationName:
                    destinations.byId(trip.destinationId)?.name ?? 'Sri Lanka',
                imagePath: destinations.byId(trip.destinationId)?.image ?? '',
                spent: expenses.totalSpentFor(trip.id),
                onTap: () => showTripSheet(context, trip.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// A few travel tips from the bundled culture guide.
class _TravelTips extends StatelessWidget {
  const _TravelTips();

  @override
  Widget build(BuildContext context) {
    final guide = context.watch<CultureProvider>().guide;
    if (guide == null || guide.advice.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Travel tips',
          subtitle: 'Useful before and during your trip',
          actionLabel: 'More',
          onAction: () => context
              .read<NavigationProvider>()
              .openProfile(tab: NavigationProvider.profileCulture),
        ),
        const SizedBox(height: 10),
        for (final item in guide.advice.take(3)) GuideItemCard(item: item),
      ],
    );
  }
}
