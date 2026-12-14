import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/destination.dart';
import '../../../providers/destination_provider.dart';
import '../../sheets/destination_sheet.dart';
import '../../widgets/destination_image.dart';
import '../../widgets/favourite_button.dart';
import '../../widgets/hidden_gem_badge.dart';
import '../../widgets/state_views.dart';

/// Explore -> "Hidden Gems" tab (unique feature: Affordable Hidden Gems).
/// Lesser-known places with image, location, description, estimated cost,
/// best time to visit, a travel tip and a favourite button.
class HiddenGemsTab extends StatelessWidget {
  const HiddenGemsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DestinationProvider>();
    final gems = provider.hiddenGems;

    return provider.isLoading && gems.isEmpty
        ? const LoadingView()
        : gems.isEmpty
            ? const EmptyState(
                icon: Icons.diamond_outlined,
                title: 'No hidden gems found',
                message: 'The destination guide could not be loaded.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  const Text(
                    'Quieter places away from the usual tourist trail. '
                    'Roads and facilities can be basic, so read the tips '
                    'before you go.',
                    style: TextStyle(color: AppColors.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  for (final gem in gems) _GemCard(destination: gem),
                ],
              );
  }
}

class _GemCard extends StatelessWidget {
  const _GemCard({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final d = destination;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => showDestinationSheet(context, d.id),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 170,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DestinationImage(
                      assetPath: d.image,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    const Positioned(
                        top: 12, left: 12, child: HiddenGemBadge()),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: FavouriteButton(
                        destinationId: d.id,
                        onDarkBackground: true,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('${d.district} District, ${d.province} Province',
                        style: const TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: 8),
                    Text(d.shortDescription,
                        style: const TextStyle(height: 1.4)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _Fact(
                          icon: Icons.payments_outlined,
                          text:
                              'From ${Formatters.lkr(d.costFor('budget').total)}/day',
                        ),
                        _Fact(
                            icon: Icons.calendar_month_outlined,
                            text: d.bestTimeToVisit),
                      ],
                    ),
                    if (d.tips.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.tips_and_updates_outlined,
                              size: 18, color: AppColors.olive),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(d.tips.first,
                                style:
                                    const TextStyle(fontSize: 13, height: 1.4)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.olive),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 12))),
      ],
    );
  }
}
