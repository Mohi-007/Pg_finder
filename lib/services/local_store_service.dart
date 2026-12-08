import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pg_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import 'seed_data.dart';

/// Local persistence used ONLY when Firebase is not yet configured with real credentials.
/// Stores salted password hashes (never plaintext passwords) and mirrors the Firestore schema.
class LocalStoreService {
  static const _usersKey = 'local_users_v1';
  static const _credsKey = 'local_creds_v1';
  static const _sessionUidKey = 'local_session_uid_v1';
  static const _pgsKey = 'local_pgs_v1';
  static const _favsKey = 'local_favs_v1';

  static String _hashPassword(String email, String password) {
    // Non-reversible salted hash so plaintext passwords are never persisted.
    final input = '${email.toLowerCase().trim()}::pgfinder_salt::$password';
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    for (final code in utf8.encode(input)) {
      h1 ^= code;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (code + 31);
      h2 = (h2 * 0x85ebca6b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> _ensureSeeded(SharedPreferences prefs) async {
    if (!prefs.containsKey(_usersKey)) {
      final demoUser = SeedData.demoUser();
      final demoOwner = SeedData.demoOwner();
      final usersMap = {
        demoUser.uid: demoUser.toJsonMap(),
        demoOwner.uid: demoOwner.toJsonMap(),
      };
      final credsMap = {
        demoUser.email.toLowerCase(): {
          'uid': demoUser.uid,
          'hash': _hashPassword(demoUser.email, AppConstants.demoPassword),
        },
        demoOwner.email.toLowerCase(): {
          'uid': demoOwner.uid,
          'hash': _hashPassword(demoOwner.email, AppConstants.demoPassword),
        },
      };
      await prefs.setString(_usersKey, jsonEncode(usersMap));
      await prefs.setString(_credsKey, jsonEncode(credsMap));
    }

    if (!prefs.containsKey(_pgsKey)) {
      final list = SeedData.samplePgs().map((p) => p.toJsonMap()).toList();
      await prefs.setString(_pgsKey, jsonEncode(list));
    }

    if (!prefs.containsKey(_favsKey)) {
      final favs = {
        SeedData.demoUserUid: ['pg_001', 'pg_002'],
      };
      await prefs.setString(_favsKey, jsonEncode(favs));
    }
  }

  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final uid = prefs.getString(_sessionUidKey);
    if (uid == null) return null;
    return getUserProfile(uid);
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final raw = prefs.getString(_usersKey);
    if (raw == null) return null;
    final map = Map<String, dynamic>.from(jsonDecode(raw));
    if (!map.containsKey(uid)) return null;
    return UserModel.fromMap(Map<String, dynamic>.from(map[uid]), uid);
  }

  Future<UserModel> registerUser({
    required String email,
    required String password,
    required UserModel profile,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final normalizedEmail = email.trim().toLowerCase();
    final creds = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_credsKey) ?? '{}'));
    if (creds.containsKey(normalizedEmail)) {
      throw Exception('An account with this email already exists.');
    }

    final uid = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final saved = profile.copyWith(uid: uid);
    final users = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_usersKey) ?? '{}'));
    users[uid] = saved.toJsonMap();
    creds[normalizedEmail] = {
      'uid': uid,
      'hash': _hashPassword(normalizedEmail, password),
    };

    await prefs.setString(_usersKey, jsonEncode(users));
    await prefs.setString(_credsKey, jsonEncode(creds));
    await prefs.setString(_sessionUidKey, uid);
    return saved;
  }

  Future<UserModel> login(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final normalizedEmail = email.trim().toLowerCase();
    final creds = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_credsKey) ?? '{}'));
    final entry = creds[normalizedEmail];
    if (entry == null) {
      throw Exception('No account found for $email.');
    }
    final expectedHash = entry['hash'] as String;
    if (expectedHash != _hashPassword(normalizedEmail, password)) {
      throw Exception('Incorrect email or password.');
    }
    final uid = entry['uid'] as String;
    final profile = await getUserProfile(uid);
    if (profile == null) {
      throw Exception('User profile not found.');
    }
    await prefs.setString(_sessionUidKey, uid);
    return profile;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUidKey);
  }

  Future<void> updateProfile(UserModel profile) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final users = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_usersKey) ?? '{}'));
    users[profile.uid] = profile.toJsonMap();
    await prefs.setString(_usersKey, jsonEncode(users));
  }

  Future<List<PgModel>> getAllPgs({bool onlyVisible = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final raw = prefs.getString(_pgsKey) ?? '[]';
    final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
    final pgs = list.map((m) => PgModel.fromMap(m, m['id'] as String)).toList();
    pgs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (onlyVisible) {
      return pgs.where((p) => p.isVisible).toList();
    }
    return pgs;
  }

  Future<PgModel?> getPgById(String id) async {
    final all = await getAllPgs(onlyVisible: false);
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<List<PgModel>> getOwnerPgs(String ownerUid) async {
    final all = await getAllPgs(onlyVisible: false);
    return all.where((p) => p.ownerUid == ownerUid).toList();
  }

  Future<String> createPg(PgModel pg) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final all = await getAllPgs(onlyVisible: false);
    final id = pg.id.isNotEmpty
        ? pg.id
        : 'pg_${DateTime.now().millisecondsSinceEpoch}';
    final created = PgModel(
      id: id,
      ownerUid: pg.ownerUid,
      name: pg.name,
      phone: pg.phone,
      email: pg.email,
      address: pg.address,
      latitude: pg.latitude,
      longitude: pg.longitude,
      rentMin: pg.rentMin,
      rentMax: pg.rentMax,
      genderCategory: pg.genderCategory,
      sharingTypes: pg.sharingTypes,
      hasAc: pg.hasAc,
      hasNonAc: pg.hasNonAc,
      foodPreference: pg.foodPreference,
      amenities: pg.amenities,
      imageUrls: pg.imageUrls,
      isVisible: pg.isVisible,
      favouriteCount: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      description: pg.description,
    );
    all.insert(0, created);
    await prefs.setString(
        _pgsKey, jsonEncode(all.map((p) => p.toJsonMap()).toList()));
    return id;
  }

  Future<void> updatePg(PgModel pg) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final all = await getAllPgs(onlyVisible: false);
    final idx = all.indexWhere((p) => p.id == pg.id);
    if (idx != -1) {
      all[idx] = pg;
      await prefs.setString(
          _pgsKey, jsonEncode(all.map((p) => p.toJsonMap()).toList()));
    }
  }

  Future<void> deletePg(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final all = await getAllPgs(onlyVisible: false);
    all.removeWhere((p) => p.id == id);
    await prefs.setString(
        _pgsKey, jsonEncode(all.map((p) => p.toJsonMap()).toList()));
  }

  Future<List<String>> getFavouriteIds(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final favs = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_favsKey) ?? '{}'));
    return List<String>.from(favs[userId] ?? const []);
  }

  Future<void> addFavourite(String userId, String pgId) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final favs = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_favsKey) ?? '{}'));
    final list = List<String>.from(favs[userId] ?? const []);
    if (!list.contains(pgId)) {
      list.add(pgId);
      favs[userId] = list;
      await prefs.setString(_favsKey, jsonEncode(favs));
      await _adjustPgFavCount(pgId, 1);
    }
  }

  Future<void> removeFavourite(String userId, String pgId) async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureSeeded(prefs);
    final favs = Map<String, dynamic>.from(
        jsonDecode(prefs.getString(_favsKey) ?? '{}'));
    final list = List<String>.from(favs[userId] ?? const []);
    if (list.remove(pgId)) {
      favs[userId] = list;
      await prefs.setString(_favsKey, jsonEncode(favs));
      await _adjustPgFavCount(pgId, -1);
    }
  }

  Future<void> _adjustPgFavCount(String pgId, int delta) async {
    final pg = await getPgById(pgId);
    if (pg != null) {
      final next = (pg.favouriteCount + delta).clamp(0, 999999);
      await updatePg(pg.copyWith(favouriteCount: next));
    }
  }
}
