import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/app_statuses.dart';
import '../core/constants/firestore_collections.dart';
import '../models/user_model.dart';

/// Pengecualian khusus autentikasi dengan pesan berbahasa Indonesia yang ramah pengguna.
class AuthServiceException implements Exception {
  const AuthServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Layanan autentikasi Firebase Authentication & profil pengguna di Firestore.
class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection(FirestoreCollections.users);

  /// Memantau perubahan sesi login Firebase Auth.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Pengguna aktif saat ini dari Firebase Auth.
  User? get currentAuthUser => _auth.currentUser;

  /// Memantau dokumen profil pengguna (`users/{uid}`) secara real-time.
  Stream<UserModel?> watchUserProfile(String uid) {
    return _usersRef.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return UserModel.fromFirestore(snapshot);
    });
  }

  /// Mengambil dokumen profil pengguna satu kali.
  Future<UserModel?> getUserProfile(String uid) async {
    final snapshot = await _usersRef.doc(uid).get();
    if (!snapshot.exists) return null;
    return UserModel.fromFirestore(snapshot);
  }

  /// Masuk dengan email dan kata sandi.
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthServiceException(
          'Gagal memuat sesi pengguna. Silakan coba lagi.',
        );
      }

      final profile = await getUserProfile(user.uid);
      if (profile == null) {
        throw const AuthServiceException(
          'Profil pengguna belum ditemukan di database. Hubungi administrator kos.',
        );
      }
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(_mapFirebaseAuthError(e));
    }
  }

  /// Mendaftarkan akun baru (`pemilik` atau `penghuni`) sekaligus membuat dokumen `users/{uid}`.
  Future<UserModel> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    String? phone,
    required String role,
  }) async {
    if (!UserRoles.values.contains(role)) {
      throw const AuthServiceException('Peran pengguna tidak valid.');
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthServiceException(
          'Pendaftaran akun gagal diproses. Silakan coba kembali.',
        );
      }

      await user.updateDisplayName(name.trim());

      final cleanedPhone = phone?.trim();
      final userModel = UserModel(
        uid: user.uid,
        name: name.trim(),
        email: email.trim(),
        phone: (cleanedPhone == null || cleanedPhone.isEmpty)
            ? null
            : cleanedPhone,
        role: role,
      );

      await _usersRef.doc(user.uid).set(userModel.toMap());
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(_mapFirebaseAuthError(e));
    }
  }

  /// Memperbarui nama dan nomor telepon profil pengguna pada `users/{uid}`.
  Future<void> updateUserProfile({
    required String uid,
    required String name,
    String? phone,
  }) async {
    final cleanedName = name.trim();
    final cleanedPhone = phone?.trim();
    await _usersRef.doc(uid).update(<String, dynamic>{
      'name': cleanedName,
      'phone': (cleanedPhone == null || cleanedPhone.isEmpty)
          ? null
          : cleanedPhone,
    });
    final currentUser = _auth.currentUser;
    if (currentUser != null && currentUser.uid == uid) {
      await currentUser.updateDisplayName(cleanedName);
    }
  }

  /// Keluar dari sesi pengguna saat ini.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapFirebaseAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah. Periksa kembali masukan Anda.';
      case 'email-already-in-use':
        return 'Alamat email sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan tunggu beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return error.message ?? 'Terjadi kesalahan autentikasi (${error.code}).';
    }
  }
}
