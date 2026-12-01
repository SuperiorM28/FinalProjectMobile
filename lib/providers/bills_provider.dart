import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_statuses.dart';
import '../models/bill_model.dart';
import '../models/room_model.dart';
import 'auth_provider.dart';

/// Memantau seluruh tagihan bulanan untuk peran `pemilik`.
final ownerBillsStreamProvider = StreamProvider<List<BillModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.isPemilik) {
    return Stream<List<BillModel>>.value(const <BillModel>[]);
  }
  return ref.watch(firestoreServiceProvider).watchAllBills();
});

/// Memantau daftar tagihan milik `penghuni` yang sedang login.
final residentBillsStreamProvider = StreamProvider<List<BillModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null) {
    return Stream<List<BillModel>>.value(const <BillModel>[]);
  }
  return ref.watch(firestoreServiceProvider).watchTenantBills(user.uid);
});

/// State filter status tagihan khusus layar Pemilik.
class OwnerBillStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setFilter(String? status) => state = status;
}

final ownerBillStatusFilterProvider =
    NotifierProvider<OwnerBillStatusFilterNotifier, String?>(
  OwnerBillStatusFilterNotifier.new,
);

/// State filter status tagihan khusus layar Penghuni.
class ResidentBillStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setFilter(String? status) => state = status;
}

final residentBillStatusFilterProvider =
    NotifierProvider<ResidentBillStatusFilterNotifier, String?>(
  ResidentBillStatusFilterNotifier.new,
);

/// Daftar tagihan terfilter untuk layar Pemilik.
final filteredOwnerBillsProvider = Provider<AsyncValue<List<BillModel>>>((ref) {
  final selectedStatus = ref.watch(ownerBillStatusFilterProvider);
  final billsAsync = ref.watch(ownerBillsStreamProvider);
  return billsAsync.whenData((bills) {
    if (selectedStatus == null) return bills;
    return bills.where((bill) => bill.status == selectedStatus).toList();
  });
});

/// Daftar tagihan terfilter untuk layar Penghuni.
final filteredResidentBillsProvider =
    Provider<AsyncValue<List<BillModel>>>((ref) {
  final selectedStatus = ref.watch(residentBillStatusFilterProvider);
  final billsAsync = ref.watch(residentBillsStreamProvider);
  return billsAsync.whenData((bills) {
    if (selectedStatus == null) return bills;
    return bills.where((bill) => bill.status == selectedStatus).toList();
  });
});

/// Jumlah tagihan `menunggu_verifikasi` untuk badge navigasi Pemilik.
final ownerPendingBillsBadgeProvider = Provider<int>((ref) {
  final bills = ref.watch(ownerBillsStreamProvider).asData?.value ?? const [];
  return bills
      .where((b) => b.status == BillStatuses.menungguVerifikasi)
      .length;
});

/// Jumlah tagihan `belum_bayar` untuk badge navigasi Penghuni.
final residentUnpaidBillsBadgeProvider = Provider<int>((ref) {
  final bills =
      ref.watch(residentBillsStreamProvider).asData?.value ?? const [];
  return bills.where((b) => b.status == BillStatuses.belumBayar).length;
});

/// Controller Riverpod untuk penerbitan tagihan, konfirmasi bayar penghuni, dan verifikasi pemilik.
class BillsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createBill({
    required RoomModel room,
    required String month,
    required int amount,
    required DateTime dueDate,
    String? paymentNote,
    bool isExtraBill = false,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createBill(
            room: room,
            month: month,
            amount: amount,
            dueDate: dueDate,
            paymentNote: paymentNote,
            isExtraBill: isExtraBill,
          );
    });
    return !state.hasError;
  }

  Future<bool> submitBillPayment({
    required String billId,
    required String paymentNote,
    String? proofUrl,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).submitBillPayment(
            billId: billId,
            paymentNote: paymentNote,
            proofUrl: proofUrl,
          );
    });
    return !state.hasError;
  }

  Future<bool> verifyBillPayment({
    required String billId,
    required bool approve,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).verifyBillPayment(
            billId: billId,
            approve: approve,
          );
    });
    return !state.hasError;
  }
}

final billsControllerProvider =
    AsyncNotifierProvider<BillsController, void>(BillsController.new);
