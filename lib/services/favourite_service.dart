import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pg_model.dart';
import '../utils/constants.dart';
import 'local_store_service.dart';
import 'pg_service.dart';

class FavouriteService {
  final LocalStoreService _local = LocalStoreService();
  final PgService _pgService = PgService();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference _userFavs(String uid) => _db
      .collection(AppConstants.usersCollection)
      .doc(uid)
      .collection(AppConstants.favouritesCollection);

  Future<void> addFavourite(String userId, String pgId) async {
    if (!AppEnv.isFirebaseReady) {
      await _local.addFavourite(userId, pgId);
      return;
    }
    final batch = _db.batch();
    batch.set(_userFavs(userId).doc(pgId), {
      'pgId': pgId,
      'addedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection(AppConstants.pgsCollection).doc(pgId), {
      'favouriteCount': FieldValue.increment(1),
    });
    await batch.commit();
  }

  Future<void> removeFavourite(String userId, String pgId) async {
    if (!AppEnv.isFirebaseReady) {
      await _local.removeFavourite(userId, pgId);
      return;
    }
    final batch = _db.batch();
    batch.delete(_userFavs(userId).doc(pgId));
    batch.update(_db.collection(AppConstants.pgsCollection).doc(pgId), {
      'favouriteCount': FieldValue.increment(-1),
    });
    await batch.commit();
  }

  Future<List<String>> getFavouriteIds(String userId) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getFavouriteIds(userId);
    }
    final snap = await _userFavs(userId).get();
    return snap.docs.map((d) => d.id).toList();
  }

  Future<List<PgModel>> getFavouritePgs(String userId) async {
    final ids = await getFavouriteIds(userId);
    final pgs = <PgModel>[];
    for (final id in ids) {
      final pg = await _pgService.getPgById(id);
      if (pg != null) pgs.add(pg);
    }
    return pgs;
  }
}
