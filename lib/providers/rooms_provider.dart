import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_statuses.dart';
import '../models/room_model.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

/// Memantau daftar seluruh kamar kos secara real-time (digunakan pada layar Pemilik).
final roomsStreamProvider = StreamProvider<List<RoomModel>>((ref) {
  return ref.watch(firestoreServiceProvider).watchRooms();
});

/// Memantau detail kamar milik penghuni yang sedang login (berdasarkan `roomId`).
final residentRoomProvider = StreamProvider<RoomModel?>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  final roomId = user?.roomId;
  if (roomId == null || roomId.isEmpty) {
    return Stream<RoomModel?>.value(null);
  }
  return ref.watch(firestoreServiceProvider).watchRoomById(roomId);
});

/// State filter status kamar pada layar Pemilik (`null` = Semua, `'kosong'`, `'terisi'`, `'perbaikan'`).
class OwnerRoomStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setFilter(String? status) => state = status;
}

final ownerRoomStatusFilterProvider =
    NotifierProvider<OwnerRoomStatusFilterNotifier, String?>(
  OwnerRoomStatusFilterNotifier.new,
);

/// Daftar kamar yang sudah difilter berdasarkan status untuk layar Pemilik.
final filteredOwnerRoomsProvider = Provider<AsyncValue<List<RoomModel>>>((ref) {
  final selectedStatus = ref.watch(ownerRoomStatusFilterProvider);
  final roomsAsync = ref.watch(roomsStreamProvider);
  return roomsAsync.whenData((rooms) {
    if (selectedStatus == null) return rooms;
    return rooms.where((room) => room.status == selectedStatus).toList();
  });
});

/// Controller Riverpod untuk pengelolaan kamar (Pemilik) & onboarding kamar via kode undangan (Penghuni).
class RoomsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createRoom({
    String? kosId,
    String? kosName,
    required String roomNumber,
    required String roomType,
    String? floor,
    required int monthlyPrice,
    String status = RoomStatuses.kosong,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createRoom(
            kosId: kosId,
            kosName: kosName,
            roomNumber: roomNumber,
            roomType: roomType,
            floor: floor,
            monthlyPrice: monthlyPrice,
            status: status,
          );
    });
    return !state.hasError;
  }

  Future<bool> updateRoom(RoomModel room) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).updateRoom(room);
    });
    return !state.hasError;
  }

  Future<String?> regenerateInviteCode(String roomId) async {
    String? generated;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      generated = await ref
          .read(firestoreServiceProvider)
          .regenerateRoomInviteCode(roomId);
    });
    return state.hasError ? null : generated;
  }

  Future<RoomModel?> joinRoomByInviteCode({
    required UserModel resident,
    required String inviteCode,
  }) async {
    RoomModel? joinedRoom;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      joinedRoom = await ref.read(firestoreServiceProvider).joinRoomByInviteCode(
            resident: resident,
            rawInviteCode: inviteCode,
          );
    });
    return state.hasError ? null : joinedRoom;
  }

  Future<bool> vacateRoom(RoomModel room) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).vacateRoom(room);
    });
    return !state.hasError;
  }
}

final roomsControllerProvider =
    AsyncNotifierProvider<RoomsController, void>(RoomsController.new);
