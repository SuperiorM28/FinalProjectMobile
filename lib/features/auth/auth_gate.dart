import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../owner/owner_home_screen.dart';
import '../resident/resident_home_screen.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

/// Gerbang utama pengalihan layar:
/// Menampilkan [SplashScreen] ("KosKu.") di lapisan atas, lalu menghilangkan seluruh
/// halaman splash secara serentak (teks + pendaran biru + latar putih menyatu)
/// langsung menuju [LoginScreen], [OwnerHomeScreen], atau [ResidentHomeScreen].
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate>
    with SingleTickerProviderStateMixin {
  bool _minHoldCompleted = false;
  bool _splashDismissed = false;
  bool _exitStarted = false;
  int _splashRunId = 0;
  Timer? _splashTimer;
  late final AnimationController _exitController;
  late final Animation<double> _exitOpacity;

  void _startSplashTimer({
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    _splashTimer?.cancel();
    _splashTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() => _minHoldCompleted = true);
      _tryStartUnifiedExit();
    });
  }

  void _replaySplashAfterAuth() {
    _splashTimer?.cancel();
    _exitController.reset();
    setState(() {
      _splashRunId++;
      _minHoldCompleted = false;
      _splashDismissed = false;
      _exitStarted = false;
    });
    _startSplashTimer(duration: const Duration(milliseconds: 2400));
  }

  @override
  void initState() {
    super.initState();
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _splashDismissed = true);
        }
      });

    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: Curves.easeInOutCubic,
      ),
    );

    final hasBootstrapError =
        ref.read(firebaseBootstrapErrorProvider) != null;
    if (hasBootstrapError) {
      _minHoldCompleted = true;
      _splashDismissed = true;
    } else {
      _startSplashTimer();
    }
  }

  void _tryStartUnifiedExit() {
    if (_exitStarted || _splashDismissed || !_minHoldCompleted) return;

    final authAsync = ref.read(authStateChangesProvider);
    if (authAsync.isLoading) return;

    final firebaseUser = authAsync.asData?.value;
    if (firebaseUser != null) {
      final profileAsync = ref.read(currentUserProfileProvider);
      if (profileAsync.isLoading) return;
    }

    _exitStarted = true;
    _exitController.forward();
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bootstrapError = ref.watch(firebaseBootstrapErrorProvider);
    if (bootstrapError != null) {
      return _FirebaseSetupNoticeScreen(message: bootstrapError);
    }

    // Putar ulang SplashScreen setiap pengguna baru selesai masuk atau mendaftar.
    ref.listen(authStateChangesProvider, (previous, next) {
      final prevUser = previous?.asData?.value;
      final nextUser = next.asData?.value;
      if (prevUser == null && nextUser != null && _splashDismissed) {
        _replaySplashAfterAuth();
      }
      if (nextUser == null) {
        NotificationService.instance.unbindUserSession();
      }
    });

    // Ikat sesi FCM & pemantau notifikasi sistem saat profil pengguna tersedia.
    ref.listen(currentUserProfileProvider, (previous, next) {
      final profile = next.asData?.value;
      if (profile != null) {
        NotificationService.instance.bindUserSession(profile);
      }
    });

    final authAsync = ref.watch(authStateChangesProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final activeProfile = profileAsync.asData?.value;
    if (activeProfile != null) {
      NotificationService.instance.bindUserSession(activeProfile);
    }

    // Apabila sesi & durasi minimum sudah siap, mulai transisi keluar serentak.
    if (!_splashDismissed && _minHoldCompleted && !_exitStarted) {
      final isAuthReady = !authAsync.isLoading;
      final isProfileReady =
          authAsync.asData?.value == null || !profileAsync.isLoading;
      if (isAuthReady && isProfileReady) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tryStartUnifiedExit();
        });
      }
    }

    final Widget destinationScreen = authAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => _ErrorFallbackScreen(
        title: 'Gagal Memuat Sesi Autentikasi',
        message: error.toString(),
      ),
      data: (firebaseUser) {
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        return profileAsync.when(
          loading: () => const SizedBox.shrink(),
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

    if (_splashDismissed) {
      return destinationScreen;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Halaman tujuan sudah siap penuh di bawah tanpa berkedip
        destinationScreen,

        // Seluruh halaman Splash dibungkus satu tekstur utuh (RepaintBoundary)
        // dan diberi saveLayer Opacity tunggal sehingga teks + background blur
        // menghilang 100% bersamaan.
        IgnorePointer(
          ignoring: _exitStarted,
          child: AnimatedBuilder(
            animation: _exitOpacity,
            child: RepaintBoundary(
              child: SplashScreen(key: ValueKey<int>(_splashRunId)),
            ),
            builder: (context, splashSnapshot) {
              final alpha = _exitOpacity.value;
              if (alpha >= 0.999) {
                return splashSnapshot!;
              }
              return ColorFiltered(
                colorFilter: ColorFilter.matrix(<double>[
                  1, 0, 0, 0, 0, // R
                  0, 1, 0, 0, 0, // G
                  0, 0, 1, 0, 0, // B
                  0, 0, 0, alpha, 0, // Alpha seragam pada seluruh kanvas splash
                ]),
                child: splashSnapshot,
              );
            },
          ),
        ),
      ],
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
