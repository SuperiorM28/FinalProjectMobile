import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosku/core/constants/app_statuses.dart';
import 'package:kosku/core/constants/firestore_collections.dart';
import 'package:kosku/core/utils/currency_formatter.dart';
import 'package:kosku/core/utils/date_formatter.dart';
import 'package:kosku/main.dart';
import 'package:kosku/models/announcement_model.dart';
import 'package:kosku/models/bill_model.dart';
import 'package:kosku/models/complaint_model.dart';
import 'package:kosku/models/room_model.dart';
import 'package:kosku/models/user_model.dart';
import 'package:kosku/providers/auth_provider.dart';

void main() {
  group('Konstanta & Serialisasi Model Data KosKu', () {
    test('FirestoreCollections dan AppStatuses memiliki nilai resmi yang konsisten', () {
      expect(FirestoreCollections.users, 'users');
      expect(FirestoreCollections.rooms, 'rooms');
      expect(FirestoreCollections.bills, 'bills');
      expect(FirestoreCollections.complaints, 'complaints');
      expect(FirestoreCollections.announcements, 'announcements');

      expect(UserRoles.values, ['pemilik', 'penghuni']);
      expect(RoomStatuses.values, ['kosong', 'terisi', 'perbaikan']);
      expect(BillStatuses.values, ['belum_bayar', 'menunggu_verifikasi', 'lunas']);
      expect(ComplaintStatuses.values, ['menunggu', 'diproses', 'selesai']);
      expect(
        ComplaintUrgencies.values,
        ['rendah', 'sedang', 'tinggi', 'darurat'],
      );
    });

    test('UserModel mendukung fromMap, toMap, dan copyWith secara null-safe', () {
      const user = UserModel(
        uid: 'uid-001',
        name: 'Siti Aminah',
        email: 'siti@kosku.id',
        role: UserRoles.penghuni,
        roomId: 'room-a1',
        roomNumber: 'A-01',
      );

      final restored = UserModel.fromMap(user.toMap());
      expect(restored.uid, 'uid-001');
      expect(restored.role, UserRoles.penghuni);
      expect(restored.hasRoom, isTrue);

      final vacated = restored.copyWith(roomId: null, roomNumber: null);
      expect(vacated.hasRoom, isFalse);
    });

    test('RoomModel, BillModel, ComplaintModel, dan AnnouncementModel aman terhadap Timestamp & null', () {
      const room = RoomModel(
        id: 'room-a1',
        roomNumber: 'A-01',
        roomType: 'Deluxe',
        floor: 'Lantai 1',
        monthlyPrice: 1500000,
        status: RoomStatuses.kosong,
        inviteCode: '7H4K9P',
      );
      expect(RoomModel.fromMap(room.toMap()).monthlyPrice, 1500000);

      final bill = BillModel(
        id: 'bill-01',
        roomId: 'room-a1',
        roomNumber: 'A-01',
        tenantUid: 'uid-001',
        tenantName: 'Siti Aminah',
        month: '2026-12',
        amount: 1500000,
        dueDate: DateTime(2026, 12, 10),
        status: BillStatuses.belumBayar,
      );
      final billMap = bill.toMap();
      expect(billMap['dueDate'], isA<Timestamp>());
      expect(BillModel.fromMap(billMap).status, BillStatuses.belumBayar);

      final complaint = ComplaintModel(
        id: 'cmp-01',
        roomId: 'room-a1',
        roomNumber: 'A-01',
        tenantUid: 'uid-001',
        category: 'Listrik & Lampu',
        title: 'Lampu kamar mandi redup',
        description: 'Perlu penggantian bohlam',
        urgency: ComplaintUrgencies.sedang,
        status: ComplaintStatuses.menunggu,
        createdAt: DateTime(2026, 11, 29, 10, 30),
      );
      expect(
        ComplaintModel.fromMap(complaint.toMap()).urgency,
        ComplaintUrgencies.sedang,
      );

      final announcement = AnnouncementModel(
        id: 'ann-01',
        title: 'Perawatan Tandon Air',
        message: 'Air dimatikan sementara pukul 09.00 - 11.00.',
        category: 'Perawatan',
        createdAt: DateTime(2026, 11, 29),
      );
      expect(
        AnnouncementModel.fromMap(announcement.toMap()).category,
        'Perawatan',
      );
    });

    test('CurrencyFormatter dan DateFormatter memformat Bahasa Indonesia dengan tepat', () {
      expect(CurrencyFormatter.parseDigits('Rp 1.250.000'), 1250000);
      expect(DateFormatter.formatYearMonth('2026-12'), 'Desember 2026');
    });
  });

  testWidgets('KosKuApp menampilkan panduan setup saat terjadi kendala bootstrap Firebase',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseBootstrapErrorProvider.overrideWithValue(
            'Silakan jalankan flutterfire configure.',
          ),
        ],
        child: const KosKuApp(),
      ),
    );

    expect(find.text('Firebase Belum Dikonfigurasi'), findsOneWidget);
  });
}
