import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/destination.dart';
import 'destination_image.dart';
import 'favourite_button.dart';
import 'hidden_gem_badge.dart';

/// CUSTOM COMPONENT: photo card for a destination.
///
/// Used in Home (horizontal lists) and Explore (grid). Pass [width] and
/// [height] for horizontal lists; leave them null inside a grid so the card
/// fills the grid cell.
class DestinationCard extends StatelessWidget {
  const DestinationCard({
    super.key,
    required this.destination,
    required this.onTap,
    this.width,
    this.height,
    this.showFavourite = false,
  });

  final Destination destination;
  final VoidCallback onTap;
  final double? width;
  final double? height;

  /// Shows a heart button in the top-right corner.
  final bool showFavourite;

  static const double _radius = 24;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_radius);

    return Semantics(
      button: true,
      label: '${destination.name}, ${destination.district}',
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppTheme.softShadow,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DestinationImage(
                assetPath: destination.image, borderRadius: radius),
            // Dark gradient at the bottom so white text is always readable.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.45, 1],
                  colors: [Colors.transparent, Color(0xB3000000)],
                ),
              ),
            ),
            if (destination.isHiddenGem)
              const Positioned(top: 12, left: 12, child: HiddenGemBadge()),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    destination.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined,
                          size: 14, color: AppColors.sage),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          destination.district,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Transparent ink layer on top so the whole card shows a ripple.
            Material(
              color: Colors.transparent,
              child: InkWell(borderRadius: radius, onTap: onTap),
            ),
            if (showFavourite)
              Positioned(
                top: 4,
                right: 4,
                child: FavouriteButton(
                  destinationId: destination.id,
                  onDarkBackground: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
