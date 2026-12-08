import 'package:flutter/foundation.dart';
import '../models/pg_model.dart';
import '../services/favourite_service.dart';

class FavouriteProvider with ChangeNotifier {
  final FavouriteService _service = FavouriteService();
  List<String> _ids = [];
  List<PgModel> _pgs = [];
  bool _loading = false;
  String? _error;
  final Set<String> _compareIds = {};

  List<String> get ids => _ids;
  List<PgModel> get favourites => _pgs;
  bool get isLoading => _loading;
  String? get error => _error;
  Set<String> get compareIds => _compareIds;
  int get compareCount => _compareIds.length;

  Future<void> load(String userId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _ids = await _service.getFavouriteIds(userId);
      _pgs = await _service.getFavouritePgs(userId);
      _loading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _loading = false;
      notifyListeners();
    }
  }

  bool isFav(String pgId) => _ids.contains(pgId);

  Future<void> toggle(String userId, String pgId) async {
    try {
      if (isFav(pgId)) {
        await _service.removeFavourite(userId, pgId);
        _ids.remove(pgId);
        _pgs.removeWhere((p) => p.id == pgId);
        _compareIds.remove(pgId);
      } else {
        await _service.addFavourite(userId, pgId);
        _ids.add(pgId);
      }
      notifyListeners();
      await load(userId);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  void toggleCompare(String pgId) {
    if (_compareIds.contains(pgId)) {
      _compareIds.remove(pgId);
    } else {
      _compareIds.add(pgId);
    }
    notifyListeners();
  }

  void clearCompare() {
    _compareIds.clear();
    notifyListeners();
  }

  List<PgModel> resolveComparePgs(List<PgModel> fallbackPool) {
    final byId = <String, PgModel>{
      for (final p in fallbackPool) p.id: p,
      for (final p in _pgs) p.id: p,
    };
    return _compareIds
        .map((id) => byId[id])
        .whereType<PgModel>()
        .toList();
  }

  void clear() {
    _ids = [];
    _pgs = [];
    _compareIds.clear();
    _error = null;
    notifyListeners();
  }
}
