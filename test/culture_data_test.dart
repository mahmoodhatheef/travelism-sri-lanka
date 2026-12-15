import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/errors/app_exception.dart';
import 'package:travelmate/data/repositories/culture_repository.dart';

void main() {
  final guide = CultureRepository.parse(
    File(CultureRepository.assetPath).readAsStringSync(),
  );

  test('phrases include Sinhala and Tamil with pronunciation', () {
    expect(guide.phrases.length, greaterThanOrEqualTo(10));
    for (final phrase in guide.phrases) {
      expect(phrase.english, isNotEmpty);
      expect(phrase.sinhala, isNotEmpty);
      expect(phrase.sinhalaRoman, isNotEmpty);
      expect(phrase.tamil, isNotEmpty);
      expect(phrase.tamilRoman, isNotEmpty);
    }
  });

  test('every guide section has content', () {
    expect(guide.customs, isNotEmpty);
    expect(guide.food, isNotEmpty);
    expect(guide.worship, isNotEmpty);
    expect(guide.responsible, isNotEmpty);
    expect(guide.advice, isNotEmpty);
    expect(guide.emergency, isNotEmpty);
    expect(guide.rainyTips, isNotEmpty);
  });

  test('invalid data becomes a friendly AppException', () {
    expect(
        () => CultureRepository.parse('{oops'), throwsA(isA<AppException>()));
  });
}
