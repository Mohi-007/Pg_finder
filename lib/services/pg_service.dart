import 'dart:io';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/pg_model.dart';
import '../utils/constants.dart';
import 'local_store_service.dart';
import 'notification_service.dart';

class PgService {
  final LocalStoreService _local = LocalStoreService();
  final _uuid = const Uuid();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;
  CollectionReference get _pgs => _db.collection(AppConstants.pgsCollection);

  static const Map<String, LatLng> _knownPlaces = {
    'koramangala': LatLng(12.9352, 77.6245),
    'indiranagar': LatLng(12.9784, 77.6408),
    'hsr': LatLng(12.9121, 77.6446),
    'hsr layout': LatLng(12.9121, 77.6446),
    'whitefield': LatLng(12.9698, 77.7500),
    'electronic city': LatLng(12.8452, 77.6602),
    'bengaluru': LatLng(12.9716, 77.5946),
    'bangalore': LatLng(12.9716, 77.5946),
    'mumbai': LatLng(19.0760, 72.8777),
    'delhi': LatLng(28.6139, 77.2090),
    'hyderabad': LatLng(17.3850, 78.4867),
    'pune': LatLng(18.5204, 73.8567),
    'chennai': LatLng(13.0827, 80.2707),
  };

  Future<LatLng?> resolveLocationQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    final knownMatches = _knownPlaces.entries
        .where((entry) => lower.contains(entry.key))
        .toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));
    if (knownMatches.isNotEmpty) return knownMatches.first.value;

    try {
      final locations = await locationFromAddress(trimmed);
      if (locations.isNotEmpty) {
        return LatLng(locations.first.latitude, locations.first.longitude);
      }
    } catch (_) {
      // Platform geocoding may be unavailable on offline devices or emulators.
    }

    return null;
  }

  Future<String> resolveAddressLabel(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [p.subLocality, p.locality]
            .where((s) => s != null && s.trim().isNotEmpty)
            .toList();
        if (parts.isNotEmpty) return parts.join(', ');
      }
    } catch (_) {}
    return 'Near ${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}';
  }

  Future<List<PgModel>> getAllVisiblePgs() async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getAllPgs(onlyVisible: true);
    }
    final snap = await _pgs
        .where('isVisible', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs
        .map((d) => PgModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList();
  }

  Future<List<PgModel>> getNearbyPgs({
    required double lat,
    required double lng,
    double radiusKm = 15,
  }) async {
    final all = await getAllVisiblePgs();
    final result = <PgModel>[];
    for (final pg in all) {
      final d = _haversine(lat, lng, pg.latitude, pg.longitude);
      if (d <= radiusKm) {
        result.add(pg.copyWith(distanceKm: d));
      }
    }
    result.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
    return result;
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.asin(math.sqrt(a));
    return r * c;
  }

  double _toRad(double deg) => deg * math.pi / 180;

  Future<PgModel?> getPgById(String id) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getPgById(id);
    }
    final doc = await _pgs.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return PgModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  Future<List<PgModel>> getOwnerPgs(String ownerUid) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getOwnerPgs(ownerUid);
    }
    final snap = await _pgs
        .where('ownerUid', isEqualTo: ownerUid)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs
        .map((d) => PgModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList();
  }

  Future<String> createPg(PgModel pg, List<File> images) async {
    if (!AppEnv.isFirebaseReady) {
      final paths = images.isNotEmpty
          ? images.map((f) => f.path).toList()
          : (pg.imageUrls.isNotEmpty
              ? pg.imageUrls
              : [AppAssets.pgExterior1, AppAssets.privateRoom]);
      final id = await _local.createPg(pg.copyWith(imageUrls: paths));
      final created = await _local.getPgById(id);
      if (created != null && created.isVisible) {
        await NotificationService().showNewPgNotification(created);
      }
      return id;
    }

    final id = _uuid.v4();
    final imageUrls = List<String>.from(pg.imageUrls);
    for (var i = 0; i < images.length; i++) {
      final url = await _uploadImage(images[i], id, i);
      imageUrls.add(url);
    }
    final created = pg.copyWith(id: id, imageUrls: imageUrls);
    final data = created.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    data['favouriteCount'] = 0;
    await _pgs.doc(id).set(data);
    return id;
  }

  Future<void> updatePg(PgModel pg, {List<File>? newImages}) async {
    if (!AppEnv.isFirebaseReady) {
      final urls = List<String>.from(pg.imageUrls);
      if (newImages != null) {
        urls.addAll(newImages.map((f) => f.path));
      }
      await _local.updatePg(pg.copyWith(imageUrls: urls));
      return;
    }

    final imageUrls = List<String>.from(pg.imageUrls);
    if (newImages != null && newImages.isNotEmpty) {
      for (var i = 0; i < newImages.length; i++) {
        final url =
            await _uploadImage(newImages[i], pg.id, imageUrls.length + i);
        imageUrls.add(url);
      }
    }
    final data = pg.copyWith(imageUrls: imageUrls).toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _pgs.doc(pg.id).update(data);
  }

  Future<void> deletePg(String id) async {
    if (!AppEnv.isFirebaseReady) {
      await _local.deletePg(id);
      return;
    }
    await _pgs.doc(id).delete();
  }

  Future<String> _uploadImage(File file, String pgId, int index) async {
    final ref = _storage.ref().child('pgs/$pgId/image_$index.jpg');
    final task = await ref.putFile(file);
    return await task.ref.getDownloadURL();
  }
}
