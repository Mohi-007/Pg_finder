import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/pg_model.dart';
import '../models/user_model.dart';
import '../services/pg_service.dart';
import '../utils/match_score.dart';

class PgProvider with ChangeNotifier {
  final PgService _service = PgService();
  List<PgModel> _pgs = [];
  List<PgModel> _nearby = [];
  PgModel? _selected;
  bool _loading = false;
  String? _error;

  String _searchQuery = '';
  String? _filterGender;
  bool? _filterAc;
  String? _filterFood;
  String? _filterSharing;
  double? _filterRentMax;
  bool _sortByMatch = true;

  List<PgModel> get pgs => _filtered;
  List<PgModel> get allUnfilteredPgs => _pgs;
  List<PgModel> get nearby => _nearby;
  PgModel? get selected => _selected;
  bool get isLoading => _loading;
  String? get error => _error;

  String get searchQuery => _searchQuery;
  String? get filterGender => _filterGender;
  bool? get filterAc => _filterAc;
  String? get filterFood => _filterFood;
  String? get filterSharing => _filterSharing;
  double? get filterRentMax => _filterRentMax;
  bool get sortByMatch => _sortByMatch;
  bool get hasActiveFilters =>
      _filterGender != null ||
      _filterAc != null ||
      _filterFood != null ||
      _filterSharing != null ||
      _filterRentMax != null;

  List<PgModel> get _filtered {
    var list = List<PgModel>.from(_pgs);
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.address.toLowerCase().contains(q) ||
              p.genderCategory.toLowerCase().contains(q))
          .toList();
    }
    if (_filterGender != null) {
      list = list.where((p) => p.genderCategory == _filterGender).toList();
    }
    if (_filterAc != null) {
      list = list.where((p) => _filterAc! ? p.hasAc : p.hasNonAc).toList();
    }
    if (_filterFood != null) {
      list = list
          .where((p) =>
              p.foodPreference == _filterFood || p.foodPreference == 'Both')
          .toList();
    }
    if (_filterSharing != null) {
      list =
          list.where((p) => p.sharingTypes.contains(_filterSharing)).toList();
    }
    if (_filterRentMax != null) {
      list = list.where((p) => p.rentMin <= _filterRentMax!).toList();
    }
    if (_sortByMatch) {
      list.sort((a, b) => (b.matchScore ?? 0).compareTo(a.matchScore ?? 0));
    }
    return list;
  }

  Future<void> loadAll({UserModel? user}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _pgs = await _service.getAllVisiblePgs();
      if (user != null) {
        _pgs = MatchScoreCalculator.rankByMatchScore(_pgs, user);
      }
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadNearby(
    double lat,
    double lng, {
    double radiusKm = 15,
    UserModel? user,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _nearby = await _service.getNearbyPgs(
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
      );
      if (user != null) {
        _nearby = _nearby
            .map((p) => p.copyWith(
                  matchScore: MatchScoreCalculator.calculate(p, user),
                ))
            .toList();
      }
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
    }
  }

  Future<LatLng?> searchLocation(String query) =>
      _service.resolveLocationQuery(query);

  Future<String> getAddressLabel(double lat, double lng) =>
      _service.resolveAddressLabel(lat, lng);

  Future<void> loadById(String id, {UserModel? user}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      var pg = await _service.getPgById(id);
      if (pg != null && user != null) {
        pg = pg.copyWith(matchScore: MatchScoreCalculator.calculate(pg, user));
      }
      _selected = pg;
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
    }
  }

  Future<List<PgModel>> loadOwnerPgs(String uid) async {
    return _service.getOwnerPgs(uid);
  }

  Future<String?> createPg(PgModel pg, List<File> images) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final id = await _service.createPg(pg, images);
      await loadAll();
      return id;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updatePg(PgModel pg, {List<File>? images}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updatePg(pg, newImages: images);
      await loadAll();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePg(String id) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.deletePg(id);
      await loadAll();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  void applyMatchScores(UserModel user) {
    _pgs = MatchScoreCalculator.rankByMatchScore(_pgs, user);
    _nearby = _nearby
        .map((p) => p.copyWith(
              matchScore: MatchScoreCalculator.calculate(p, user),
            ))
        .toList();
    notifyListeners();
  }

  void setSortByMatch(bool value) {
    _sortByMatch = value;
    notifyListeners();
  }

  void setSearch(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setFilters({
    String? gender,
    bool? ac,
    String? food,
    String? sharing,
    double? rentMax,
  }) {
    _filterGender = gender;
    _filterAc = ac;
    _filterFood = food;
    _filterSharing = sharing;
    _filterRentMax = rentMax;
    notifyListeners();
  }

  void clearFilters() {
    _filterGender = null;
    _filterAc = null;
    _filterFood = null;
    _filterSharing = null;
    _filterRentMax = null;
    _searchQuery = '';
    notifyListeners();
  }
}
