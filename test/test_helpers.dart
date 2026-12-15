import 'dart:io';

import 'package:travelmate/core/constants/travel_options.dart';
import 'package:travelmate/data/models/cost_breakdown.dart';
import 'package:travelmate/data/models/destination.dart';
import 'package:travelmate/data/models/trip.dart';
import 'package:travelmate/data/repositories/destination_repository.dart';

/// Reads the real bundled destination guide (tests run from the project
/// folder, so the asset path works with dart:io).
List<Destination> loadTestDestinations() => DestinationRepository.parse(
      File(DestinationRepository.assetPath).readAsStringSync(),
    );

Destination destinationById(String id) =>
    loadTestDestinations().firstWhere((d) => d.id == id);

/// A simple trip used by several tests.
Trip sampleTrip({double budget = 100000}) => Trip(
      id: 'trip-1',
      userId: 'user-1',
      title: 'Ella weekend',
      startLocation: 'Colombo',
      destinationId: 'ella',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      travellers: 2,
      budget: budget,
      travelStyle: TravelStyles.balanced,
      accommodation: 'mid',
      transportMode: TransportModes.publicTransport,
      status: TripStatuses.planned,
      notes: '',
      estimate: const CostBreakdown(
        transport: 10000,
        accommodation: 30000,
        food: 15000,
        activities: 10000,
        other: 5000,
      ),
      itinerary: [
        ItineraryDay(
          day: 1,
          date: DateTime(2026, 12, 20),
          title: 'Travel to Ella',
          activities: const ['Train from Colombo'],
        ),
      ],
      createdAt: 1000,
      updatedAt: 2000,
    );
