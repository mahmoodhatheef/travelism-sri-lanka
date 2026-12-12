import '../../core/constants/travel_options.dart';
import '../../core/utils/dates.dart';
import 'cost_breakdown.dart';

/// One day of a trip itinerary.
class ItineraryDay {
  const ItineraryDay({
    required this.day,
    required this.date,
    required this.title,
    required this.activities,
  });

  final int day;
  final DateTime date;
  final String title;
  final List<String> activities;

  Map<String, dynamic> toJson() => {
        'day': day,
        'date': Dates.toIso(date),
        'title': title,
        'activities': activities,
      };

  factory ItineraryDay.fromJson(Map<String, dynamic> json) => ItineraryDay(
        day: (json['day'] as num?)?.toInt() ?? 1,
        date: Dates.parseIso(json['date'] as String?),
        title: json['title'] as String? ?? '',
        activities: (json['activities'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

/// Sync state of a locally stored record (never sent to Firestore).
class SyncStatus {
  SyncStatus._();

  static const String synced = 'synced';
  static const String pending = 'pending';
}

/// A saved trip that belongs to one user.
///
/// Stored in SQLite (table `trips`) and in Firestore at
/// `users/{userId}/trips/{id}`.
class Trip {
  const Trip({
    required this.id,
    required this.userId,
    required this.title,
    required this.startLocation,
    required this.destinationId,
    required this.startDate,
    required this.endDate,
    required this.travellers,
    required this.budget,
    required this.travelStyle,
    required this.accommodation,
    required this.transportMode,
    required this.status,
    required this.notes,
    required this.estimate,
    required this.itinerary,
    required this.createdAt,
    required this.updatedAt,
    this.expectRain = false,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String userId;
  final String title;
  final String startLocation;
  final String destinationId;
  final DateTime startDate;
  final DateTime endDate;
  final int travellers;
  final double budget;
  final String travelStyle;
  final String accommodation;
  final String transportMode;
  final String status;
  final String notes;
  final CostBreakdown estimate;
  final List<ItineraryDay> itinerary;

  /// The plan was made in "expect rain" (weather-aware) mode.
  final bool expectRain;

  /// Milliseconds since 1970. [updatedAt] decides which copy wins when the
  /// phone and the server disagree (last-write-wins).
  final int createdAt;
  final int updatedAt;

  /// Local only: 'synced' or 'pending'.
  final String syncStatus;

  int get days => Dates.daysBetween(startDate, endDate) + 1;
  bool get isPendingSync => syncStatus == SyncStatus.pending;

  Trip copyWith({
    String? title,
    String? startLocation,
    String? destinationId,
    DateTime? startDate,
    DateTime? endDate,
    int? travellers,
    double? budget,
    String? travelStyle,
    String? accommodation,
    String? transportMode,
    String? status,
    String? notes,
    CostBreakdown? estimate,
    List<ItineraryDay>? itinerary,
    bool? expectRain,
    int? updatedAt,
    String? syncStatus,
  }) {
    return Trip(
      id: id,
      userId: userId,
      title: title ?? this.title,
      startLocation: startLocation ?? this.startLocation,
      destinationId: destinationId ?? this.destinationId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      travellers: travellers ?? this.travellers,
      budget: budget ?? this.budget,
      travelStyle: travelStyle ?? this.travelStyle,
      accommodation: accommodation ?? this.accommodation,
      transportMode: transportMode ?? this.transportMode,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      estimate: estimate ?? this.estimate,
      itinerary: itinerary ?? this.itinerary,
      expectRain: expectRain ?? this.expectRain,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  /// Fields stored in Firestore and in the SQLite `data` column.
  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'startLocation': startLocation,
        'destinationId': destinationId,
        'startDate': Dates.toIso(startDate),
        'endDate': Dates.toIso(endDate),
        'travellers': travellers,
        'budget': budget,
        'travelStyle': travelStyle,
        'accommodation': accommodation,
        'transportMode': transportMode,
        'status': status,
        'notes': notes,
        'estimate': estimate.toJson(),
        'itinerary': itinerary.map((day) => day.toJson()).toList(),
        'expectRain': expectRain,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Trip.fromJson(
    Map<String, dynamic> json, {
    String syncStatus = SyncStatus.synced,
  }) {
    return Trip(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled trip',
      startLocation: json['startLocation'] as String? ?? '',
      destinationId: json['destinationId'] as String? ?? '',
      startDate: Dates.parseIso(json['startDate'] as String?),
      endDate: Dates.parseIso(json['endDate'] as String?),
      travellers: (json['travellers'] as num?)?.toInt() ?? 1,
      budget: (json['budget'] as num?)?.toDouble() ?? 0,
      travelStyle: json['travelStyle'] as String? ?? TravelStyles.balanced,
      accommodation: json['accommodation'] as String? ?? 'mid',
      transportMode:
          json['transportMode'] as String? ?? TransportModes.publicTransport,
      status: json['status'] as String? ?? TripStatuses.planned,
      notes: json['notes'] as String? ?? '',
      estimate: CostBreakdown.fromJson(
        json['estimate'] as Map<String, dynamic>?,
      ),
      itinerary: (json['itinerary'] as List<dynamic>? ?? const [])
          .map((e) => ItineraryDay.fromJson(e as Map<String, dynamic>))
          .toList(),
      expectRain: json['expectRain'] as bool? ?? false,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      syncStatus: syncStatus,
    );
  }
}
