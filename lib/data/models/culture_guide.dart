// Data for the Local Culture Guide (assets/data/culture_guide.json).

class TravelPhrase {
  const TravelPhrase({
    required this.english,
    required this.sinhala,
    required this.sinhalaRoman,
    required this.tamil,
    required this.tamilRoman,
  });

  final String english;
  final String sinhala;
  final String sinhalaRoman;
  final String tamil;
  final String tamilRoman;

  factory TravelPhrase.fromJson(Map<String, dynamic> json) => TravelPhrase(
        english: json['english'] as String? ?? '',
        sinhala: json['sinhala'] as String? ?? '',
        sinhalaRoman: json['sinhalaRoman'] as String? ?? '',
        tamil: json['tamil'] as String? ?? '',
        tamilRoman: json['tamilRoman'] as String? ?? '',
      );
}

/// A titled piece of guidance with an icon name (see GuideIcons).
class GuideItem {
  const GuideItem(
      {required this.title, required this.text, required this.icon});

  final String title;
  final String text;
  final String icon;

  factory GuideItem.fromJson(Map<String, dynamic> json) => GuideItem(
        title: json['title'] as String? ?? '',
        text: json['text'] as String? ?? '',
        icon: json['icon'] as String? ?? 'info',
      );
}

class EmergencyContact {
  const EmergencyContact({required this.name, required this.number});

  final String name;
  final String number;

  factory EmergencyContact.fromJson(Map<String, dynamic> json) =>
      EmergencyContact(
        name: json['name'] as String? ?? '',
        number: json['number'] as String? ?? '',
      );
}

class CultureGuide {
  const CultureGuide({
    required this.phrases,
    required this.customs,
    required this.food,
    required this.worship,
    required this.responsible,
    required this.advice,
    required this.emergency,
    required this.rainyTips,
  });

  final List<TravelPhrase> phrases;
  final List<GuideItem> customs;
  final List<GuideItem> food;
  final List<GuideItem> worship;
  final List<GuideItem> responsible;
  final List<GuideItem> advice;
  final List<EmergencyContact> emergency;
  final List<String> rainyTips;

  factory CultureGuide.fromJson(Map<String, dynamic> json) {
    List<GuideItem> items(String key) => (json[key] as List<dynamic>? ?? [])
        .map((e) => GuideItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return CultureGuide(
      phrases: (json['phrases'] as List<dynamic>? ?? [])
          .map((e) => TravelPhrase.fromJson(e as Map<String, dynamic>))
          .toList(),
      customs: items('customs'),
      food: items('food'),
      worship: items('worship'),
      responsible: items('responsible'),
      advice: items('advice'),
      emergency: (json['emergency'] as List<dynamic>? ?? [])
          .map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>))
          .toList(),
      rainyTips: (json['rainyTips'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
