import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/constants/app_constants.dart';
import 'package:travelmate/core/errors/app_exception.dart';
import 'package:travelmate/data/models/destination.dart';
import 'package:travelmate/data/repositories/destination_repository.dart';
import 'package:travelmate/providers/destination_provider.dart';

/// Repository that returns the real bundled JSON without needing Flutter's
/// asset system, so the provider can be tested quickly.
class _FileRepository extends DestinationRepository {
  @override
  Future<List<Destination>> loadDestinations() async {
    final raw = File(DestinationRepository.assetPath).readAsStringSync();
    return DestinationRepository.parse(raw);
  }
}

void main() {
  late List<Destination> destinations;

  setUpAll(() {
    final raw = File(DestinationRepository.assetPath).readAsStringSync();
    destinations = DestinationRepository.parse(raw);
  });

  test('bundled guide contains popular places and hidden gems', () {
    expect(destinations.length, greaterThanOrEqualTo(10));
    expect(destinations.where((d) => d.isHiddenGem), isNotEmpty);
    expect(destinations.where((d) => !d.isHiddenGem), isNotEmpty);
  });

  test('every destination has unique id, three cost tiers and rainy-day ideas',
      () {
    final ids = destinations.map((d) => d.id).toSet();
    expect(ids.length, destinations.length);
    for (final d in destinations) {
      for (final tier in Destination.tiers) {
        expect(d.dailyCosts.containsKey(tier), isTrue, reason: '${d.id} $tier');
        expect(d.costFor(tier).total, greaterThan(0));
      }
      expect(d.costFor('luxury').total, greaterThan(d.costFor('budget').total));
      expect(d.rainyDayAlternatives, isNotEmpty, reason: d.id);
    }
  });

  test('CostTier.total adds all four parts', () {
    const tier =
        CostTier(stay: 1000, food: 500, transport: 300, activities: 200);
    expect(tier.total, 2000);
  });

  test('invalid JSON becomes a friendly AppException', () {
    expect(() => DestinationRepository.parse('not json'),
        throwsA(isA<AppException>()));
  });

  test('provider filters by search text and hidden-gem category', () async {
    final provider = DestinationProvider(_FileRepository());
    await provider.load();

    provider.setQuery('ella');
    expect(provider.filtered.map((d) => d.id), contains('ella'));

    provider.clearFilters();
    provider.setCategory(DestinationCategories.hiddenGems);
    expect(provider.filtered.every((d) => d.isHiddenGem), isTrue);

    provider.setQuery('no-such-place');
    expect(provider.filtered, isEmpty);
  });
}
