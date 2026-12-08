import '../models/pg_model.dart';

class FeaturedPg {
  static PgModel? forWeek(List<PgModel> pgs, DateTime date) {
    if (pgs.isEmpty) return null;
    final ranked = List<PgModel>.from(pgs)
      ..sort((a, b) {
        final byFavorites = b.favouriteCount.compareTo(a.favouriteCount);
        return byFavorites != 0 ? byFavorites : a.id.compareTo(b.id);
      });
    final yearStart = DateTime.utc(date.year);
    final week = date.toUtc().difference(yearStart).inDays ~/ 7;
    return ranked[week % ranked.length];
  }
}
