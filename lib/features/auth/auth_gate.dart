import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../providers/auth_provider.dart';
import '../owner/owner_home_screen.dart';
import '../resident/resident_home_screen.dart';
import 'login_screen.dart';

/// Gerbang utama pengalihan layar berdasarkan sesi login dan peran pengguna (`pemilik` vs `penghuni`).
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrapError = ref.watch(firebaseBootstrapErrorProvider);
    if (bootstrapError != null) {
      return _FirebaseSetupNoticeScreen(message: bootstrapError);
    }

    final authAsync = ref.watch(authStateChangesProvider);

    return authAsync.when(
      loading: () => const _CenteredLoadingScreen(
        message: 'Memeriksa sesi pengguna...',
      ),
      error: (error, _) => _ErrorFallbackScreen(
        title: 'Gagal Memuat Sesi Autentikasi',
        message: error.toString(),
      ),
      data: (firebaseUser) {
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        final profileAsync = ref.watch(currentUserProfileProvider);
        return profileAsync.when(
          loading: () => const _CenteredLoadingScreen(
            message: 'Memuat profil pengguna...',
          ),
          error: (error, _) => _ErrorFallbackScreen(
            title: 'Gagal Memuat Profil Pengguna',
            message: error.toString(),
            onSignOut: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
          data: (profile) {
            if (profile == null) {
              return _ErrorFallbackScreen(
                title: 'Profil Belum Tersedia',
                message:
                    'Dokumen profil akun ini belum ditemukan pada koleksi users di Cloud Firestore.',
                onSignOut: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
              );
            }

            if (profile.role == UserRoles.pemilik) {
              return OwnerHomeScreen(owner: profile);
            }
            return ResidentHomeScreen(resident: profile);
          },
        );
      },
    );
  }
}

class _CenteredLoadingScreen extends StatelessWidget {
  const _CenteredLoadingScreen({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorFallbackScreen extends StatelessWidget {
  const _ErrorFallbackScreen({
    required this.title,
    required this.message,
    this.onSignOut,
  });

  final String title;
  final String message;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      style: const TextStyle(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    if (onSignOut != null) ...[
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: onSignOut,
                        icon: const Icon(Icons.logout),
                        label: const Text('Keluar Akun'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FirebaseSetupNoticeScreen extends StatelessWidget {
  const _FirebaseSetupNoticeScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konfigurasi Firebase KosKu'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warningContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.settings_suggest_outlined,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Firebase Belum Dikonfigurasi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const SelectableText(
                        '1. firebase login\n'
                        '2. flutterfire configure --platforms=android,web\n'
                        '3. Aktifkan Email/Password di Firebase Auth\n'
                        '4. Buat database Cloud Firestore & terapkan firestore.rules\n'
                        '5. flutter run',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
