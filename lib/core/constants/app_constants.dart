import 'package:flutter/material.dart';

/// App-wide text constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Travelism';
  static const String country = 'Sri Lanka';
  static const String tagline = 'Your Budget. Your Journey. Your Sri Lanka.';

  /// One-line description of the main unique feature.
  static const String uniqueFeature =
      'Smart Budget-Based & Weather-Aware Sri Lanka Trip Planner';

  /// Shown wherever we display cost figures, so users never mistake our
  /// curated estimates for live prices.
  static const String costDisclaimer =
      'Approximate daily cost per traveller in LKR, from Travelism\'s '
      'curated 2026 guide figures. These are planning estimates, not live prices.';
}

/// Destination categories used for filtering on the Explore screen.
///
/// The keys (e.g. 'hill_country') match the "category" field in
/// assets/data/destinations.json.
class DestinationCategories {
  DestinationCategories._();

  static const String all = 'all';
  static const String hiddenGems = 'hidden_gems';

  /// Order here = order of the filter chips on screen.
  static const List<String> filterKeys = [
    all,
    'beach',
    'hill_country',
    'cultural',
    'wildlife',
    'nature',
    hiddenGems,
  ];

  static String label(String key) {
    switch (key) {
      case all:
        return 'All';
      case 'beach':
        return 'Beaches';
      case 'hill_country':
        return 'Hill Country';
      case 'cultural':
        return 'Cultural';
      case 'wildlife':
        return 'Wildlife';
      case 'nature':
        return 'Nature';
      case hiddenGems:
        return 'Hidden Gems';
      default:
        return key;
    }
  }

  static IconData icon(String key) {
    switch (key) {
      case 'beach':
        return Icons.beach_access_outlined;
      case 'hill_country':
        return Icons.terrain_outlined;
      case 'cultural':
        return Icons.account_balance_outlined;
      case 'wildlife':
        return Icons.pets_outlined;
      case 'nature':
        return Icons.forest_outlined;
      case hiddenGems:
        return Icons.diamond_outlined;
      default:
        return Icons.grid_view_rounded;
    }
  }
}
