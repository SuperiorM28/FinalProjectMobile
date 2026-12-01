import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_statuses.dart';
import '../models/announcement_model.dart';
import 'auth_provider.dart';
import 'bills_provider.dart';
import 'complaints_provider.dart';

/// Memantau daftar pengumuman / broadcast kos secara real-time.
final announcementsStreamProvider =
    StreamProvider<List<AnnouncementModel>>((ref) {
  return ref.watch(firestoreServiceProvider).watchAnnouncements();
});

/// Controller Riverpod untuk pembuatan dan penghapusan pengumuman oleh Pemilik Kos.
class AnnouncementsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createAnnouncement({
    required String title,
    required String message,
    required String category,
    String? targetUid,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createAnnouncement(
            title: title,
            message: message,
            category: category,
            targetUid: targetUid,
          );
    });
    return !state.hasError;
  }

  Future<bool> updateAnnouncement({
    required String announcementId,
    required String title,
    required String message,
    required String category,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).updateAnnouncement(
            announcementId: announcementId,
            title: title,
            message: message,
            category: category,
          );
    });
    return !state.hasError;
  }

  Future<bool> deleteAnnouncement(String announcementId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(firestoreServiceProvider)
          .deleteAnnouncement(announcementId);
    });
    return !state.hasError;
  }
}

final announcementsControllerProvider =
    AsyncNotifierProvider<AnnouncementsController, void>(
  AnnouncementsController.new,
);

/// Menyimpan tanda (signature) notifikasi terakhir yang sudah dibuka oleh Penghuni.
class _SeenSignatureNotifier extends Notifier<String> {
  @override
  String build() => '';

  void markSeen(String signature) => state = signature;
}

final residentSeenNotificationProvider =
    NotifierProvider<_SeenSignatureNotifier, String>(
  _SeenSignatureNotifier.new,
);

final ownerSeenNotificationProvider =
    NotifierProvider<_SeenSignatureNotifier, String>(
  _SeenSignatureNotifier.new,
);

/// Daftar broadcast umum dari Pemilik untuk Papan Pengumuman Kos (tanpa pengingat pribadi).
final residentBroadcastsProvider = Provider<List<AnnouncementModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.hasRoom) return const [];
  final all = ref.watch(announcementsStreamProvider).asData?.value ?? const [];
  return all.where((a) => a.targetUid == null).toList();
});

/// Daftar notifikasi pribadi (misal pengingat tagihan) khusus untuk tombol lonceng Penghuni.
final residentPersonalNotificationsProvider =
    Provider<List<AnnouncementModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.hasRoom) return const [];
  final all = ref.watch(announcementsStreamProvider).asData?.value ?? const [];
  return all.where((a) => a.targetUid == user.uid).toList();
});

/// Signature notifikasi pribadi terbaru untuk titik merah tombol lonceng Penghuni.
final residentNotificationSignatureProvider = Provider<String>((ref) {
  final personal = ref.watch(residentPersonalNotificationsProvider);
  if (personal.isEmpty) return '';
  return personal.map((a) => a.id).join(',');
});

/// True hanya jika ada pengumuman baru yang belum dibuka oleh Penghuni.
final residentHasUnreadNotificationProvider = Provider<bool>((ref) {
  final sig = ref.watch(residentNotificationSignatureProvider);
  if (sig.isEmpty) return false;
  final seen = ref.watch(residentSeenNotificationProvider);
  return sig != seen;
});

/// Signature notifikasi aktif (bukti bayar pending + keluhan aktif) untuk Pemilik.
final ownerNotificationSignatureProvider = Provider<String>((ref) {
  final bills =
      ref.watch(ownerBillsStreamProvider).asData?.value ?? const [];
  final complaints =
      ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const [];
  final pendingIds = bills
      .where((b) => b.status == BillStatuses.menungguVerifikasi)
      .map((b) => 'b:${b.id}');
  final activeComplaintIds = complaints
      .where((c) => c.status != ComplaintStatuses.selesai)
      .map((c) => 'c:${c.id}');
  return [...pendingIds, ...activeComplaintIds].join(',');
});

/// True hanya jika ada notifikasi Pemilik yang belum dibuka.
final ownerHasUnreadNotificationProvider = Provider<bool>((ref) {
  final sig = ref.watch(ownerNotificationSignatureProvider);
  if (sig.isEmpty) return false;
  final seen = ref.watch(ownerSeenNotificationProvider);
  return sig != seen;
});
