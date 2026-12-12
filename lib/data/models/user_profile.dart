import '../../core/constants/travel_options.dart';
import 'trip.dart';

/// The user's profile and travel preferences.
/// Stored in SQLite (table `profiles`) and Firestore at `users/{userId}`.
class UserProfile {
  const UserProfile({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.homeCity,
    required this.travelStyle,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String userId;
  final String displayName;
  final String email;

  /// Default starting city for the trip planner.
  final String homeCity;

  /// Default travel style for the trip planner.
  final String travelStyle;
  final int updatedAt;
  final String syncStatus;

  factory UserProfile.initial({
    required String userId,
    required String displayName,
    required String email,
  }) =>
      UserProfile(
        userId: userId,
        displayName: displayName,
        email: email,
        homeCity: 'Colombo',
        travelStyle: TravelStyles.balanced,
        // A very old timestamp: if the server already has a real profile
        // (e.g. from another phone), the server copy wins.
        updatedAt: placeholderUpdatedAt,
      );

  /// `updatedAt` of a default profile the user has never edited.
  static const int placeholderUpdatedAt = 1;

  UserProfile copyWith({
    String? displayName,
    String? homeCity,
    String? travelStyle,
    int? updatedAt,
    String? syncStatus,
  }) =>
      UserProfile(
        userId: userId,
        displayName: displayName ?? this.displayName,
        email: email,
        homeCity: homeCity ?? this.homeCity,
        travelStyle: travelStyle ?? this.travelStyle,
        updatedAt: updatedAt ?? this.updatedAt,
        syncStatus: syncStatus ?? this.syncStatus,
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'displayName': displayName,
        'email': email,
        'homeCity': homeCity,
        'travelStyle': travelStyle,
        'updatedAt': updatedAt,
      };

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    String syncStatus = SyncStatus.synced,
  }) =>
      UserProfile(
        userId: json['userId'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        email: json['email'] as String? ?? '',
        homeCity: json['homeCity'] as String? ?? 'Colombo',
        travelStyle: json['travelStyle'] as String? ?? TravelStyles.balanced,
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
        syncStatus: syncStatus,
      );
}
