import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Shows a destination photo from the app's assets.
///
/// If the photo file has not been added yet (or fails to load), it shows a
/// clean sage-to-olive gradient with a landscape icon instead of crashing
/// or showing a broken image.
class DestinationImage extends StatelessWidget {
  const DestinationImage({
    super.key,
    required this.assetPath,
    this.borderRadius = BorderRadius.zero,
  });

  final String assetPath;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: assetPath.isEmpty
          ? const _ImageFallback()
          : Image.asset(
              assetPath,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) =>
                  const _ImageFallback(),
            ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.sage, AppColors.olive],
        ),
      ),
      child: const Center(
        child: Icon(Icons.landscape_outlined, size: 48, color: Colors.white70),
      ),
    );
  }
}
