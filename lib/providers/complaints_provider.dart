import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_statuses.dart';
import '../models/complaint_model.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

final ownerComplaintsStreamProvider =
    StreamProvider<List<ComplaintModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null || !user.isPemilik) {
    return Stream<List<ComplaintModel>>.value(const <ComplaintModel>[]);
  }
  return ref.watch(firestoreServiceProvider).watchAllComplaints();
});

final residentComplaintsStreamProvider =
    StreamProvider<List<ComplaintModel>>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null) {
    return Stream<List<ComplaintModel>>.value(const <ComplaintModel>[]);
  }
  return ref.watch(firestoreServiceProvider).watchTenantComplaints(user.uid);
});

class ResidentComplaintStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setFilter(String? status) => state = status;
}

final residentComplaintStatusFilterProvider =
    NotifierProvider<ResidentComplaintStatusFilterNotifier, String?>(
  ResidentComplaintStatusFilterNotifier.new,
);

final ownerActiveComplaintsBadgeProvider = Provider<int>((ref) {
  final items =
      ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const [];
  return items.where((c) => c.status != ComplaintStatuses.selesai).length;
});

final residentActiveComplaintsBadgeProvider = Provider<int>((ref) {
  final items =
      ref.watch(residentComplaintsStreamProvider).asData?.value ?? const [];
  return items.where((c) => c.status != ComplaintStatuses.selesai).length;
});

class ComplaintsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createComplaint({
    required UserModel resident,
    required String category,
    required String title,
    required String description,
    required String urgency,
    String? photoUrl,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).createComplaint(
            resident: resident,
            category: category,
            title: title,
            description: description,
            urgency: urgency,
            photoUrl: photoUrl,
          );
    });
    return !state.hasError;
  }

  Future<bool> updateComplaintStatus({
    required String complaintId,
    required String newStatus,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).updateComplaintStatus(
            complaintId: complaintId,
            newStatus: newStatus,
          );
    });
    return !state.hasError;
  }
}

final complaintsControllerProvider =
    AsyncNotifierProvider<ComplaintsController, void>(ComplaintsController.new);
