import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/announcement_model.dart';
import 'auth_provider.dart';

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
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createAnnouncement(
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
