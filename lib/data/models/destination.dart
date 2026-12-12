// Data models for destinations.
//
// A "model" is a plain Dart class that describes the shape of our data.
// `fromJson` converts a JSON map (from the asset file or Firestore) into a
// Dart object; `toJson` does the opposite.

/// Estimated cost for ONE day, per traveller, in LKR.
class CostTier {
  const CostTier({
    required this.stay,
    required this.food,
    required this.transport,
    required this.activities,
  });

  final int stay;
  final int food;
  final int transport;
  final int activities;

  int get total => stay + food + transport + activities;

  factory CostTier.fromJson(Map<String, dynamic> json) {
    return CostTier(
      stay: _toInt(json['stay']),
      food: _toInt(json['food']),
      transport: _toInt(json['transport']),
      activities: _toInt(json['activities']),
    );
  }

  Map<String, dynamic> toJson() => {
        'stay': stay,
        'food': food,
        'transport': transport,
        'activities': activities,
      };

  static int _toInt(Object? value) => value is num ? value.toInt() : 0;
}

/// An indoor or weather-safe option for a destination (Rainy Day feature).
///
/// [type] is one of: museum, cultural, indoor, food, wellness, tip.
class RainyDayOption {
  const RainyDayOption({
    required this.title,
    required this.description,
    this.type = 'indoor',
  });

  final String title;
  final String description;
  final String type;

  factory RainyDayOption.fromJson(Map<String, dynamic> json) {
    return RainyDayOption(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      type: json['type'] as String? ?? 'indoor',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'type': type,
      };
}

class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.district,
    required this.province,
    required this.category,
    required this.isHiddenGem,
    required this.isFeatured,
    required this.shortDescription,
    required this.description,
    required this.bestTimeToVisit,
    required this.idealDays,
    required this.latitude,
    required this.longitude,
    required this.image,
    required this.imageCredit,
    required this.dailyCosts,
    required this.tips,
    required this.nearby,
    required this.rainyDayAlternatives,
  });

  /// Budget levels used by the cost table and (later) the trip planner.
  static const List<String> tiers = ['budget', 'mid', 'luxury'];

  final String id;
  final String name;
  final String district;
  final String province;
  final String category;
  final bool isHiddenGem;
  final bool isFeatured;
  final String shortDescription;
  final String description;
  final String bestTimeToVisit;
  final int idealDays;
  final double latitude;
  final double longitude;
  final String image;
  final String imageCredit;
  final Map<String, CostTier> dailyCosts;
  final List<String> tips;
  final List<String> nearby;
  final List<RainyDayOption> rainyDayAlternatives;

  /// Copy with a photo credit filled in (from credits.json).
  Destination withImageCredit(String credit) => Destination(
        id: id,
        name: name,
        district: district,
        province: province,
        category: category,
        isHiddenGem: isHiddenGem,
        isFeatured: isFeatured,
        shortDescription: shortDescription,
        description: description,
        bestTimeToVisit: bestTimeToVisit,
        idealDays: idealDays,
        latitude: latitude,
        longitude: longitude,
        image: image,
        imageCredit: credit,
        dailyCosts: dailyCosts,
        tips: tips,
        nearby: nearby,
        rainyDayAlternatives: rainyDayAlternatives,
      );

  /// Returns the cost for a tier, falling back to "budget" if missing.
  CostTier costFor(String tier) =>
      dailyCosts[tier] ??
      dailyCosts['budget'] ??
      const CostTier(stay: 0, food: 0, transport: 0, activities: 0);

  factory Destination.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      throw const FormatException('Every destination needs an id and a name');
    }

    final costsJson = json['dailyCosts'] as Map<String, dynamic>? ?? {};

    return Destination(
      id: id,
      name: name,
      district: json['district'] as String? ?? '',
      province: json['province'] as String? ?? '',
      category: json['category'] as String? ?? 'nature',
      isHiddenGem: json['isHiddenGem'] as bool? ?? false,
      isFeatured: json['isFeatured'] as bool? ?? false,
      shortDescription: json['shortDescription'] as String? ?? '',
      description: json['description'] as String? ?? '',
      bestTimeToVisit: json['bestTimeToVisit'] as String? ?? '',
      idealDays: (json['idealDays'] as num?)?.toInt() ?? 1,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      image: json['image'] as String? ?? '',
      imageCredit: json['imageCredit'] as String? ?? '',
      dailyCosts: costsJson.map(
        (tier, value) =>
            MapEntry(tier, CostTier.fromJson(value as Map<String, dynamic>)),
      ),
      tips: _stringList(json['tips']),
      nearby: _stringList(json['nearby']),
      rainyDayAlternatives:
          (json['rainyDayAlternatives'] as List<dynamic>? ?? const [])
              .map((e) => RainyDayOption.fromJson(e as Map<String, dynamic>))
              .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'district': district,
        'province': province,
        'category': category,
        'isHiddenGem': isHiddenGem,
        'isFeatured': isFeatured,
        'shortDescription': shortDescription,
        'description': description,
        'bestTimeToVisit': bestTimeToVisit,
        'idealDays': idealDays,
        'latitude': latitude,
        'longitude': longitude,
        'image': image,
        'imageCredit': imageCredit,
        'dailyCosts': dailyCosts.map((k, v) => MapEntry(k, v.toJson())),
        'tips': tips,
        'nearby': nearby,
        'rainyDayAlternatives':
            rainyDayAlternatives.map((e) => e.toJson()).toList(),
      };

  static List<String> _stringList(Object? value) =>
      (value as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
}
