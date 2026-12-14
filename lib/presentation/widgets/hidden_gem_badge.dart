import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Small sage label that marks a destination as a "Hidden Gem".
class HiddenGemBadge extends StatelessWidget {
  const HiddenGemBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.sage,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.diamond_outlined, size: 13, color: AppColors.charcoal),
          SizedBox(width: 4),
          Text(
            'Hidden Gem',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
