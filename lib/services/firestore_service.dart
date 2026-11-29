import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';
import '../core/constants/firestore_collections.dart';
import '../models/announcement_model.dart';
import '../models/bill_model.dart';
import '../models/complaint_model.dart';
import '../models/room_model.dart';
import '../models/user_model.dart';

/// Pengecualian khusus operasi database Cloud Firestore dalam Bahasa Indonesia.
class FirestoreServiceException implements Exception {
  const FirestoreServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Layanan terpusat Cloud Firestore untuk pengelolaan kamar, onboarding kode undangan,
/// tagihan bulanan, laporan keluhan, serta pengumuman kos.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const String _inviteChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection(FirestoreCollections.users);
  CollectionReference<Map<String, dynamic>> get _roomsRef =>
      _firestore.collection(FirestoreCollections.rooms);
  CollectionReference<Map<String, dynamic>> get _billsRef =>
      _firestore.collection(FirestoreCollections.bills);
  CollectionReference<Map<String, dynamic>> get _complaintsRef =>
      _firestore.collection(FirestoreCollections.complaints);
  CollectionReference<Map<String, dynamic>> get _announcementsRef =>
      _firestore.collection(FirestoreCollections.announcements);

  /// Menghasilkan kode undangan unik 6 karakter (contoh: `KOS-7H4K` -> `7H4K9P`).
  String generateInviteCode({int length = 6}) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => _inviteChars[random.nextInt(_inviteChars.length)],
    ).join();
  }

  /// Mengekstrak kode undangan murni baik dari input langsung (`7H4K9P`)
  /// maupun dari payload QR KosKu (`KOSKU:ROOM:7H4K9P`).
  String normalizeInviteCode(String rawInput) {
    final trimmed = rawInput.trim().toUpperCase();
    if (trimmed.startsWith('KOSKU:ROOM:')) {
      return trimmed.substring('KOSKU:ROOM:'.length).trim();
    }
    return trimmed;
  }

  // ===========================================================================
  // KAMAR (ROOMS) & ONBOARDING PENGHUNI
  // ===========================================================================

  /// Memantau daftar seluruh kamar terurut berdasarkan nomor kamar.
  Stream<List<RoomModel>> watchRooms() {
    return _roomsRef.snapshots().map((snapshot) {
      final rooms = snapshot.docs.map(RoomModel.fromFirestore).toList();
      rooms.sort((a, b) => a.roomNumber.compareTo(b.roomNumber));
      return rooms;
    });
  }

  /// Memantau detail satu kamar berdasarkan `roomId`.
  Stream<RoomModel?> watchRoomById(String roomId) {
    return _roomsRef.doc(roomId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return RoomModel.fromFirestore(doc);
    });
  }

  /// Menambahkan kamar baru oleh pemilik kos.
  Future<RoomModel> createRoom({
    required String roomNumber,
    required String roomType,
    String? floor,
    required int monthlyPrice,
    String status = RoomStatuses.kosong,
  }) async {
    final docRef = _roomsRef.doc();
    final cleanedFloor = floor?.trim();
    final room = RoomModel(
      id: docRef.id,
      roomNumber: roomNumber.trim(),
      roomType: roomType.trim(),
      floor: (cleanedFloor == null || cleanedFloor.isEmpty) ? null : cleanedFloor,
      monthlyPrice: monthlyPrice,
      status: status,
      inviteCode: status == RoomStatuses.kosong ? generateInviteCode() : null,
    );
    await docRef.set(room.toMap());
    return room;
  }

  /// Memperbarui data kamar yang sudah ada.
  Future<void> updateRoom(RoomModel room) async {
    await _roomsRef.doc(room.id).update(room.toMap());
  }

  /// Memperbarui kode undangan kamar kosong.
  Future<String> regenerateRoomInviteCode(String roomId) async {
    final newCode = generateInviteCode();
    await _roomsRef.doc(roomId).update(<String, dynamic>{
      'inviteCode': newCode,
    });
    return newCode;
  }

  /// Menghubungkan akun `penghuni` ke kamar menggunakan kode undangan / QR payload.
  Future<RoomModel> joinRoomByInviteCode({
    required UserModel resident,
    required String rawInviteCode,
  }) async {
    if (!resident.isPenghuni) {
      throw const FirestoreServiceException(
        'Hanya akun dengan peran Penghuni yang dapat bergabung ke kamar.',
      );
    }
    if (resident.hasRoom) {
      throw FirestoreServiceException(
        'Akun Anda sudah terdaftar di Kamar ${resident.roomNumber ?? '-'}.',
      );
    }

    final code = normalizeInviteCode(rawInviteCode);
    if (code.isEmpty) {
      throw const FirestoreServiceException(
        'Kode undangan tidak boleh kosong.',
      );
    }

    final query = await _roomsRef
        .where('inviteCode', isEqualTo: code)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw const FirestoreServiceException(
        'Kode undangan kamar tidak ditemukan atau sudah tidak berlaku.',
      );
    }

    final roomDoc = query.docs.first;
    final room = RoomModel.fromFirestore(roomDoc);

    if (room.status != RoomStatuses.kosong || room.tenantUid != null) {
      throw FirestoreServiceException(
        'Kamar ${room.roomNumber} saat ini berstatus ${RoomStatuses.label(room.status)} dan tidak dapat dimasuki.',
      );
    }

    final updatedRoom = room.copyWith(
      status: RoomStatuses.terisi,
      tenantUid: resident.uid,
      tenantName: resident.name,
      inviteCode: null,
    );

    final batch = _firestore.batch();
    batch.update(_roomsRef.doc(room.id), updatedRoom.toMap());
    batch.update(_usersRef.doc(resident.uid), <String, dynamic>{
      'roomId': room.id,
      'roomNumber': room.roomNumber,
    });
    await batch.commit();

    return updatedRoom;
  }

  /// Mengosongkan kamar (saat penghuni selesai masa sewa) dan melepaskan relasi kamar pada user.
  Future<void> vacateRoom(RoomModel room) async {
    final batch = _firestore.batch();
    batch.update(_roomsRef.doc(room.id), <String, dynamic>{
      'status': RoomStatuses.kosong,
      'tenantUid': null,
      'tenantName': null,
      'inviteCode': generateInviteCode(),
    });

    final currentTenantUid = room.tenantUid;
    if (currentTenantUid != null && currentTenantUid.isNotEmpty) {
      batch.update(_usersRef.doc(currentTenantUid), <String, dynamic>{
        'roomId': null,
        'roomNumber': null,
      });
    }
    await batch.commit();
  }

  // ===========================================================================
  // TAGIHAN BULANAN (BILLS) & VERIFIKASI PEMBAYARAN
  // ===========================================================================

  /// Memantau seluruh tagihan (untuk Pemilik Kos), diurutkan terbaru lebih dulu.
  Stream<List<BillModel>> watchAllBills() {
    return _billsRef.snapshots().map((snapshot) {
      final bills = snapshot.docs.map(BillModel.fromFirestore).toList();
      bills.sort((a, b) => b.dueDate.compareTo(a.dueDate));
      return bills;
    });
  }

  /// Memantau daftar tagihan milik satu penghuni tertentu (tanpa butuh composite index).
  Stream<List<BillModel>> watchTenantBills(String tenantUid) {
    return _billsRef
        .where('tenantUid', isEqualTo: tenantUid)
        .snapshots()
        .map((snapshot) {
      final bills = snapshot.docs.map(BillModel.fromFirestore).toList();
      bills.sort((a, b) => b.dueDate.compareTo(a.dueDate));
      return bills;
    });
  }

  /// Menerbitkan tagihan bulanan baru untuk kamar yang sedang terisi.
  Future<BillModel> createBill({
    required RoomModel room,
    required String month,
    required int amount,
    required DateTime dueDate,
  }) async {
    final tenantUid = room.tenantUid;
    if (tenantUid == null || tenantUid.isEmpty) {
      throw const FirestoreServiceException(
        'Tagihan hanya dapat dibuat untuk kamar yang sudah memiliki penghuni.',
      );
    }

    final docRef = _billsRef.doc();
    final bill = BillModel(
      id: docRef.id,
      roomId: room.id,
      roomNumber: room.roomNumber,
      tenantUid: tenantUid,
      tenantName: room.tenantName,
      month: month.trim(),
      amount: amount,
      dueDate: dueDate,
      status: BillStatuses.belumBayar,
    );
    await docRef.set(bill.toMap());
    return bill;
  }

  /// Penghuni mengirim konfirmasi pembayaran beserta catatan/tautan bukti transfer.
  Future<void> submitBillPayment({
    required String billId,
    required String paymentNote,
    String? proofUrl,
  }) async {
    final cleanedNote = paymentNote.trim();
    final cleanedProof = proofUrl?.trim();
    if (cleanedNote.isEmpty) {
      throw const FirestoreServiceException(
        'Catatan pembayaran wajib diisi (misalnya nama bank & pengirim).',
      );
    }

    await _billsRef.doc(billId).update(<String, dynamic>{
      'status': BillStatuses.menungguVerifikasi,
      'paymentNote': cleanedNote,
      'proofUrl':
          (cleanedProof == null || cleanedProof.isEmpty) ? null : cleanedProof,
    });
  }

  /// Pemilik kos memverifikasi pembayaran (`approve = true` -> `lunas`, `false` -> `belum_bayar`).
  Future<void> verifyBillPayment({
    required String billId,
    required bool approve,
  }) async {
    if (approve) {
      await _billsRef.doc(billId).update(<String, dynamic>{
        'status': BillStatuses.lunas,
        'paidAt': Timestamp.fromDate(DateTime.now()),
      });
    } else {
      await _billsRef.doc(billId).update(<String, dynamic>{
        'status': BillStatuses.belumBayar,
        'paidAt': null,
      });
    }
  }

  // ===========================================================================
  // KELUHAN FASILITAS (COMPLAINTS)
  // ===========================================================================

  /// Memantau seluruh laporan keluhan (untuk Pemilik Kos), terbaru lebih dulu.
  Stream<List<ComplaintModel>> watchAllComplaints() {
    return _complaintsRef.snapshots().map((snapshot) {
      final items = snapshot.docs.map(ComplaintModel.fromFirestore).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  /// Memantau laporan keluhan milik penghuni tertentu.
  Stream<List<ComplaintModel>> watchTenantComplaints(String tenantUid) {
    return _complaintsRef
        .where('tenantUid', isEqualTo: tenantUid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(ComplaintModel.fromFirestore).toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  /// Penghuni membuat laporan keluhan baru berdasarkan kamar yang ditempati.
  Future<ComplaintModel> createComplaint({
    required UserModel resident,
    required String category,
    required String title,
    required String description,
    required String urgency,
  }) async {
    if (!resident.hasRoom) {
      throw const FirestoreServiceException(
        'Anda harus terhubung ke kamar terlebih dahulu sebelum mengirim keluhan.',
      );
    }

    final docRef = _complaintsRef.doc();
    final complaint = ComplaintModel(
      id: docRef.id,
      roomId: resident.roomId!,
      roomNumber: resident.roomNumber ?? '-',
      tenantUid: resident.uid,
      tenantName: resident.name,
      category: category.trim(),
      title: title.trim(),
      description: description.trim(),
      urgency: urgency,
      status: ComplaintStatuses.menunggu,
      createdAt: DateTime.now(),
    );
    await docRef.set(complaint.toMap());
    return complaint;
  }

  /// Pemilik kos memperbarui status penanganan keluhan (`menunggu`, `diproses`, `selesai`).
  Future<void> updateComplaintStatus({
    required String complaintId,
    required String newStatus,
  }) async {
    if (!ComplaintStatuses.values.contains(newStatus)) {
      throw const FirestoreServiceException('Status keluhan tidak valid.');
    }

    final isResolved = newStatus == ComplaintStatuses.selesai;
    await _complaintsRef.doc(complaintId).update(<String, dynamic>{
      'status': newStatus,
      'resolvedAt': isResolved ? Timestamp.fromDate(DateTime.now()) : null,
    });
  }

  // ===========================================================================
  // PENGUMUMAN / BROADCAST KOS (ANNOUNCEMENTS)
  // ===========================================================================

  /// Memantau pengumuman kos terbaru untuk ditampilkan ke pemilik dan penghuni.
  Stream<List<AnnouncementModel>> watchAnnouncements() {
    return _announcementsRef.snapshots().map((snapshot) {
      final list = snapshot.docs.map(AnnouncementModel.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Pemilik membuat pengumuman baru ke seluruh penghuni kos.
  Future<AnnouncementModel> createAnnouncement({
    required String title,
    required String message,
    required String category,
  }) async {
    final docRef = _announcementsRef.doc();
    final announcement = AnnouncementModel(
      id: docRef.id,
      title: title.trim(),
      message: message.trim(),
      category: category.trim(),
      createdAt: DateTime.now(),
    );
    await docRef.set(announcement.toMap());
    return announcement;
  }

  /// Pemilik menghapus pengumuman lama.
  Future<void> deleteAnnouncement(String announcementId) async {
    await _announcementsRef.doc(announcementId).delete();
  }
}
