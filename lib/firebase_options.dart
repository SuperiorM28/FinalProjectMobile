// File konfigurasi Firebase untuk proyek KosKu (Target: Android & Chrome Web - Project ID: kosku-520b9).
// Dihasilkan melalui FlutterFire CLI (`flutterfire configure --project=kosku-520b9 --platforms=android,web`).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions hanya dikonfigurasi untuk target Android. '
          'Jalankan ulang `flutterfire configure --platforms=android` bila diperlukan.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAuuz2meylaWw39xOcZsF27ibvwtoJ-BB4',
    appId: '1:412233971205:android:f9fd94a1b2bbb55b474e6c',
    messagingSenderId: '412233971205',
    projectId: 'kosku-520b9',
    storageBucket: 'kosku-520b9.firebasestorage.app',
  );
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDhv5eiOb0jICo222NCKmYI0tU2HtF_CAw',
    appId: '1:412233971205:web:6fe1972d05bab5c2474e6c',
    messagingSenderId: '412233971205',
    projectId: 'kosku-520b9',
    authDomain: 'kosku-520b9.firebaseapp.com',
    storageBucket: 'kosku-520b9.firebasestorage.app',
    measurementId: 'G-0XDQ4TSXGP',
  );
}
