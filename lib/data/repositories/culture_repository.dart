import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/errors/app_exception.dart';
import '../models/culture_guide.dart';

/// Loads the Local Culture Guide bundled with the app (always offline).
class CultureRepository {
  CultureRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/data/culture_guide.json';

  final AssetBundle _bundle;

  Future<CultureGuide> load() async {
    String raw;
    try {
      raw = await _bundle.loadString(assetPath);
    } catch (_) {
      throw const AppException('Could not open the culture guide.');
    }
    return parse(raw);
  }

  static CultureGuide parse(String raw) {
    try {
      return CultureGuide.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      throw const AppException('The culture guide data is invalid.');
    } on TypeError {
      throw const AppException('The culture guide has an unexpected format.');
    }
  }
}
