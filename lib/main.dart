import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseBootstrapError;
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey.startsWith('PLACEHOLDER')) {
      firebaseBootstrapError =
          'File lib/firebase_options.dart masih menggunakan nilai placeholder awal. '
          'Jalankan perintah `flutterfire configure` untuk menghubungkan KosKu ke proyek Firebase tim Anda.';
    } else {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
      await NotificationService.instance.initialize();
    }
  } catch (error) {
    firebaseBootstrapError =
        'Gagal menginisialisasi Firebase: $error\n'
        'Pastikan konfigurasi Firebase sudah sesuai dengan platform target.';
  }

  runApp(
    ProviderScope(
      overrides: [
        if (firebaseBootstrapError != null)
          firebaseBootstrapErrorProvider.overrideWithValue(
            firebaseBootstrapError,
          ),
      ],
      child: const KosKuApp(),
    ),
  );
}

/// Widget akar aplikasi manajemen kos "KosKu".
class KosKuApp extends StatelessWidget {
  const KosKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KosKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}
