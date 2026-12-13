import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../data/models/culture_guide.dart';
import '../data/repositories/culture_repository.dart';

/// Holds the Local Culture Guide (phrases, customs, food, advice...).
class CultureProvider extends ChangeNotifier {
  CultureProvider(this._repository);

  final CultureRepository _repository;

  CultureGuide? _guide;
  bool _isLoading = false;
  String? _errorMessage;

  CultureGuide? get guide => _guide;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _guide = await _repository.load();
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
