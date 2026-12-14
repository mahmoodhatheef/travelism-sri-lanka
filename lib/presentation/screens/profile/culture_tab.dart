import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/culture_guide.dart';
import '../../../providers/culture_provider.dart';
import '../../widgets/culture_widgets.dart';
import '../../widgets/state_views.dart';

/// Profile -> "Culture" tab: LOCAL CULTURE GUIDE.
///
/// Expandable sections: Sinhala & Tamil phrases, customs and etiquette,
/// traditional food, places of worship, responsible tourism, travel advice
/// and emergency numbers. Bundled with the app, so it works offline.
class CultureTab extends StatelessWidget {
  const CultureTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CultureProvider>();
    final guide = provider.guide;

    if (guide == null) {
      return provider.errorMessage != null
          ? ErrorState(message: provider.errorMessage!, onRetry: provider.load)
          : const LoadingView(message: 'Loading the guide...');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const Text(
          'Learn a few words and local customs before you travel. '
          'Everything here works without internet.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 12),
        _Section(
          icon: Icons.translate,
          title: 'Sinhala & Tamil phrases',
          initiallyExpanded: true,
          children: [for (final p in guide.phrases) PhraseCard(phrase: p)],
        ),
        _ItemsSection(
          icon: Icons.checkroom,
          title: 'Customs & etiquette',
          items: guide.customs,
        ),
        _ItemsSection(
          icon: Icons.rice_bowl_outlined,
          title: 'Traditional food',
          items: guide.food,
        ),
        _ItemsSection(
          icon: Icons.temple_buddhist,
          title: 'Places of worship',
          items: guide.worship,
        ),
        _ItemsSection(
          icon: Icons.eco_outlined,
          title: 'Responsible tourism',
          items: guide.responsible,
        ),
        _ItemsSection(
          icon: Icons.tips_and_updates_outlined,
          title: 'Important travel advice',
          items: guide.advice,
        ),
        const SizedBox(height: 8),
        EmergencyNumbersCard(contacts: guide.emergency),
      ],
    );
  }
}

class _ItemsSection extends StatelessWidget {
  const _ItemsSection({
    required this.icon,
    required this.title,
    required this.items,
  });

  final IconData icon;
  final String title;
  final List<GuideItem> items;

  @override
  Widget build(BuildContext context) {
    return _Section(
      icon: icon,
      title: title,
      children: [for (final item in items) GuideItemCard(item: item)],
    );
  }
}

/// Expandable card used for each guide section.
class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Icon(icon, color: AppColors.olive),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        shape: const RoundedRectangleBorder(),
        collapsedShape: const RoundedRectangleBorder(),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        children: children,
      ),
    );
  }
}
