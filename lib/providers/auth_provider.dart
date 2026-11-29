import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Menyimpan pesan kendala inisialisasi Firebase (jika konfigurasi belum sesuai).
final firebaseBootstrapErrorProvider = Provider<String?>((ref) => null);

/// Provider terpusat untuk [AuthService].
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// Provider terpusat untuk [FirestoreService].
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

/// Memantau status sesi login Firebase Authentication secara real-time.
final authStateChangesProvider = StreamProvider<User?>((ref) {
  final bootstrapError = ref.watch(firebaseBootstrapErrorProvider);
  if (bootstrapError != null) {
    return Stream<User?>.value(null);
  }
  return ref.watch(authServiceProvider).authStateChanges();
});

/// Memantau dokumen profil `UserModel` milik pengguna yang sedang aktif.
final currentUserProfileProvider = StreamProvider<UserModel?>((ref) {
  final user = ref.watch(authStateChangesProvider).asData?.value;
  if (user == null) {
    return Stream<UserModel?>.value(null);
  }
  return ref.watch(authServiceProvider).watchUserProfile(user.uid);
});

/// Controller Riverpod untuk aksi masuk, daftar akun, dan keluar.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signInWithEmailAndPassword(
            email: email,
            password: password,
          );
    });
    return !state.hasError;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    required String role,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).registerWithEmailAndPassword(
            name: name,
            email: email,
            password: password,
            phone: phone,
            role: role,
          );
    });
    return !state.hasError;
  }

  Future<bool> updateProfile({
    required String uid,
    required String name,
    String? phone,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).updateUserProfile(
            uid: uid,
            name: name,
            phone: phone,
          );
    });
    return !state.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signOut();
    });
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
