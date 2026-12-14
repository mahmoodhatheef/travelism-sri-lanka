import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// One tab in [TravelNavBar].
class TravelNavItem {
  const TravelNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// CUSTOM COMPONENT: Travelism's bottom navigation bar.
///
/// Design (based on the reference image):
/// - dark charcoal bar with rounded top corners,
/// - the active tab grows into a sage-green "pill" showing icon + label,
/// - inactive tabs show only a grey icon,
/// - the centre tab (Plan) is a raised round sage button.
class TravelNavBar extends StatelessWidget {
  const TravelNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.centerIndex = 2,
  });

  final List<TravelNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Index of the highlighted centre action (Plan).
  final int centerIndex;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Material(
      color: AppColors.charcoal,
      elevation: 12,
      shadowColor: Colors.black54,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + bottomInset),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              if (i == centerIndex)
                Expanded(
                  child: _CenterNavButton(
                    item: items[i],
                    isActive: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                )
              else
                Expanded(
                  // The active tab takes twice the width to fit its label.
                  flex: i == currentIndex ? 2 : 1,
                  child: _NavButton(
                    item: items[i],
                    isActive: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  final TravelNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.sage : AppColors.navInactive;

    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.sage.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(isActive ? item.activeIcon : item.icon,
                  color: color, size: 23),
              if (isActive) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterNavButton extends StatelessWidget {
  const _CenterNavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  final TravelNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      // heightFactor: 1 = only as tall as the button. Without it, Center
      // grows to the full screen height inside the bottom bar.
      heightFactor: 1,
      child: Tooltip(
        message: item.label,
        child: Semantics(
          button: true,
          selected: isActive,
          label: item.label,
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.sage,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive ? AppColors.white : AppColors.sage,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.sage.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                isActive ? item.activeIcon : item.icon,
                color: AppColors.charcoal,
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
