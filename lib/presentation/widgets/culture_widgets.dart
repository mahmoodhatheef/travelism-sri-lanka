import 'package:flutter/material.dart';

import '../../core/constants/guide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/culture_guide.dart';

/// Reusable widgets for the Local Culture & Offline Travel Guide
/// (shown in Profile tabs and on Home).

/// One phrase in English with Sinhala and Tamil (script + pronunciation).
class PhraseCard extends StatelessWidget {
  const PhraseCard({super.key, required this.phrase});

  final TravelPhrase phrase;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(phrase.english,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _PhraseLine(
            language: 'Sinhala',
            script: phrase.sinhala,
            roman: phrase.sinhalaRoman,
          ),
          const SizedBox(height: 8),
          _PhraseLine(
            language: 'Tamil',
            script: phrase.tamil,
            roman: phrase.tamilRoman,
          ),
        ],
      ),
    );
  }
}

class _PhraseLine extends StatelessWidget {
  const _PhraseLine({
    required this.language,
    required this.script,
    required this.roman,
  });

  final String language;
  final String script;
  final String roman;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 62,
          padding: const EdgeInsets.symmetric(vertical: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.sageLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(language,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sinhala/Tamil letters fall back to the phone's built-in fonts.
              Text(script, style: const TextStyle(fontSize: 16)),
              Text(roman,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Card with an icon, title and text (customs, food, advice...).
class GuideItemCard extends StatelessWidget {
  const GuideItemCard({super.key, required this.item});

  final GuideItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.sageLight,
              shape: BoxShape.circle,
            ),
            child: Icon(GuideIcons.byName(item.icon),
                color: AppColors.charcoal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(item.text,
                    style: const TextStyle(fontSize: 13, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Emergency phone numbers (shown in the Culture Guide and Offline Guide).
class EmergencyNumbersCard extends StatelessWidget {
  const EmergencyNumbersCard({super.key, required this.contacts});

  final List<EmergencyContact> contacts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.local_hospital_outlined, color: AppColors.sage),
              SizedBox(width: 8),
              Text('Emergency numbers',
                  style: TextStyle(
                      color: AppColors.white, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          for (final contact in contacts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(contact.name,
                        style: const TextStyle(color: Colors.white70)),
                  ),
                  Text(contact.number,
                      style: const TextStyle(
                          color: AppColors.sage,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            'Dial from any phone in Sri Lanka. Confirm numbers locally, as '
            'services can change.',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
