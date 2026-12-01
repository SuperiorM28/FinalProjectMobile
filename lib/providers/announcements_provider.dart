import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_statuses.dart';
import '../models/announcement_model.dart';
import 'auth_provider.dart';
import 'bills_provider.dart';
import 'complaints_provider.dart';
import 'rooms_provider.dart';

final announcementsStreamProvider =
    StreamProvider<List<AnnouncementModel>>((ref) {
  return ref.watch(firestoreServiceProvider).watchAnnouncements();
});

class AnnouncementsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createAnnouncement({
    required String title,
    required String message,
    required String category,
    String? targetUid,
    String? kosId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createAnnouncement(
            title: title,
            message: message,
            category: category,
            targetUid: targetUid,
            kosId: kosId,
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

class _DismissedIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void dismiss(String id) => state = {...state, id};

  void dismissAll(Iterable<String> ids) => state = {...state, ...ids};
}

final ownerDismissedNotificationsProvider =
    NotifierProvider<_DismissedIdsNotifier, Set<String>>(
  _DismissedIdsNotifier.new,
);

final residentBroadcastsProvider = Provider<List<AnnouncementModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.hasRoom) return const [];
  final room = ref.watch(residentRoomProvider).asData?.value;
  final roomKosId = room?.kosId;
  final all = ref.watch(announcementsStreamProvider).asData?.value ?? const [];
  return all.where((a) {
    if (a.targetUid != null) return false;
    if (roomKosId != null && roomKosId.isNotEmpty) {
      return a.kosId == roomKosId;
    }
    return a.kosId == null;
  }).toList();
});

final residentPersonalNotificationsProvider =
    Provider<List<AnnouncementModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.hasRoom) return const [];
  final all = ref.watch(announcementsStreamProvider).asData?.value ?? const [];
  return all.where((a) => a.targetUid == user.uid).toList();
});

final residentNotificationSignatureProvider = Provider<String>((ref) {
  final personal = ref.watch(residentPersonalNotificationsProvider);
  if (personal.isEmpty) return '';
  return personal.map((a) => a.id).join(',');
});

final residentHasUnreadNotificationProvider = Provider<bool>((ref) {
  final sig = ref.watch(residentNotificationSignatureProvider);
  if (sig.isEmpty) return false;
  final seen = ref.watch(residentSeenNotificationProvider);
  return sig != seen;
});

final ownerNotificationSignatureProvider = Provider<String>((ref) {
  final dismissed = ref.watch(ownerDismissedNotificationsProvider);
  final bills =
      ref.watch(ownerBillsStreamProvider).asData?.value ?? const [];
  final complaints =
      ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const [];
  final pendingIds = bills
      .where((b) => b.status == BillStatuses.menungguVerifikasi)
      .map((b) => 'b:${b.id}')
      .where((id) => !dismissed.contains(id));
  final activeComplaintIds = complaints
      .where((c) => c.status != ComplaintStatuses.selesai)
      .map((c) => 'c:${c.id}')
      .where((id) => !dismissed.contains(id));
  return [...pendingIds, ...activeComplaintIds].join(',');
});

final ownerHasUnreadNotificationProvider = Provider<bool>((ref) {
  final sig = ref.watch(ownerNotificationSignatureProvider);
  if (sig.isEmpty) return false;
  final seen = ref.watch(ownerSeenNotificationProvider);
  return sig != seen;
});
