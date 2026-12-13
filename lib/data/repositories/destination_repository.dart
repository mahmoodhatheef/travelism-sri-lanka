import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/errors/app_exception.dart';
import '../models/destination.dart';

/// Loads the curated destination guide bundled with the app.
///
/// The guide is part of the app's assets, so Explore, Destination Details,
/// Hidden Gems and the Rainy Day Planner all work offline. User data
/// (trips, expenses, favourites, profile) is what goes to Firestore.
class DestinationRepository {
  DestinationRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/data/destinations.json';

  /// Optional file written by tools/download_destination_images.ps1 with
  /// the photographer and licence of each photo: {"ella": "Name, CC BY-SA"}.
  static const String creditsPath = 'assets/images/destinations/credits.json';

  final AssetBundle _bundle;

  Future<List<Destination>> loadDestinations() async {
    String raw;
    try {
      raw = await _bundle.loadString(assetPath);
    } catch (_) {
      throw const AppException('Could not open the destination guide.');
    }
    final destinations = parse(raw);
    final credits = await _loadCredits();
    if (credits.isEmpty) return destinations;
    return destinations
        .map((d) => d.imageCredit.isEmpty && credits[d.id] != null
            ? d.withImageCredit(credits[d.id]!)
            : d)
        .toList();
  }

  Future<Map<String, String>> _loadCredits() async {
    try {
      final raw = await _bundle.loadString(creditsPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (_) {
      return const {}; // no credits file yet - photos not downloaded
    }
  }

  /// Converts the JSON text into a list of [Destination] objects.
  /// Kept separate (and static) so it can be unit-tested easily.
  static List<Destination> parse(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['destinations'] as List<dynamic>;
      return list
          .map((item) => Destination.fromJson(item as Map<String, dynamic>))
          .toList();
    } on FormatException catch (e) {
      throw AppException('The destination guide is invalid: ${e.message}');
    } on TypeError {
      throw const AppException(
          'The destination guide has an unexpected format.');
    }
  }
}
