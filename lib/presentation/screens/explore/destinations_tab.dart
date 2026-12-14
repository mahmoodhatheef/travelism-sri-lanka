import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/destination_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../widgets/destination_card.dart';
import '../../widgets/state_views.dart';

/// Explore -> "Destinations" tab: search, category filter chips and a grid
/// of destination cards. Tapping a card opens the destination bottom sheet.
class DestinationsTab extends StatefulWidget {
  const DestinationsTab({super.key});

  @override
  State<DestinationsTab> createState() => _DestinationsTabState();
}

class _DestinationsTabState extends State<DestinationsTab> {
  final _searchController = TextEditingController();
  late final DestinationProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<DestinationProvider>();
    _searchController.text = _provider.query;
    // If Home sets a search text, copy it into this screen's search box.
    _provider.addListener(_syncSearchText);
  }

  void _syncSearchText() {
    if (_searchController.text != _provider.query) {
      _searchController.text = _provider.query;
    }
  }

  @override
  void dispose() {
    _provider.removeListener(_syncSearchText);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destinations = context.watch<DestinationProvider>();
    final results = destinations.filtered;

    Widget content;
    if (destinations.isLoading && destinations.all.isEmpty) {
      content = const LoadingView(message: 'Loading destinations...');
    } else if (destinations.errorMessage != null && destinations.all.isEmpty) {
      content = ErrorState(
        message: destinations.errorMessage!,
        onRetry: destinations.load,
      );
    } else if (results.isEmpty) {
      content = EmptyState(
        icon: Icons.search_off,
        title: 'No destinations found',
        message: 'Try a different search word or category.',
        actionLabel: 'Clear filters',
        onAction: destinations.clearFilters,
      );
    } else {
      content = GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.78,
        ),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final destination = results[index];
          return DestinationCard(
            destination: destination,
            showFavourite: true,
            onTap: () => showDestinationSheet(context, destination.id),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: destinations.setQuery,
            decoration: InputDecoration(
              hintText: 'Search by name, district or province',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: destinations.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: () => destinations.setQuery(''),
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: DestinationCategories.filterKeys.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final key = DestinationCategories.filterKeys[index];
              final selected = destinations.category == key;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => destinations.setCategory(key),
                avatar: Icon(
                  DestinationCategories.icon(key),
                  size: 16,
                  color: AppColors.charcoal,
                ),
                label: Text(DestinationCategories.label(key)),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Text(
            '${results.length} ${results.length == 1 ? 'place' : 'places'}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}
