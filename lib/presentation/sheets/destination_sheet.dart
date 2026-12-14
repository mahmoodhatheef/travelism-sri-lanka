import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/destination.dart';
import '../../providers/destination_provider.dart';
import '../../providers/navigation_provider.dart';
import '../widgets/cost_estimate_table.dart';
import '../widgets/destination_image.dart';
import '../widgets/favourite_button.dart';
import '../widgets/hidden_gem_badge.dart';
import '../widgets/info_tile.dart';
import 'app_sheet.dart';

/// DESTINATION DETAILS (bottom sheet, opened from Home, Explore, Profile).
///
/// Shows photos, description, estimated costs, best time, tips, nearby
/// attractions, rainy-day alternatives and location, with buttons to save
/// it as a favourite or plan a trip there.
Future<void> showDestinationSheet(BuildContext context, String destinationId) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext, controller) => _DestinationSheetContent(
      destinationId: destinationId,
      controller: controller,
    ),
  );
}

class _DestinationSheetContent extends StatelessWidget {
  const _DestinationSheetContent({
    required this.destinationId,
    required this.controller,
  });

  final String destinationId;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final destination =
        context.watch<DestinationProvider>().byId(destinationId);

    if (destination == null) {
      return ListView(
        controller: controller,
        padding: const EdgeInsets.all(32),
        children: const [
          Icon(Icons.location_off_outlined, size: 40, color: AppColors.olive),
          SizedBox(height: 12),
          Text('This destination is no longer available.',
              textAlign: TextAlign.center),
        ],
      );
    }

    return ListView(
      controller: controller,
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DestinationImage(
                  assetPath: destination.image,
                  borderRadius: BorderRadius.circular(24),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: FavouriteButton(
                    destinationId: destination.id,
                    onDarkBackground: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        _DetailsBody(destination: destination),
      ],
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _CategoryPill(category: d.category),
              if (d.isHiddenGem) const HiddenGemBadge(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            d.name,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.place_outlined,
                  size: 16, color: AppColors.olive),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${d.district} District, ${d.province} Province',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InfoTile(
                  icon: Icons.calendar_month_outlined,
                  label: 'Best time',
                  value: d.bestTimeToVisit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                  icon: Icons.schedule_outlined,
                  label: 'Ideal stay',
                  value: '${d.idealDays} ${d.idealDays == 1 ? 'day' : 'days'}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                  icon: Icons.payments_outlined,
                  label: 'From',
                  value: '${Formatters.lkr(d.costFor('budget').total)}/day',
                ),
              ),
            ],
          ),
          const _SectionTitle('About'),
          Text(d.description, style: const TextStyle(height: 1.6)),
          const _SectionTitle('Estimated daily costs'),
          CostEstimateTable(destination: d),
          const SizedBox(height: 8),
          const Text(
            AppConstants.costDisclaimer,
            style: TextStyle(
                fontSize: 11, color: AppColors.textMuted, height: 1.4),
          ),
          if (d.tips.isNotEmpty) ...[
            const _SectionTitle('Travel tips'),
            for (final tip in d.tips)
              _BulletRow(icon: Icons.tips_and_updates_outlined, text: tip),
          ],
          if (d.nearby.isNotEmpty) ...[
            const _SectionTitle('Nearby attractions'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final place in d.nearby)
                  Chip(
                    avatar: const Icon(Icons.near_me_outlined,
                        size: 16, color: AppColors.olive),
                    label: Text(place),
                  ),
              ],
            ),
          ],
          if (d.rainyDayAlternatives.isNotEmpty) ...[
            const _SectionTitle('Rainy day alternatives'),
            const Text(
              'Weather-friendly options if rain changes your plans.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            for (final option in d.rainyDayAlternatives)
              _RainyDayCard(option: option),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  final navigation = context.read<NavigationProvider>();
                  Navigator.of(context).pop(); // close the sheet
                  navigation.openRainyDay(d.id);
                },
                icon: const Icon(Icons.umbrella_outlined),
                label: const Text('Open Rainy Day alternatives'),
              ),
            ),
          ],
          const _SectionTitle('Location'),
          _BulletRow(
            icon: Icons.map_outlined,
            text: Formatters.coordinates(d.latitude, d.longitude),
          ),
          if (d.imageCredit.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Photo: ${d.imageCredit}',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () {
              final navigation = context.read<NavigationProvider>();
              Navigator.of(context).pop(); // close the sheet
              navigation.openPlanner(destinationId: d.id);
            },
            icon: const Icon(Icons.route),
            label: const Text('Plan a trip here'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(DestinationCategories.icon(category),
              size: 13, color: AppColors.charcoal),
          const SizedBox(width: 4),
          Text(
            DestinationCategories.label(category),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.olive),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.5))),
        ],
      ),
    );
  }
}

class _RainyDayCard extends StatelessWidget {
  const _RainyDayCard({required this.option});

  final RainyDayOption option;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sageLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.umbrella_outlined, color: AppColors.charcoal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  option.description,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
