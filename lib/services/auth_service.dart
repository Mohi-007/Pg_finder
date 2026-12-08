import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import 'local_store_service.dart';

class AuthService {
  final LocalStoreService _local = LocalStoreService();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get currentFirebaseUser =>
      AppEnv.isFirebaseReady ? _auth.currentUser : null;

  Stream<User?> get authStateChanges => AppEnv.isFirebaseReady
      ? _auth.authStateChanges()
      : const Stream<User?>.empty();

  Future<UserModel?> restoreSession() async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getCurrentUser();
    }
    final user = _auth.currentUser;
    if (user == null) return null;
    return getUserProfile(user.uid);
  }

  Future<UserModel?> getUserProfile(String uid) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.getUserProfile(uid);
    }
    var doc =
        await _db.collection(AppConstants.usersCollection).doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, uid);
    }
    doc = await _db.collection(AppConstants.ownersCollection).doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, uid);
    }
    return null;
  }

  Future<UserModel> registerUser({
    required String email,
    required String password,
    required UserModel profile,
  }) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.registerUser(
        email: email,
        password: password,
        profile: profile,
      );
    }
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;
    final collection = profile.role == UserRole.owner
        ? AppConstants.ownersCollection
        : AppConstants.usersCollection;
    final saved = profile.copyWith(uid: uid);
    final data = saved.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection(collection).doc(uid).set(data);
    return saved;
  }

  Future<UserModel> login(String email, String password) async {
    if (!AppEnv.isFirebaseReady) {
      return _local.login(email, password);
    }
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final profile = await getUserProfile(cred.user!.uid);
    if (profile == null) {
      await _auth.signOut();
      throw Exception('User profile not found. Please contact support.');
    }
    return profile;
  }

  Future<void> logout() async {
    if (!AppEnv.isFirebaseReady) {
      await _local.logout();
      return;
    }
    await _auth.signOut();
  }

  Future<void> updateProfile(UserModel profile) async {
    if (!AppEnv.isFirebaseReady) {
      await _local.updateProfile(profile);
      return;
    }
    final collection = profile.role == UserRole.owner
        ? AppConstants.ownersCollection
        : AppConstants.usersCollection;
    final data = profile.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection(collection).doc(profile.uid).update(data);
  }

  Future<void> sendPasswordReset(String email) async {
    if (!AppEnv.isFirebaseReady) {
      throw Exception(
          'Password reset emails require a live Firebase project configuration.');
    }
    await _auth.sendPasswordResetEmail(email: email.trim());
  }
}
