/// A place a trip can start from (used by the Smart Trip Planner and as
/// the "home city" in the profile).
class StartLocation {
  const StartLocation(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;
}

/// Major Sri Lankan cities and the international airport.
/// Coordinates are approximate city centres.
class StartLocations {
  StartLocations._();

  static const List<StartLocation> all = [
    StartLocation('Colombo', 6.9271, 79.8612),
    StartLocation('Bandaranaike Airport (Katunayake)', 7.1808, 79.8841),
    StartLocation('Negombo', 7.2083, 79.8358),
    StartLocation('Kandy', 7.2906, 80.6337),
    StartLocation('Galle', 6.0535, 80.2210),
    StartLocation('Matara', 5.9549, 80.5550),
    StartLocation('Kurunegala', 7.4863, 80.3647),
    StartLocation('Puttalam', 8.0362, 79.8283),
    StartLocation('Anuradhapura', 8.3114, 80.4037),
    StartLocation('Jaffna', 9.6615, 80.0255),
    StartLocation('Trincomalee', 8.5874, 81.2152),
    StartLocation('Batticaloa', 7.7310, 81.6747),
    StartLocation('Badulla', 6.9934, 81.0550),
    StartLocation('Ratnapura', 6.6828, 80.3992),
  ];

  static StartLocation byName(String name) => all.firstWhere(
        (location) => location.name == name,
        orElse: () => all.first,
      );
}
