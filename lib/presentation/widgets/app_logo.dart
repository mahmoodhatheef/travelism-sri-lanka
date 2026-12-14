import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Travelism brand mark: a rounded sage tile with a compass-globe icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.travel_explore,
        size: size * 0.55,
        color: AppColors.charcoal,
      ),
    );
  }
}
