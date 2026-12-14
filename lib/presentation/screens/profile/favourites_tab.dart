import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/destination_provider.dart';
import '../../../providers/favourite_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../widgets/destination_list_tile.dart';
import '../../widgets/favourite_button.dart';
import '../../widgets/state_views.dart';

/// Profile -> "Favourites" tab: saved destinations (READ + REMOVE).
/// Favourites are added with the heart on destination cards and sheets.
class FavouritesTab extends StatelessWidget {
  const FavouritesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final favourites = context.watch<FavouriteProvider>();
    final destinations = context.watch<DestinationProvider>();
    final saved = [
      for (final id in favourites.ids)
        if (destinations.byId(id) != null) destinations.byId(id)!,
    ];

    if (saved.isEmpty) {
      return EmptyState(
        icon: Icons.favorite_border,
        title: 'No favourites yet',
        message: 'Tap the heart on any destination to save it here. '
            'Favourites are available offline.',
        actionLabel: 'Explore destinations',
        onAction: () => context.read<NavigationProvider>().openExplore(),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: saved.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final destination = saved[index];
        return DestinationListTile(
          destination: destination,
          onTap: () => showDestinationSheet(context, destination.id),
          trailing: FavouriteButton(destinationId: destination.id),
        );
      },
    );
  }
}
