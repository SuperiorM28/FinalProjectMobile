import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/constants/app_statuses.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/currency_formatter.dart';
import '../firebase_options.dart';
import '../models/announcement_model.dart';
import '../models/bill_model.dart';
import '../models/complaint_model.dart';
import '../models/user_model.dart';

/// Handler pesan FCM saat aplikasi berada di background atau ditutup total (terminated).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('FCM background init error: $e');
  }
}

/// Layanan terpusat untuk Firebase Cloud Messaging (FCM) dan notifikasi sistem
/// (bar notifikasi Android & notifikasi browser Web) secara real-time.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'kosku_high_importance_channel';
  static const String channelName = 'Notifikasi KosKu';
  static const String channelDescription =
      'Notifikasi tagihan sewa, pengingat pembayaran, bukti transfer, dan keluhan KosKu.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _initialized = false;
  String? _boundUid;
  int _nextNotificationId = 1000;

  StreamSubscription<RemoteMessage>? _fcmForegroundSub;
  StreamSubscription<String>? _tokenRefreshSub;
  final List<StreamSubscription<dynamic>> _firestoreSubs = [];

  /// Menginisialisasi kanal notifikasi lokal dan listener pesan foreground FCM.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _localNotifications.initialize(settings: initSettings);

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin?.requestNotificationsPermission();
      } else if (kIsWeb) {
        final webPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
                WebFlutterLocalNotificationsPlugin>();
        await webPlugin?.requestNotificationsPermission();
      }

      // Minta izin notifikasi FCM (Android 13+, iOS, Web)
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Tampilkan heads-up notification saat pesan FCM tiba ketika app sedang terbuka
      _fcmForegroundSub = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'KosKu';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (title.isNotEmpty || body.isNotEmpty) {
          showLocalNotification(title: title, body: body);
        }
      });
    } catch (e) {
      debugPrint('NotificationService.initialize warning: $e');
    }
  }

  /// Menampilkan pop-up notifikasi sistem (heads-up banner di bar atas HP / browser).
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        ticker: 'KosKu',
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      await _localNotifications.show(
        id: _nextNotificationId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('showLocalNotification warning: $e');
    }
  }

  /// Mengikat sesi pengguna aktif: simpan token FCM ke Firestore, langganan topik peran,
  /// dan aktifkan pemantau real-time Firestore agar notifikasi langsung muncul di luar app.
  Future<void> bindUserSession(UserModel user) async {
    if (_boundUid == user.uid) return;
    await unbindUserSession();
    _boundUid = user.uid;

    // 1. Daftarkan perangkat ke FCM, simpan token ke users/{uid}.fcmToken & langganan topik peran
    if (!kIsWeb) {
      try {
        _tokenRefreshSub = _messaging.onRegistered.listen((newToken) {
          if (newToken.isNotEmpty) {
            _saveFcmToken(user.uid, newToken);
          }
        });
        await _messaging.register();

        final roleTopic =
            user.isPemilik ? 'role_pemilik' : 'role_penghuni';
        final otherTopic =
            user.isPemilik ? 'role_penghuni' : 'role_pemilik';
        await _messaging.subscribeToTopic(roleTopic);
        await _messaging.unsubscribeFromTopic(otherTopic);
      } catch (e) {
        debugPrint('FCM token/topic sync warning: $e');
      }
    }

    // 2. Aktifkan watcher Firestore real-time untuk memicu notifikasi sistem HP
    if (user.isPemilik) {
      _startOwnerWatchers();
    } else {
      _startResidentWatchers(user);
    }
  }

  Future<void> _saveFcmToken(String uid, String token) async {
    try {
      await _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .update(<String, dynamic>{
        'fcmToken': token,
        'fcmUpdatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Save FCM token warning: $e');
    }
  }

  void _startOwnerWatchers() {
    bool complaintsInitialized = false;
    _firestoreSubs.add(
      _firestore
          .collection(FirestoreCollections.complaints)
          .snapshots()
          .listen((snapshot) {
        if (!complaintsInitialized) {
          complaintsInitialized = true;
          return;
        }
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final complaint = ComplaintModel.fromFirestore(change.doc);
            if (complaint.status != ComplaintStatuses.selesai) {
              showLocalNotification(
                title: 'Keluhan Baru • Kamar ${complaint.roomNumber}',
                body: '${complaint.tenantName}: ${complaint.title}',
              );
            }
          }
        }
      }, onError: (Object e) {
        debugPrint('Owner complaints watcher error: $e');
      }),
    );

    bool billsInitialized = false;
    final Map<String, String> lastBillStatus = <String, String>{};
    _firestoreSubs.add(
      _firestore
          .collection(FirestoreCollections.bills)
          .snapshots()
          .listen((snapshot) {
        if (!billsInitialized) {
          for (final doc in snapshot.docs) {
            final bill = BillModel.fromFirestore(doc);
            lastBillStatus[bill.id] = bill.status;
          }
          billsInitialized = true;
          return;
        }
        for (final change in snapshot.docChanges) {
          final bill = BillModel.fromFirestore(change.doc);
          final prevStatus = lastBillStatus[bill.id];
          lastBillStatus[bill.id] = bill.status;

          if (bill.status == BillStatuses.menungguVerifikasi &&
              prevStatus != BillStatuses.menungguVerifikasi) {
            final amountStr = CurrencyFormatter.formatRupiah(bill.amount);
            showLocalNotification(
              title: 'Bukti Bayar Masuk • Kamar ${bill.roomNumber}',
              body:
                  '${bill.tenantName ?? 'Penghuni'} mengirim bukti pembayaran sebesar $amountStr.',
            );
          }
        }
      }, onError: (Object e) {
        debugPrint('Owner bills watcher error: $e');
      }),
    );
  }

  void _startResidentWatchers(UserModel user) {
    bool billsInitialized = false;
    final Map<String, String> lastBillStatus = <String, String>{};
    _firestoreSubs.add(
      _firestore
          .collection(FirestoreCollections.bills)
          .where('tenantUid', isEqualTo: user.uid)
          .snapshots()
          .listen((snapshot) {
        if (!billsInitialized) {
          for (final doc in snapshot.docs) {
            final bill = BillModel.fromFirestore(doc);
            lastBillStatus[bill.id] = bill.status;
          }
          billsInitialized = true;
          return;
        }
        for (final change in snapshot.docChanges) {
          final bill = BillModel.fromFirestore(change.doc);
          final prevStatus = lastBillStatus[bill.id];
          lastBillStatus[bill.id] = bill.status;
          final amountStr = CurrencyFormatter.formatRupiah(bill.amount);

          if (change.type == DocumentChangeType.added &&
              bill.status == BillStatuses.belumBayar) {
            final desc = bill.isAdditionalCharge
                ? bill.displayExtraTitle
                : 'Tagihan sewa bulanan';
            showLocalNotification(
              title: 'Tagihan Baru • Kamar ${bill.roomNumber}',
              body: '$desc sebesar $amountStr telah diterbitkan.',
            );
          } else if (bill.status == BillStatuses.lunas &&
              prevStatus != BillStatuses.lunas) {
            showLocalNotification(
              title: 'Pembayaran Lunas • Kamar ${bill.roomNumber}',
              body:
                  'Pembayaran sebesar $amountStr telah diverifikasi pemilik kos.',
            );
          }
        }
      }, onError: (Object e) {
        debugPrint('Resident bills watcher error: $e');
      }),
    );

    bool announcementsInitialized = false;
    _firestoreSubs.add(
      _firestore
          .collection(FirestoreCollections.announcements)
          .snapshots()
          .listen((snapshot) {
        if (!announcementsInitialized) {
          announcementsInitialized = true;
          return;
        }
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data();
            if (data == null || data['isSystemSettings'] == true) continue;
            final item = AnnouncementModel.fromFirestore(change.doc);
            final isForMe =
                item.targetUid == null || item.targetUid == user.uid;
            if (isForMe) {
              showLocalNotification(
                title: item.title,
                body: item.message,
              );
            }
          }
        }
      }, onError: (Object e) {
        debugPrint('Resident announcements watcher error: $e');
      }),
    );

    bool complaintsInitialized = false;
    final Map<String, String> lastComplaintStatus = <String, String>{};
    _firestoreSubs.add(
      _firestore
          .collection(FirestoreCollections.complaints)
          .where('tenantUid', isEqualTo: user.uid)
          .snapshots()
          .listen((snapshot) {
        if (!complaintsInitialized) {
          for (final doc in snapshot.docs) {
            final c = ComplaintModel.fromFirestore(doc);
            lastComplaintStatus[c.id] = c.status;
          }
          complaintsInitialized = true;
          return;
        }
        for (final change in snapshot.docChanges) {
          final c = ComplaintModel.fromFirestore(change.doc);
          final prevStatus = lastComplaintStatus[c.id];
          lastComplaintStatus[c.id] = c.status;

          if (c.status == ComplaintStatuses.selesai &&
              prevStatus != ComplaintStatuses.selesai) {
            showLocalNotification(
              title: 'Keluhan Selesai',
              body: 'Laporan "${c.title}" telah diselesaikan pengelola kos.',
            );
          }
        }
      }, onError: (Object e) {
        debugPrint('Resident complaints watcher error: $e');
      }),
    );
  }

  /// Melepaskan seluruh listener saat pengguna keluar akun.
  Future<void> unbindUserSession() async {
    _boundUid = null;
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    for (final sub in _firestoreSubs) {
      await sub.cancel();
    }
    _firestoreSubs.clear();
  }

  /// Membersihkan resource (opsional).
  Future<void> dispose() async {
    await unbindUserSession();
    await _fcmForegroundSub?.cancel();
    _fcmForegroundSub = null;
  }
}
