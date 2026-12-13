import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../data/models/destination.dart';
import '../data/repositories/destination_repository.dart';

/// State for browsing destinations: the full list, search text and the
/// selected category. Home, Explore and Details all read from here.
class DestinationProvider extends ChangeNotifier {
  DestinationProvider(this._repository);

  final DestinationRepository _repository;

  List<Destination> _all = const [];
  bool _isLoading = false;
  String? _errorMessage;
  String _query = '';
  String _category = DestinationCategories.all;

  List<Destination> get all => _all;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get query => _query;
  String get category => _category;

  List<Destination> get featured => _all.where((d) => d.isFeatured).toList();
  List<Destination> get popular => _all.where((d) => !d.isHiddenGem).toList();
  List<Destination> get hiddenGems => _all.where((d) => d.isHiddenGem).toList();

  /// The list shown on the Explore screen after search + category filter.
  List<Destination> get filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((d) {
      final bool matchesCategory;
      if (_category == DestinationCategories.all) {
        matchesCategory = true;
      } else if (_category == DestinationCategories.hiddenGems) {
        matchesCategory = d.isHiddenGem;
      } else {
        matchesCategory = d.category == _category;
      }
      final matchesQuery = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.district.toLowerCase().contains(q) ||
          d.province.toLowerCase().contains(q) ||
          DestinationCategories.label(d.category).toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Destination? byId(String id) {
    for (final destination in _all) {
      if (destination.id == id) return destination;
    }
    return null;
  }

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _all = await _repository.loadDestinations();
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (value == _category) return;
    _category = value;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _category = DestinationCategories.all;
    notifyListeners();
  }
}
