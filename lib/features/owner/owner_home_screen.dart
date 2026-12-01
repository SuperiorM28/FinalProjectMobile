import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zxing2/qrcode.dart' as zxing;

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../core/widgets/role_bottom_nav.dart';
import '../../models/bill_model.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';
import 'owner_announcement_dialog.dart';
import 'owner_bills_screen.dart';
import 'owner_complaints_screen.dart';
import 'owner_kos_settings_dialog.dart';
import 'owner_rooms_screen.dart';

/// Konfigurasi tipe kamar & harga pada sebuah properti kos.
class KosRoomTypeConfig {
  const KosRoomTypeConfig({
    required this.name,
    required this.count,
    required this.price,
    this.roomNumbers = '',
  });

  final String name;
  final int count;
  final int price;
  final String roomNumbers;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'name': name,
        'count': count,
        'price': price,
        'roomNumbers': roomNumbers,
      };

  factory KosRoomTypeConfig.fromMap(Map<String, dynamic> map) {
    return KosRoomTypeConfig(
      name: (map['name']?.toString() ?? 'Standard').trim(),
      count: (map['count'] is num) ? (map['count'] as num).toInt() : 0,
      price: (map['price'] is num) ? (map['price'] as num).toInt() : 0,
      roomNumbers: (map['roomNumbers']?.toString() ?? '').trim(),
    );
  }
}

/// Model representasi data properti kos pemilik.
class KosPropertyItem {
  const KosPropertyItem({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.totalRooms,
    required this.occupiedRooms,
    required this.monthlyRevenueText,
    required this.status,
    required this.statusColorType,
    this.isVerified = true,
    this.bannerColor = const Color(0xFF2563EB),
    this.imageAsset,
    this.roomTypes = const [],
  });

  final String id;
  final String name;
  final String type; // 'Putra', 'Khusus Putri', 'Campur'
  final String address;
  final int totalRooms;
  final int occupiedRooms;
  final String monthlyRevenueText;
  final String status; // 'Aktif Digunakan', '100% Penuh'
  final String statusColorType; // 'active', 'full'
  final bool isVerified;
  final Color bannerColor;
  final String? imageAsset;
  final List<KosRoomTypeConfig> roomTypes;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type,
        'address': address,
        'totalRooms': totalRooms,
        'occupiedRooms': occupiedRooms,
        'monthlyRevenueText': monthlyRevenueText,
        'status': status,
        'statusColorType': statusColorType,
        'isVerified': isVerified,
        'bannerColor': bannerColor.toARGB32(),
        'imageAsset': imageAsset,
        'roomTypes': roomTypes.map((r) => r.toMap()).toList(),
      };

  factory KosPropertyItem.fromMap(Map<String, dynamic> map) {
    final rawTypes = map['roomTypes'];
    final parsedTypes = rawTypes is List
        ? rawTypes
            .whereType<Map>()
            .map((e) => KosRoomTypeConfig.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <KosRoomTypeConfig>[];
    final rawColor = map['bannerColor'];
    return KosPropertyItem(
      id: (map['id']?.toString() ?? 'kos-1').trim(),
      name: (map['name']?.toString() ?? 'Kos Saya').trim(),
      type: (map['type']?.toString() ?? 'Campur').trim(),
      address: (map['address']?.toString() ?? '-').trim(),
      totalRooms:
          (map['totalRooms'] is num) ? (map['totalRooms'] as num).toInt() : 0,
      occupiedRooms: (map['occupiedRooms'] is num)
          ? (map['occupiedRooms'] as num).toInt()
          : 0,
      monthlyRevenueText:
          (map['monthlyRevenueText']?.toString() ?? 'Rp 0').trim(),
      status: (map['status']?.toString() ?? 'Aktif Digunakan').trim(),
      statusColorType: (map['statusColorType']?.toString() ?? 'active').trim(),
      isVerified: map['isVerified'] is bool ? map['isVerified'] as bool : true,
      bannerColor:
          rawColor is int ? Color(rawColor) : const Color(0xFF2563EB),
      imageAsset: (map['imageAsset']?.toString().startsWith('data:image/') ?? false)
          ? map['imageAsset']?.toString()
          : null,
      roomTypes: parsedTypes,
    );
  }
}

/// Kerangka layar utama khusus peran Pemilik Kos (`pemilik`).
class OwnerHomeScreen extends ConsumerStatefulWidget {
  const OwnerHomeScreen({
    super.key,
    required this.owner,
  });

  final UserModel owner;

  @override
  ConsumerState<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends ConsumerState<OwnerHomeScreen> {
  int _selectedTab = 0;
  final List<KosPropertyItem> _kosProperties = <KosPropertyItem>[];
  KosPropertyItem? _selectedProperty;
  bool _isLoadingKos = true;
  final Set<String> _autoBilledKeys = <String>{};

  Future<void> _ensureAutoMonthlyBills(
    List<RoomModel> rooms,
    List<BillModel> bills,
  ) async {
    final now = DateTime.now();
    final currentMonth =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
    final firestore = ref.read(firestoreServiceProvider);

    for (final room in rooms) {
      if (!room.isOccupied ||
          room.tenantUid == null ||
          room.tenantUid!.isEmpty) {
        continue;
      }
      final joinedAt = room.joinedAt ?? now;
      final billingDay = joinedAt.day.clamp(1, lastDayOfMonth);
      // Terbitkan otomatis saat memasuki atau melewati tanggal siklus masuk penghuni.
      if (now.day < billingDay) continue;

      final key = '${room.id}:$currentMonth';
      if (_autoBilledKeys.contains(key)) continue;

      final alreadyExists = bills.any(
        (b) =>
            b.roomId == room.id &&
            b.tenantUid == room.tenantUid &&
            b.month == currentMonth,
      );
      _autoBilledKeys.add(key);
      if (alreadyExists) continue;

      try {
        await firestore.createBill(
          room: room,
          month: currentMonth,
          amount: room.monthlyPrice,
          dueDate: DateTime(now.year, now.month, billingDay),
          paymentNote: 'Sewa bulanan otomatis • Siklus tanggal $billingDay',
        );
      } catch (_) {
        _autoBilledKeys.remove(key);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadOwnerKosProperties();
  }

  Future<void> _loadOwnerKosProperties() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.owner.uid)
          .get();
      final data = doc.data();
      final rawList = data?['kosProperties'];
      if (rawList is List) {
        final loaded = rawList
            .whereType<Map>()
            .map((e) => KosPropertyItem.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted) {
          setState(() {
            _kosProperties
              ..clear()
              ..addAll(loaded);
            _selectedProperty =
                _kosProperties.isNotEmpty ? _kosProperties.first : null;
            _isLoadingKos = false;
          });
        }
        // Bersihkan kamar lama tanpa kosId dan pastikan kamar dari properti kos sudah terbuat di Firestore.
        await _syncLegacyAndMissingRooms(loaded);
        return;
      }
    } catch (_) {
      // Tetap tampilkan layar onboarding jika gagal memuat atau belum ada kos.
    }
    if (mounted) {
      setState(() => _isLoadingKos = false);
    }
  }

  Future<void> _syncLegacyAndMissingRooms(List<KosPropertyItem> properties) async {
    try {
      final firestore = ref.read(firestoreServiceProvider);
      await firestore.deleteLegacyRoomsWithoutKosId();

      if (properties.isEmpty) return;
      final existingSnap =
          await FirebaseFirestore.instance.collection('rooms').get();
      final propNamesById = <String, String>{
        for (final p in properties) p.id: p.name,
      };
      final existingKosIds = <String>{};
      final backfillBatch = FirebaseFirestore.instance.batch();
      bool hasBackfill = false;

      for (final doc in existingSnap.docs) {
        final data = doc.data();
        final kId = data['kosId']?.toString().trim();
        if (kId != null && kId.isNotEmpty) {
          existingKosIds.add(kId);
          final expectedName = propNamesById[kId];
          final currentName = data['kosName']?.toString().trim();
          if (expectedName != null &&
              expectedName.isNotEmpty &&
              currentName != expectedName) {
            backfillBatch.update(doc.reference, {'kosName': expectedName});
            hasBackfill = true;
          }
        }
      }
      if (hasBackfill) {
        await backfillBatch.commit();
      }

      for (final prop in properties) {
        if (!existingKosIds.contains(prop.id) && prop.roomTypes.isNotEmpty) {
          await _createRoomsForProperty(prop);
        }
      }
    } catch (_) {
      // Abaikan error sinkronisasi latar belakang.
    }
  }

  List<({String roomNumber, String roomType, int monthlyPrice, String? floor})>
      _expandKosRoomEntries(KosPropertyItem kos) {
    final result =
        <({String roomNumber, String roomType, int monthlyPrice, String? floor})>[];
    int autoNum = 101;

    for (final cfg in kos.roomTypes) {
      if (cfg.count <= 0) continue;
      final parsedNumbers = <String>[];
      final raw = cfg.roomNumbers.trim();

      if (raw.isNotEmpty) {
        final rangeMatch = RegExp(r'^(\d+)\s*[-–]\s*(\d+)$').firstMatch(raw);
        if (rangeMatch != null) {
          final start = int.tryParse(rangeMatch.group(1)!) ?? 101;
          final end = int.tryParse(rangeMatch.group(2)!) ?? start;
          for (var n = start; n <= end && parsedNumbers.length < cfg.count; n++) {
            parsedNumbers.add('$n');
          }
        } else {
          for (final part in raw.split(RegExp(r'[,;\s]+'))) {
            final cleaned = part.trim();
            if (cleaned.isNotEmpty && parsedNumbers.length < cfg.count) {
              parsedNumbers.add(cleaned);
            }
          }
        }
      }

      while (parsedNumbers.length < cfg.count) {
        final candidate = '$autoNum';
        autoNum++;
        if (!parsedNumbers.contains(candidate) &&
            !result.any((e) => e.roomNumber == candidate)) {
          parsedNumbers.add(candidate);
        }
      }

      for (final numStr in parsedNumbers) {
        final firstDigit = int.tryParse(numStr.isNotEmpty ? numStr[0] : '1');
        final floorLabel = (firstDigit != null && firstDigit >= 1 && firstDigit <= 9)
            ? 'Lantai $firstDigit'
            : 'Lantai 1';
        result.add((
          roomNumber: numStr,
          roomType: cfg.name,
          monthlyPrice: cfg.price > 0 ? cfg.price : 1000000,
          floor: floorLabel,
        ));
      }
    }
    return result;
  }

  Future<void> _createRoomsForProperty(KosPropertyItem property) async {
    final entries = _expandKosRoomEntries(property);
    if (entries.isEmpty) return;
    await ref.read(firestoreServiceProvider).createRoomsBatch(
          kosId: property.id,
          kosName: property.name,
          entries: entries,
        );
  }

  Future<void> _persistKosProperties() async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.owner.uid)
          .update(<String, dynamic>{
        'kosProperties': _kosProperties.map((e) => e.toMap()).toList(),
      });
    } catch (_) {
      // Abaikan error persistensi sementara agar UI tetap responsif.
    }
  }

  void _onKosSelected(KosPropertyItem property) {
    setState(() {
      _selectedProperty = property;
    });
  }

  Future<void> _onKosAdded(KosPropertyItem newProperty) async {
    setState(() {
      _kosProperties.add(newProperty);
      _selectedProperty = newProperty;
    });
    await _persistKosProperties();
    try {
      await _createRoomsForProperty(newProperty);
    } catch (_) {
      // Tetap lanjut jika terjadi gangguan jaringan sementara.
    }
  }

  Future<void> _onKosUpdated(KosPropertyItem updatedProperty) async {
    setState(() {
      final index =
          _kosProperties.indexWhere((item) => item.id == updatedProperty.id);
      if (index != -1) {
        _kosProperties[index] = updatedProperty;
      }
      if (_selectedProperty?.id == updatedProperty.id) {
        _selectedProperty = updatedProperty;
      }
    });
    await _persistKosProperties();
    // Sinkronkan nama kos ke seluruh kamar milik kos ini di Firestore
    try {
      final snap = await FirebaseFirestore.instance
          .collection('rooms')
          .where('kosId', isEqualTo: updatedProperty.id)
          .get();
      if (snap.docs.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snap.docs) {
          batch.update(doc.reference, {'kosName': updatedProperty.name});
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  void _onKosDeleted(KosPropertyItem property) {
    setState(() {
      _kosProperties.removeWhere((item) => item.id == property.id);
      if (_selectedProperty?.id == property.id) {
        _selectedProperty =
            _kosProperties.isNotEmpty ? _kosProperties.first : null;
      }
    });
    _persistKosProperties();
  }

  void _openCreateFirstKosSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _RegisterKosFormSheet(
        onSaved: (newProperty) {
          Navigator.of(sheetContext).pop();
          _onKosAdded(newProperty);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Properti "${newProperty.name}" berhasil dibuat! Sekarang Anda bisa menambahkan kamar.',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingKos) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF1D4ED8)),
        ),
      );
    }

    final currentProperty = _selectedProperty;
    if (currentProperty == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${widget.owner.name}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Akun Pemilik Kos',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 17,
                        color: Color(0xFFDC2626),
                      ),
                      label: const Text(
                        'Keluar',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEFF6FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_home_work_rounded,
                          size: 34,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Buat Properti Kos Pertama Anda',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Daftarkan nama kos, alamat, dan tipe kos Anda terlebih dahulu. Setelah itu Anda dapat menambahkan unit kamar, menerbitkan tagihan, dan mengundang penghuni via kode QR.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0D47E1),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _openCreateFirstKosSheet,
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text(
                            'Daftarkan Kos Sekarang',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }

    final pendingBillsCount = ref.watch(ownerPendingBillsBadgeProvider);
    final activeComplaintsCount = ref.watch(ownerActiveComplaintsBadgeProvider);

    // Pantau kamar terisi & tagihan untuk penerbitan tagihan bulanan otomatis sesuai tanggal masuk.
    final roomsAsync = ref.watch(roomsStreamProvider);
    final billsAsync = ref.watch(ownerBillsStreamProvider);
    if (roomsAsync.hasValue && billsAsync.hasValue) {
      final loadedRooms = roomsAsync.value!;
      final loadedBills = billsAsync.value!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _ensureAutoMonthlyBills(loadedRooms, loadedBills);
        }
      });
    }

    final dashboardTab = _OwnerDashboardTab(
      owner: widget.owner,
      currentProperty: currentProperty,
      allProperties: _kosProperties,
      onKosSelected: _onKosSelected,
      onKosAdded: _onKosAdded,
      onKosUpdated: _onKosUpdated,
      onKosDeleted: _onKosDeleted,
      onNavigateTab: (index) => setState(() => _selectedTab = index),
    );

    final pages = <Widget>[
      dashboardTab,
      OwnerRoomsScreen(
        owner: widget.owner,
        kosId: currentProperty.id,
        kosName: currentProperty.name,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
        onEditProfile: () =>
            showOwnerEditProfileDialog(context, ref, widget.owner),
        onOpenKosSwitcher: () => dashboardTab.openSelectKosSheet(context),
        onOpenNotifications: () =>
            dashboardTab.openNotificationsSheet(context, ref),
      ),
      OwnerBillsScreen(
        owner: widget.owner,
        kosName: currentProperty.name,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
        onEditProfile: () =>
            showOwnerEditProfileDialog(context, ref, widget.owner),
        onOpenKosSwitcher: () => dashboardTab.openSelectKosSheet(context),
        onOpenNotifications: () =>
            dashboardTab.openNotificationsSheet(context, ref),
      ),
      OwnerComplaintsScreen(
        owner: widget.owner,
        kosName: currentProperty.name,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
        onEditProfile: () =>
            showOwnerEditProfileDialog(context, ref, widget.owner),
        onOpenKosSwitcher: () => dashboardTab.openSelectKosSheet(context),
        onOpenNotifications: () =>
            dashboardTab.openNotificationsSheet(context, ref),
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: IndexedStack(
        index: _selectedTab,
        children: pages,
      ),
      bottomNavigationBar: RoleBottomNav(
        role: UserRoles.pemilik,
        currentIndex: _selectedTab,
        pendingBillsCount: pendingBillsCount,
        activeComplaintsCount: activeComplaintsCount,
        onDestinationSelected: (index) {
          setState(() {
            _selectedTab = index;
          });
        },
      ),
    );
  }
}

class _OwnerDashboardTab extends ConsumerWidget {
  const _OwnerDashboardTab({
    required this.owner,
    required this.currentProperty,
    required this.allProperties,
    required this.onKosSelected,
    required this.onKosAdded,
    required this.onKosUpdated,
    required this.onKosDeleted,
    required this.onNavigateTab,
  });

  final UserModel owner;
  final KosPropertyItem currentProperty;
  final List<KosPropertyItem> allProperties;
  final ValueChanged<KosPropertyItem> onKosSelected;
  final ValueChanged<KosPropertyItem> onKosAdded;
  final ValueChanged<KosPropertyItem> onKosUpdated;
  final ValueChanged<KosPropertyItem> onKosDeleted;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allRooms = ref.watch(roomsStreamProvider).asData?.value ?? const [];
    final rooms =
        allRooms.where((r) => r.kosId == currentProperty.id).toList();
    final bills = ref.watch(ownerBillsStreamProvider).asData?.value ?? const [];
    final complaints =
        ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const [];

    final totalRooms = rooms.length;
    final occupiedRooms =
        rooms.where((r) => r.status == RoomStatuses.terisi).toList();
    final occupiedCount = occupiedRooms.length;
    final emptyCount =
        rooms.where((r) => r.status == RoomStatuses.kosong).length;
    final maintenanceCount =
        rooms.where((r) => r.status == RoomStatuses.perbaikan).length;

    final occupancyRatio =
        totalRooms > 0 ? (occupiedCount / totalRooms).clamp(0.0, 1.0) : 0.0;
    final occupancyPercent = (occupancyRatio * 100).round();

    // Perhitungan Keuangan
    final paidBills =
        bills.where((b) => b.status == BillStatuses.lunas).toList();
    final totalIncome = paidBills.fold<int>(0, (acc, b) => acc + b.amount);
    final displayIncomeStr = CurrencyFormatter.formatCompactRupiah(totalIncome);

    final unpaidBills =
        bills.where((b) => b.status == BillStatuses.belumBayar).toList();
    final totalUnpaid = unpaidBills.fold<int>(0, (acc, b) => acc + b.amount);
    final displayUnpaidStr = CurrencyFormatter.formatCompactRupiah(totalUnpaid);
    final unpaidPenghuniCount = unpaidBills
        .map((b) => b.tenantUid.isNotEmpty ? b.tenantUid : b.roomId)
        .toSet()
        .length;

    // Keluhan
    final activeComplaints =
        complaints.where((c) => c.status != ComplaintStatuses.selesai).toList();
    final urgentComplaints = activeComplaints
        .where((c) =>
            c.urgency == ComplaintUrgencies.darurat ||
            c.urgency == ComplaintUrgencies.tinggi)
        .toList();
    final activeTicketsCount = activeComplaints.length;
    final urgentTicketsCount = urgentComplaints.length;

    // Tindakan Cepat (Menunggu Verifikasi & Keluhan Aktif)
    final pendingVerifyBills = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .toList();
    final urgentActionsCount =
        pendingVerifyBills.length + activeComplaints.length;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(roomsStreamProvider);
          ref.invalidate(ownerBillsStreamProvider);
          ref.invalidate(ownerComplaintsStreamProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 1. Header (Kost Griya H... + Ganti Kos Pill, Lonceng Notif, Avatar Profil)
            _buildTopHeader(context, ref),
            const SizedBox(height: 14),

            // 2. Banner Kost Griya Harmoni & Lihat QR / Undangan
            _buildKosHeroCard(
              context,
              ref,
              rooms: rooms,
              totalRooms: totalRooms,
              occupiedCount: occupiedCount,
            ),
            const SizedBox(height: 14),

            // 3. Grid 2x2 Metric Cards
            _buildMetricsGrid(
              displayIncomeStr: displayIncomeStr,
              displayUnpaidStr: displayUnpaidStr,
              unpaidPenghuniCount: unpaidPenghuniCount,
              occupancyRatio: occupancyRatio,
              occupancyPercent: occupancyPercent,
              occupiedCount: occupiedCount,
              totalRooms: totalRooms,
              activeTicketsCount: activeTicketsCount,
              urgentTicketsCount: urgentTicketsCount,
            ),
            const SizedBox(height: 20),

            // 4. Aksi Cepat (Tambah Kamar, Kirim Broadcast)
            _buildQuickActions(context, ref),
            const SizedBox(height: 22),

            // 5. Perlu Tindakan Cepat
            _buildUrgentActionsSection(
              context,
              ref,
              pendingBills: pendingVerifyBills,
              urgentComplaints: activeComplaints,
              urgentCount: urgentActionsCount,
            ),
            const SizedBox(height: 22),

            // 6. Status Kamar Terkini
            _buildRecentRoomStatusSection(
              context,
              rooms: rooms,
              occupiedCount: occupiedCount,
              emptyCount: emptyCount,
              maintenanceCount: maintenanceCount,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // 1. Header Bagian Atas
  Widget _buildTopHeader(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        // Icon Gedung Kos Biru
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.domain_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Dropdown Kos & Sub-pill Ganti Kos
        Expanded(
          child: InkWell(
            onTap: () => openSelectKosSheet(context),
            borderRadius: BorderRadius.circular(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        currentProperty.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${allProperties.length} Kos',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.swap_horiz_rounded,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      'Ganti Kos',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Lonceng Notifikasi (titik merah hanya muncul jika ada notifikasi baru)
        IconButton(
          onPressed: () => openNotificationsSheet(context, ref),
          tooltip: 'Notifikasi',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: Color(0xFF475569),
              ),
              if (ref.watch(ownerHasUnreadNotificationProvider))
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDC2626),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Avatar Profil Pemilik
        OwnerProfileMenuButton(
          owner: owner,
          onEditProfile: () => showOwnerEditProfileDialog(context, ref, owner),
        ),
      ],
    );
  }

  // Pop-up Bottom Sheet Notifikasi (Pembayaran & Keluhan)
  void openNotificationsSheet(BuildContext context, WidgetRef ref) {
    final sig = ref.read(ownerNotificationSignatureProvider);
    ref.read(ownerSeenNotificationProvider.notifier).markSeen(sig);
    final bills = ref.read(ownerBillsStreamProvider).asData?.value ?? const [];
    final complaints =
        ref.read(ownerComplaintsStreamProvider).asData?.value ?? const [];

    final List<_OwnerNotificationItem> items = [];

    // 1. Notifikasi Pembayaran Menunggu Verifikasi
    final pendingBills = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .toList();
    for (final b in pendingBills) {
      items.add(
        _OwnerNotificationItem(
          type: 'pembayaran',
          title: 'Pembayaran Masuk • Kamar ${b.roomNumber}',
          subtitle:
              '${b.tenantName ?? 'Penghuni'} mengirim bukti bayar ${CurrencyFormatter.formatRupiah(b.amount)} (${b.month}).',
          timeLabel: 'Baru saja',
          badgeLabel: 'Perlu Verifikasi',
          isUrgent: false,
          targetTab: 2,
        ),
      );
    }

    // 2. Notifikasi Keluhan Aktif
    final activeComplaints =
        complaints.where((c) => c.status != ComplaintStatuses.selesai).toList();
    for (final c in activeComplaints) {
      final isDarurat = c.urgency == ComplaintUrgencies.darurat ||
          c.urgency == ComplaintUrgencies.tinggi;
      items.add(
        _OwnerNotificationItem(
          type: 'keluhan',
          title: 'Keluhan • Kamar ${c.roomNumber} (${c.tenantName ?? 'Penghuni'})',
          subtitle: '${c.title} — ${c.description}',
          timeLabel: 'Aktif',
          badgeLabel: isDarurat ? 'Darurat' : 'Keluhan',
          isUrgent: isDarurat,
          targetTab: 3,
        ),
      );
    }

    String selectedFilter = 'semua';

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifikasi',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (sheetContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (stateContext, setSheetState) {
            final filtered = selectedFilter == 'semua'
                ? items
                : items.where((i) => i.type == selectedFilter).toList();

            return Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.72,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                          child: Row(
                            children: [
                              const Text(
                                'Notifikasi',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${items.length} Baru',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.close, size: 20),
                                color: const Color(0xFF64748B),
                                onPressed: () => Navigator.pop(sheetContext),
                              ),
                            ],
                          ),
                        ),

                        // Filter Chips: Semua, Pembayaran, Keluhan
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
                          child: Row(
                            children: [
                              ('semua', 'Semua'),
                              ('pembayaran', 'Pembayaran'),
                              ('keluhan', 'Keluhan'),
                            ].map((entry) {
                              final key = entry.$1;
                              final label = entry.$2;
                              final isSel = selectedFilter == key;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () =>
                                      setSheetState(() => selectedFilter = key),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSel
                                          ? const Color(0xFF1D4ED8)
                                          : const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSel
                                            ? Colors.white
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const Divider(height: 1, color: Color(0xFFE2E8F0)),

                        // Daftar Notifikasi
                        Flexible(
                          child: filtered.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Text(
                                    'Belum ada notifikasi pada kategori ini.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final notif = filtered[index];
                                    final isPayment =
                                        notif.type == 'pembayaran';

                                    return InkWell(
                                      onTap: () {
                                        Navigator.pop(sheetContext);
                                        onNavigateTab(notif.targetTab);
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: notif.isUrgent
                                                ? const Color(0xFFFECACA)
                                                : const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: isPayment
                                                    ? const Color(0xFFEFF6FF)
                                                    : (notif.isUrgent
                                                        ? const Color(
                                                            0xFFFEE2E2)
                                                        : const Color(
                                                            0xFFFFF7ED)),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                isPayment
                                                    ? Icons.payments_outlined
                                                    : Icons
                                                        .report_problem_outlined,
                                                size: 20,
                                                color: isPayment
                                                    ? const Color(0xFF2563EB)
                                                    : (notif.isUrgent
                                                        ? const Color(
                                                            0xFFDC2626)
                                                        : const Color(
                                                            0xFFEA580C)),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          notif.title,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Color(
                                                                0xFF1E293B),
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: isPayment
                                                              ? const Color(
                                                                  0xFFDBEAFE)
                                                              : (notif.isUrgent
                                                                  ? const Color(
                                                                      0xFFDC2626)
                                                                  : const Color(
                                                                      0xFFFFEDD5)),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        child: Text(
                                                          notif.badgeLabel,
                                                          style: TextStyle(
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: isPayment
                                                                ? const Color(
                                                                    0xFF1D4ED8)
                                                                : (notif.isUrgent
                                                                    ? Colors
                                                                        .white
                                                                    : const Color(
                                                                        0xFFEA580C)),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    notif.subtitle,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF64748B),
                                                      height: 1.35,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        notif.timeLabel,
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color:
                                                              Color(0xFF94A3B8),
                                                        ),
                                                      ),
                                                      Text(
                                                        isPayment
                                                            ? 'Lihat Tagihan >'
                                                            : 'Lihat Keluhan >',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF2563EB),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),

                        // Handle bar di bawah panel
                        Container(
                          margin: const EdgeInsets.only(top: 4, bottom: 10),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  // 2. Hero Card Info Kos & Tombol QR Code
  Widget _buildKosHeroCard(
    BuildContext context,
    WidgetRef ref, {
    required List<RoomModel> rooms,
    required int totalRooms,
    required int occupiedCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              // Icon Rumah / Gedung
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.home_work_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),

              // Info Kos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentProperty.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kapasitas: $totalRooms Kamar • ${allProperties.indexOf(currentProperty) + 1} dari ${allProperties.length} Aktif',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // Badge Mode Pemilik
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0EDFE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 13,
                      color: Color(0xFF2563EB),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Mode Pemilik',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sub-Box Putih: Undang Cepat & Tombol QR
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 22,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Undang Cepat',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Scan QR atau bagikan kode',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: () => _showSelectRoomQRSheet(context, ref, rooms),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_2_rounded, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Lihat QR & Pilih Kamar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Grid 2x2 Metric Cards
  Widget _buildMetricsGrid({
    required String displayIncomeStr,
    required String displayUnpaidStr,
    required int unpaidPenghuniCount,
    required double occupancyRatio,
    required int occupancyPercent,
    required int occupiedCount,
    required int totalRooms,
    required int activeTicketsCount,
    required int urgentTicketsCount,
  }) {
    return Column(
      children: [
        Row(
          children: [
            // Card 1: Pemasukan Bulan Ini
            Expanded(
              child: _MetricCard(
                icon: Icons.payments_outlined,
                iconColor: const Color(0xFF2563EB),
                iconBgColor: const Color(0xFFEFF6FF),
                badgeText: null,
                badgeBgColor: const Color(0xFFEFF6FF),
                badgeTextColor: const Color(0xFF2563EB),
                title: 'Pemasukan Bulan Ini',
                valueText: displayIncomeStr,
                onTap: () => onNavigateTab(2),
              ),
            ),
            const SizedBox(width: 12),

            // Card 2: Tunggakan Tertunda
            Expanded(
              child: _MetricCard(
                icon: Icons.receipt_long_outlined,
                iconColor: const Color(0xFFDC2626),
                iconBgColor: const Color(0xFFFEF2F2),
                badgeText: '$unpaidPenghuniCount Penghuni',
                badgeBgColor: const Color(0xFFFEE2E2),
                badgeTextColor: const Color(0xFFDC2626),
                title: 'Tunggakan Tertunda',
                valueText: displayUnpaidStr,
                valueColor: const Color(0xFFDC2626),
                onTap: () => onNavigateTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Card 3: Tingkat Okupansi
            Expanded(
              child: _MetricCard(
                icon: Icons.bed_outlined,
                iconColor: const Color(0xFF2563EB),
                iconBgColor: const Color(0xFFEFF6FF),
                badgeText: '$occupancyPercent%',
                badgeBgColor: const Color(0xFFEFF6FF),
                badgeTextColor: const Color(0xFF2563EB),
                title: 'Tingkat Okupansi',
                valueText: '$occupiedCount / $totalRooms Kamar',
                bottomWidget: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: occupancyRatio,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor:
                          const AlwaysStoppedAnimation(Color(0xFF2563EB)),
                    ),
                  ),
                ),
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 12),

            // Card 4: Keluhan Aktif
            Expanded(
              child: _MetricCard(
                icon: Icons.support_agent_outlined,
                iconColor: const Color(0xFF0D9488),
                iconBgColor: const Color(0xFFF0FDFA),
                badgeText: null,
                badgeBgColor: const Color(0xFFCCFBF1),
                badgeTextColor: const Color(0xFF0F766E),
                title: 'Keluhan Aktif',
                valueText: '$activeTicketsCount Tiket',
                subtitleText: '$urgentTicketsCount butuh penugasan',
                onTap: () => onNavigateTab(3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 4. Aksi Cepat
  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Aksi Cepat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            Text(
              'Pintasan Rutin',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Tambah Kamar
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_home_work_rounded,
                iconBgColor: const Color(0xFF2563EB),
                iconColor: Colors.white,
                title: 'Tambah Kamar',
                subtitle: 'Unit / Fasilitas',
                onTap: () => showOwnerAddOrEditRoomDialog(
                  context,
                  ref,
                  kosId: currentProperty.id,
                  kosName: currentProperty.name,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Kirim Broadcast
            Expanded(
              child: _QuickActionButton(
                icon: Icons.mark_email_unread_outlined,
                iconBgColor: const Color(0xFFDBEAFE),
                iconColor: const Color(0xFF2563EB),
                title: 'Kirim Broadc...',
                subtitle: 'Pemberitahuan',
                onTap: () => showOwnerCreateAnnouncementDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Tata Tertib Kos
            Expanded(
              child: _QuickActionButton(
                icon: Icons.gavel_rounded,
                iconBgColor: const Color(0xFFECFDF5),
                iconColor: const Color(0xFF0F766E),
                title: 'Tata Tertib',
                subtitle: 'Aturan Kos',
                onTap: () => showOwnerKosSettingsDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                  initialTab: 0,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Kontak & Darurat
            Expanded(
              child: _QuickActionButton(
                icon: Icons.contact_phone_outlined,
                iconBgColor: const Color(0xFFFEF2F2),
                iconColor: const Color(0xFFDC2626),
                title: 'Kontak Darurat',
                subtitle: 'Pemilik & Admin',
                onTap: () => showOwnerKosSettingsDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                  initialTab: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 5. Perlu Tindakan Cepat (Menunggu Verifikasi & Keluhan Darurat)
  Widget _buildUrgentActionsSection(
    BuildContext context,
    WidgetRef ref, {
    required List<BillModel> pendingBills,
    required List<ComplaintModel> urgentComplaints,
    required int urgentCount,
  }) {
    final hasPendingBill = pendingBills.isNotEmpty;
    final firstPendingBill = hasPendingBill ? pendingBills.first : null;

    final hasUrgentComplaint = urgentComplaints.isNotEmpty;
    final firstUrgentComplaint =
        hasUrgentComplaint ? urgentComplaints.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.support_agent_outlined,
              color: Color(0xFF0D47E1),
              size: 20,
            ),
            SizedBox(width: 6),
            Text(
              'Keluhan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (!hasPendingBill && !hasUrgentComplaint)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: Color(0xFF15803D),
                  size: 24,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Semua Terkendali',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Belum ada bukti bayar menunggu verifikasi atau keluhan aktif saat ini.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else ...[
          if (hasPendingBill) ...[
            // Action Item 1: Bukti Pembayaran Menunggu Verifikasi
            _buildPaymentActionCard(
              context,
              ref,
              pendingBill: firstPendingBill,
            ),
            if (hasUrgentComplaint) const SizedBox(height: 12),
          ],
          if (hasUrgentComplaint)
            // Action Item 2: Keluhan Aktif
            _buildComplaintActionCard(
              context,
              ref,
              complaint: firstUrgentComplaint,
            ),
        ],
      ],
    );
  }

  // Card Verifikasi Pembayaran
  Widget _buildPaymentActionCard(
    BuildContext context,
    WidgetRef ref, {
    BillModel? pendingBill,
  }) {
    final roomNumber = pendingBill?.roomNumber ?? '204';
    final tenantName = pendingBill?.tenantName ?? 'Andi Pratama';
    final amountText = pendingBill != null
        ? CurrencyFormatter.formatRupiah(pendingBill.amount)
        : 'Rp 1.500.000';
    final noteText =
        pendingBill?.paymentNote ?? 'Transfer Bank BCA • $amountText';
    final fileName = 'BCA_Trf_${roomNumber}_${tenantName.split(' ').first}.jpg';
    final periodText = pendingBill != null
        ? 'Sewa Periode ${pendingBill.month}'
        : 'Sewa Periode Nov - Des 2024';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: Color(0xFF2563EB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamar $roomNumber • $tenantName',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      noteText,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => onNavigateTab(2),
                tooltip: 'Lihat Detail Tagihan',
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Inner preview box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              children: [
                // Thumbnail Struk
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                    image: pendingBill?.proofUrl != null
                        ? DecorationImage(
                            image: NetworkImage(pendingBill!.proofUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: pendingBill?.proofUrl == null
                      ? const Center(
                          child: Icon(
                            Icons.receipt_long_rounded,
                            color: Color(0xFF64748B),
                            size: 22,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        periodText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  '14 menit lalu',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action Buttons: Tolak & Selesai / Verifikasi
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    if (pendingBill != null) {
                      await ref
                          .read(billsControllerProvider.notifier)
                          .verifyBillPayment(
                              billId: pendingBill.id, approve: false);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pembayaran ditolak.')),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Tolak',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (pendingBill != null) {
                      await ref
                          .read(billsControllerProvider.notifier)
                          .verifyBillPayment(
                              billId: pendingBill.id, approve: true);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Pembayaran berhasil diverifikasi (Lunas)!'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text(
                    'Selesai',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Card Keluhan Darurat
  Widget _buildComplaintActionCard(
    BuildContext context,
    WidgetRef ref, {
    ComplaintModel? complaint,
  }) {
    final roomNumber = complaint?.roomNumber ?? '102';
    final tenantName = complaint?.tenantName ?? 'Rina S.';
    final titleText = complaint?.title ?? 'AC Kamar Mati & Meneteskan Air';
    final descText = complaint?.description ??
        'Air AC menetes deras ke kasur sejak jam 2 malam, unit outdoor bunyi berdengung...';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.home_repair_service_outlined,
                  color: Color(0xFFEA580C),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Kamar $roomNumber • $tenantName',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      titleText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Detail box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.ac_unit_rounded,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '"$descText"',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF475569),
                      fontStyle: FontStyle.italic,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action Button: Selesai
          ElevatedButton.icon(
            onPressed: () async {
              if (complaint != null) {
                await ref
                    .read(complaintsControllerProvider.notifier)
                    .updateComplaintStatus(
                      complaintId: complaint.id,
                      newStatus: ComplaintStatuses.selesai,
                    );
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Keluhan berhasil ditandai selesai!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.check_circle_outline, size: 17),
            label: const Text(
              'Selesai',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 6. Status Kamar Terkini
  Widget _buildRecentRoomStatusSection(
    BuildContext context, {
    required List<RoomModel> rooms,
    required int occupiedCount,
    required int emptyCount,
    required int maintenanceCount,
  }) {
    // Siapkan daftar display
    final displayRooms = <_RoomDisplayItem>[];
    if (rooms.isNotEmpty) {
      for (final r in rooms.take(4)) {
        displayRooms.add(
          _RoomDisplayItem(
            roomNumber: r.roomNumber,
            title: r.isOccupied
                ? (r.tenantName ?? 'Terisi')
                : (r.isAvailable ? 'Siap Dihuni' : 'Pengecatan Ulang'),
            subtitle: '${r.floor ?? 'Lantai 1'} • Tipe ${r.roomType}',
            status: r.status,
          ),
        );
      }
    } else {
      displayRooms.addAll([
        const _RoomDisplayItem(
          roomNumber: '101',
          title: 'Budi Hartanto',
          subtitle: 'Lantai 1 • Tipe Standard',
          status: RoomStatuses.terisi,
        ),
        const _RoomDisplayItem(
          roomNumber: '103',
          title: 'Siap Dihuni',
          subtitle: 'Lantai 1 • Tipe Deluxe',
          status: RoomStatuses.kosong,
        ),
        const _RoomDisplayItem(
          roomNumber: '201',
          title: 'Pengecatan Ulang',
          subtitle: 'Lantai 2 • Maintenance',
          status: RoomStatuses.perbaikan,
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Status Kamar Terkini',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            InkWell(
              onTap: () => onNavigateTab(1),
              borderRadius: BorderRadius.circular(4),
              child: const Row(
                children: [
                  Text(
                    'Lihat Semua',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...displayRooms.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildRoomStatusCard(item),
          ),
        ),
      ],
    );
  }

  Widget _buildRoomStatusCard(_RoomDisplayItem item) {
    Color badgeBg;
    Color badgeText;
    String label;

    switch (item.status) {
      case RoomStatuses.terisi:
        badgeBg = const Color(0xFFDBEAFE);
        badgeText = const Color(0xFF1D4ED8);
        label = 'Terisi';
        break;
      case RoomStatuses.kosong:
        badgeBg = const Color(0xFFE0F2FE);
        badgeText = const Color(0xFF0369A1);
        label = 'Kosong';
        break;
      case RoomStatuses.perbaikan:
      default:
        badgeBg = const Color(0xFFEDE9FE);
        badgeText = const Color(0xFF6D28D9);
        label = 'Perbaikan';
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          // Box Nomor Kamar Biru Muda
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              item.roomNumber,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563EB),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Detail Penghuni / Kamar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Badge Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: badgeText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // POPUP 1: PROPERTI KOS SAYA (Gambar 1)
  // -------------------------------------------------------------
  void openSelectKosSheet(BuildContext parentContext) {
    showModalBottomSheet<void>(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetStateContext, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.88,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (draggableContext, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header Popup
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
                    child: Row(
                      children: [
                        const Text(
                          'Properti Kos Saya',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${allProperties.length} Kos Aktif',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          color: const Color(0xFF64748B),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                  ),

                  // Subtitle
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Kelola operasional dan beralih dashboard antar kos Anda dengan satu ketukan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Daftar Properti Kos
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: allProperties.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final property = allProperties[index];
                        final isActive = property.id == currentProperty.id;

                        return _buildPropertyItemCard(
                          sheetContext,
                          parentContext: parentContext,
                          property: property,
                          isActive: isActive,
                          onEdit: () async {
                            final updated =
                                await showModalBottomSheet<KosPropertyItem>(
                              context: sheetContext,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (editSheetContext) {
                                return _RegisterKosFormSheet(
                                  initialProperty: property,
                                  onSaved: (kos) =>
                                      Navigator.pop(editSheetContext, kos),
                                );
                              },
                            );
                            if (updated != null) {
                              onKosUpdated(updated);
                              setSheetState(() {});
                              if (parentContext.mounted) {
                                ScaffoldMessenger.of(parentContext)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Perubahan ${updated.name} berhasil disimpan.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          onDelete: () async {
                            final confirmed = await showDialog<bool>(
                              context: sheetContext,
                              builder: (confirmContext) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  'Hapus Properti Kos?',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                content: Text(
                                  'Apakah Anda yakin ingin menghapus "${property.name}" dari daftar properti Anda?',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmContext, false),
                                    child: const Text('Batal'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmContext, true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC2626),
                                    ),
                                    child: const Text('Hapus'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              onKosDeleted(property);
                              setSheetState(() {});
                              if (parentContext.mounted) {
                                ScaffoldMessenger.of(parentContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${property.name} berhasil dihapus.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
                  ),

                  // Tombol + Daftarkan Kos Baru & Footer Bantuan
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _showRegisterNewKosSheet(parentContext);
                          },
                          icon: const Icon(
                            Icons.domain_add_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text(
                            '+ Daftarkan Kos Baru',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D4ED8),
                            minimumSize: const Size(double.infinity, 46),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
              },
            );
          },
        );
      },
    );
  }

  // Item Kartu Properti di Popup 1
  Widget _buildPropertyItemCard(
    BuildContext sheetContext, {
    required BuildContext parentContext,
    required KosPropertyItem property,
    required bool isActive,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    // Style aktif vs tidak aktif
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
          width: isActive ? 1.6 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? const Color(0xFF2563EB).withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D4ED8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, size: 12, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Aktif Digunakan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: property.type.contains('Putri')
                        ? const Color(0xFFFCE7F3)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        property.type.contains('Putri')
                            ? Icons.female_rounded
                            : Icons.people_outline,
                        size: 12,
                        color: property.type.contains('Putri')
                            ? const Color(0xFFBE185D)
                            : const Color(0xFF2563EB),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        property.type,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: property.type.contains('Putri')
                              ? const Color(0xFFBE185D)
                              : const Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ),

              // Status Sebelah Kanan
              if (isActive)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: Color(0xFF2563EB)),
                    SizedBox(width: 4),
                    Text(
                      'Sedang Dibuka',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: property.statusColorType == 'full'
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    property.status,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: property.statusColorType == 'full'
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF0369A1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Konten Tengah (Thumbnail + Nama + Sub-card)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail Foto Kos Asli (atau ikon properti jika belum unggah foto)
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Builder(
                  builder: (_) {
                    final bytes =
                        ImageProofHelper.decodeDataUri(property.imageAsset);
                    if (bytes != null) {
                      return Image.memory(bytes, fit: BoxFit.cover);
                    }
                    return Center(
                      child: Icon(
                        property.type.contains('Putri')
                            ? Icons.apartment_rounded
                            : (property.type == 'Campur'
                                ? Icons.villa_rounded
                                : Icons.home_work_rounded),
                        color: property.bannerColor,
                        size: 32,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Detail Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            property.address,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Sub-box Info Kamar Saja
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.bed_outlined,
                            size: 15,
                            color: Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Kamar:',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${property.totalRooms} Kamar',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tombol Bawah (Aktif vs Pilih Properti)
          if (isActive)
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 14,
                  color: Color(0xFF0D9488),
                ),
                const SizedBox(width: 4),
                const Text(
                  'Terverifikasi Resmi',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: Color(0xFFB45309),
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Edit',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      onKosSelected(property);
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text('Beralih ke ${property.name}'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.swap_horiz_rounded,
                      size: 15,
                      color: Color(0xFF1D4ED8),
                    ),
                    label: const Text(
                      'Pilih Properti',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEFF6FF),
                      elevation: 0,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: Color(0xFFB45309),
                  ),
                  label: const Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFEF3C7),
                    elevation: 0,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 15,
                    color: Color(0xFFDC2626),
                  ),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFEE2E2),
                    elevation: 0,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // POPUP 2: DAFTRARKAN KOS BARU (Gambar 2)
  // -------------------------------------------------------------
  Future<void> _showRegisterNewKosSheet(BuildContext context) async {
    final newKos = await showModalBottomSheet<KosPropertyItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (registerSheetContext) {
        return _RegisterKosFormSheet(
          onSaved: (kos) => Navigator.pop(registerSheetContext, kos),
        );
      },
    );

    if (newKos != null && context.mounted) {
      onKosAdded(newKos);
      _showRegistrationSuccessDialog(context, newKos);
    }
  }

  // -------------------------------------------------------------
  // POPUP 3: KONFIRMASI PENDAFTARAN BERHASIL (Gambar 3)
  // -------------------------------------------------------------
  void _showRegistrationSuccessDialog(
    BuildContext context,
    KosPropertyItem newKos,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tombol Close di Pojok Kanan
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    color: const Color(0xFF94A3B8),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(dialogContext),
                  ),
                ),

                // Icon Centang Hijau Berpendar
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFF059669),
                      child: Icon(Icons.check, color: Colors.white, size: 24),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Badge Properti Aktif
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline, size: 12, color: Color(0xFF059669)),
                      SizedBox(width: 4),
                      Text(
                        'PROPERTI AKTIF',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF059669),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Judul & Subtitle
                const Text(
                  'Pendaftaran Kos Berhasil!',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Properti kos Anda telah terdaftar dan siap dikelola.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // Kartu Ringkasan Properti Baru
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F6FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDBEAFE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              newKos.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Tipe ${newKos.type}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              newKos.address,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFDBEAFE)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kapasitas Baru:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF475569),
                            ),
                          ),
                          Text(
                            '${newKos.totalRooms} Kamar Siap Sewa',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Tombol Selesai
                ElevatedButton(
                  onPressed: () {
                    onKosSelected(newKos);
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Dashboard beralih ke ${newKos.name}'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Selesai',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Pop-up: Scan QR & Pilih Kamar Penghuni
  void _showSelectRoomQRSheet(
    BuildContext context,
    WidgetRef ref,
    List<RoomModel> rooms,
  ) {
    final availableRooms = rooms
        .where((r) => r.status == RoomStatuses.kosong)
        .map(
          (r) => _QrRoomOption(
            roomNumber: r.roomNumber,
            floorLabel: '${r.floor ?? 'Lantai 1'} • Siap Huni',
            specLabel: 'Tipe ${r.roomType} • AC, KM Dalam',
            monthlyPrice: r.monthlyPrice,
            inviteCode: r.inviteCode ?? 'KOS-${r.roomNumber}',
          ),
        )
        .toList();

    if (availableRooms.isEmpty) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Belum Ada Kamar Kosong',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Tambahkan kamar berstatus Kosong terlebih dahulu di menu Kamar agar kode QR undangan tersedia untuk penghuni.',
            style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                onNavigateTab(1);
              },
              child: const Text('Buka Menu Kamar'),
            ),
          ],
        ),
      );
      return;
    }

    final displayOptions = availableRooms;

    int selectedIndex = 0;
    DateTime startDate = DateTime.now();
    bool autoGenerateFirstBill = true;

    const monthsShort = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    String formatShortDate(DateTime dt) =>
        '${dt.day} ${monthsShort[dt.month - 1]} ${dt.year}';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (stateContext, setDialogState) {
            final selectedRoom = displayOptions[selectedIndex];

            return Dialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.86,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Close button top right
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 14, 0),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: InkWell(
                          onTap: () => Navigator.of(dialogContext).pop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),

                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Top QR Icon Circle
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.qr_code_scanner_rounded,
                                color: Color(0xFF2563EB),
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Title & Subtitle
                            const Text(
                              'Scan QR & Pilih Kamar Penghuni',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1E293B),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Minta calon penghuni scan QR code, lalu pilihkan unit kamar untuk calon penghuni.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                                height: 1.35,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),

                            // QR Card dengan Badge Rumah di Tengah
                            InkWell(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(text: selectedRoom.inviteCode),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Kode undangan Kamar ${selectedRoom.roomNumber} (${selectedRoom.inviteCode}) disalin!',
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: 158,
                                height: 158,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox.expand(
                                      child: CustomPaint(
                                        painter: _MockQrCodePainter(
                                          data:
                                              'KOSKU:ROOM:${selectedRoom.inviteCode}',
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2563EB),
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.home_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Badge Siap di-scan penghuni
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: Color(0xFF0D9488),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Siap di-scan penghuni',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Kotak Kode Undangan (mengikuti kamar yang dipilih)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F6FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFDBEAFE),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Kode Undangan Kamar',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          selectedRoom.inviteCode,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1D4ED8),
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () {
                                      Clipboard.setData(
                                        ClipboardData(
                                          text: selectedRoom.inviteCode,
                                        ),
                                      );
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Kode undangan ${selectedRoom.inviteCode} disalin!',
                                          ),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1D4ED8),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.copy_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Salin',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Header Pilih Unit Kamar Tersedia
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pilih Unit Kamar Tersedia',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDBEAFE),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${displayOptions.length} Kamar Kosong',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1D4ED8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Daftar Kartu Unit Kamar (Radio Selectable)
                            ...displayOptions.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final opt = entry.value;
                              final isSelected = selectedIndex == idx;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: InkWell(
                                  onTap: () {
                                    setDialogState(() => selectedIndex = idx);
                                  },
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFF8FBFF)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFF2563EB)
                                            : const Color(0xFFE2E8F0),
                                        width: isSelected ? 1.6 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Radio indicator
                                        Container(
                                          margin: const EdgeInsets.only(top: 2),
                                          width: 18,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected
                                                  ? const Color(0xFF2563EB)
                                                  : const Color(0xFFCBD5E1),
                                              width: isSelected ? 5 : 1.6,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    'Kamar ${opt.roomNumber}',
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Color(0xFF1E293B),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                          0xFFEFF6FF),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Text(
                                                      opt.floorLabel,
                                                      style: const TextStyle(
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            Color(0xFF2563EB),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                opt.specLabel,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Color(0xFF64748B),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 5),
                                              RichText(
                                                text: TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text: CurrencyFormatter
                                                          .formatRupiah(
                                                        opt.monthlyPrice,
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: isSelected
                                                            ? const Color(
                                                                0xFF2563EB)
                                                            : const Color(
                                                                0xFF1E293B),
                                                      ),
                                                    ),
                                                    const TextSpan(
                                                      text: '/bln',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color:
                                                            Color(0xFF94A3B8),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 6),

                            // Box Tanggal Mulai Sewa & Checkbox Tagihan Otomatis
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F6FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFDBEAFE),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 14,
                                        color: Color(0xFF2563EB),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Tanggal Mulai Sewa:',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        formatShortDate(startDate),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showDatePicker(
                                            context: dialogContext,
                                            initialDate: startDate,
                                            firstDate: DateTime(2024),
                                            lastDate: DateTime(2030),
                                            builder: (pickerContext, child) {
                                              return Theme(
                                                data: Theme.of(pickerContext)
                                                    .copyWith(
                                                  colorScheme:
                                                      const ColorScheme.light(
                                                    primary: Color(0xFF1D4ED8),
                                                    onPrimary: Colors.white,
                                                    surface: Colors.white,
                                                    onSurface:
                                                        Color(0xFF1E293B),
                                                  ),
                                                  datePickerTheme:
                                                      const DatePickerThemeData(
                                                    backgroundColor:
                                                        Colors.white,
                                                    surfaceTintColor:
                                                        Colors.transparent,
                                                    headerBackgroundColor:
                                                        Color(0xFF1D4ED8),
                                                    headerForegroundColor:
                                                        Colors.white,
                                                  ),
                                                  textButtonTheme:
                                                      TextButtonThemeData(
                                                    style: TextButton.styleFrom(
                                                      foregroundColor:
                                                          const Color(
                                                              0xFF1D4ED8),
                                                    ),
                                                  ),
                                                ),
                                                child: child!,
                                              );
                                            },
                                          );
                                          if (picked != null) {
                                            setDialogState(
                                              () => startDate = picked,
                                            );
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(6),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDBEAFE),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.edit_calendar_outlined,
                                                size: 11,
                                                color: Color(0xFF1D4ED8),
                                              ),
                                              SizedBox(width: 3),
                                              Text(
                                                'Ubah',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1D4ED8),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: () {
                                      setDialogState(() {
                                        autoGenerateFirstBill =
                                            !autoGenerateFirstBill;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(6),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: Checkbox(
                                            value: autoGenerateFirstBill,
                                            activeColor:
                                                const Color(0xFF1D4ED8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            onChanged: (val) {
                                              setDialogState(() {
                                                autoGenerateFirstBill =
                                                    val ?? true;
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Expanded(
                                          child: Text(
                                            'Terbitkan tagihan bulan pertama otomatis',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF475569),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

}

/// Widget formulir bottom sheet untuk mendaftarkan kos baru atau mengedit kos yang ada.
class _RegisterKosFormSheet extends StatefulWidget {
  const _RegisterKosFormSheet({
    this.initialProperty,
    required this.onSaved,
  });

  final KosPropertyItem? initialProperty;
  final ValueChanged<KosPropertyItem> onSaved;

  @override
  State<_RegisterKosFormSheet> createState() => _RegisterKosFormSheetState();
}

class _RegisterKosFormSheetState extends State<_RegisterKosFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late String _selectedType;
  String? _selectedPhoto;
  bool _isPickingPhoto = false;
  late List<_RoomTypeEntry> _roomTypes;

  bool get _isEditing => widget.initialProperty != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialProperty;
    _nameController = TextEditingController(
      text: initial?.name ?? '',
    );
    _addressController = TextEditingController(
      text: initial?.address ?? '',
    );

    if (initial != null) {
      if (initial.type.contains('Putri')) {
        _selectedType = 'Putri';
      } else if (initial.type.contains('Campur')) {
        _selectedType = 'Campur';
      } else {
        _selectedType = 'Putra';
      }
      _selectedPhoto =
          (initial.imageAsset?.startsWith('data:image/') ?? false)
              ? initial.imageAsset
              : null;
      if (initial.roomTypes.isNotEmpty) {
        _roomTypes = initial.roomTypes
            .map((r) => _RoomTypeEntry(
                  name: r.name,
                  count: r.count,
                  price: r.price,
                  roomNumbers: r.roomNumbers,
                ))
            .toList();
      } else {
        _roomTypes = [];
      }
    } else {
      _selectedType = 'Putra';
      _selectedPhoto = null;
      _roomTypes = [];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  int get _totalRooms => _roomTypes.fold<int>(0, (acc, item) => acc + item.count);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Properti Kos' : 'Daftarkan Kos Baru',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditing
                                ? 'Perbarui detail properti, tipe kamar, dan jumlah kamar Anda.'
                                : 'Tambahkan cabang properti ke portofolio KosKu Anda.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      color: const Color(0xFF64748B),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 12),

              // Formulir
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                  children: [
                    // Field 1: Nama Kos
                    const Row(
                      children: [
                        Icon(Icons.home_work_outlined, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Nama Kos / Properti *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9).withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Field 2: Tipe Kos (Putra / Putri / Campur)
                    const Row(
                      children: [
                        Icon(Icons.people_outline, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Tipe Kos *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: ['Putra', 'Putri', 'Campur'].map((t) {
                        final isSel = _selectedType == t;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              onTap: () => setState(() => _selectedType = t),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSel ? const Color(0xFF1D4ED8) : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSel ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      t == 'Putra'
                                          ? Icons.male
                                          : (t == 'Putri' ? Icons.female : Icons.group),
                                      size: 16,
                                      color: isSel ? Colors.white : const Color(0xFF475569),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      t,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSel ? Colors.white : const Color(0xFF475569),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Field 3: Lokasi / Alamat Lengkap
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Lokasi / Alamat Lengkap *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9).withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        suffixIcon: const Icon(Icons.location_on, color: Color(0xFF2563EB), size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Field 4: Tipe Kamar & Harga Sewa
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.meeting_room_outlined, size: 15, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              'Tipe Kamar & Harga Sewa *',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Total: $_totalRooms Kamar',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Atur harga sewa berbeda untuk tiap tipe kamar di kos ini',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 8),

                    // List Tipe Kamar Cards
                    ..._roomTypes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final r = entry.value;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Nama / Tipe Kamar', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                                      const SizedBox(height: 3),
                                      TextFormField(
                                        initialValue: r.name,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        ),
                                        onChanged: (val) => r.name = val,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Jumlah', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                                      const SizedBox(height: 3),
                                      TextFormField(
                                        initialValue: r.count.toString(),
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          suffixText: 'Kmr',
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                        ),
                                        onChanged: (val) {
                                          final parsed = int.tryParse(val) ?? 1;
                                          setState(() => r.count = parsed);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Nomor Kamar',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                TextFormField(
                                  key: ValueKey('num_${r.hashCode}'),
                                  initialValue: r.roomNumbers,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: 'Contoh: 101 - 105 atau 101, 102',
                                    hintStyle: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  onChanged: (val) => r.roomNumbers = val,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Text(
                                  'Harga Sewa: ',
                                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('price_${r.hashCode}'),
                                    initialValue:
                                        _RupiahInputFormatter.formatNumber(
                                      r.price,
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      _RupiahInputFormatter(),
                                    ],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1D4ED8),
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      prefixText: 'Rp ',
                                      prefixStyle: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1D4ED8),
                                      ),
                                      suffixText: '/bln',
                                      suffixStyle: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                    ),
                                    onChanged: (val) {
                                      final parsed =
                                          CurrencyFormatter.parseDigits(val);
                                      r.price = parsed ?? 0;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (idx > 0)
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _roomTypes.removeAt(idx);
                                      });
                                    },
                                    child: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                                  )
                                else
                                  const Icon(Icons.lock_outline, size: 16, color: Color(0xFF94A3B8)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),

                    // Tombol + Tambah Tipe Kamar
                    InkWell(
                      onTap: () {
                        setState(() {
                          _roomTypes.add(
                            _RoomTypeEntry(
                              name: 'Kamar Baru',
                              count: 2,
                              price: 1800000,
                              roomNumbers: '401 - 402',
                            ),
                          );
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              '+ Tambah Tipe Kamar Lainnya',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Field 5: Foto Properti Kos Utama (Opsional - Kamera/Galeri)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.camera_alt_outlined, size: 15, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              'Foto Properti Kos Utama',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Opsional',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _isPickingPhoto
                          ? null
                          : () async {
                              setState(() => _isPickingPhoto = true);
                              try {
                                final picked =
                                    await ImageProofHelper.pickAndCompress(
                                  context,
                                );
                                if (picked != null && mounted) {
                                  setState(() {
                                    _selectedPhoto = picked.dataUri;
                                  });
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal memuat foto: $e'),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _isPickingPhoto = false);
                                }
                              }
                            },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDCE7FE)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _isPickingPhoto
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF1D4ED8),
                                ),
                              )
                            : Builder(
                                builder: (_) {
                                  final bytes = ImageProofHelper.decodeDataUri(
                                    _selectedPhoto,
                                  );
                                  if (bytes == null) {
                                    return const Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            size: 28,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Unggah Foto Properti Kos',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1D4ED8),
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Pilih dari Kamera atau Galeri (JPG/PNG)',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.memory(bytes, fit: BoxFit.cover),
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            InkWell(
                                              onTap: () => setState(
                                                () => _selectedPhoto = null,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red
                                                      .withValues(alpha: 0.85),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: const Text(
                                                  'Hapus',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.65),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.photo_camera_outlined,
                                                    size: 14,
                                                    color: Colors.white,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'Ganti Foto',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol Bawah (Simpan)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    final existing = widget.initialProperty;
                    final cleanedName = _nameController.text.trim();
                    final cleanedAddress = _addressController.text.trim();
                    if (cleanedName.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nama properti kos wajib diisi.'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }
                    final savedKos = KosPropertyItem(
                      id: existing?.id ??
                          'kos-${DateTime.now().millisecondsSinceEpoch}',
                      name: cleanedName,
                      type: _selectedType == 'Putri'
                          ? 'Khusus Putri'
                          : _selectedType,
                      address: cleanedAddress.isEmpty ? '-' : cleanedAddress,
                      totalRooms: _totalRooms,
                      occupiedRooms: existing?.occupiedRooms ?? 0,
                      monthlyRevenueText: existing?.monthlyRevenueText ?? 'Rp 0',
                      status: existing?.status ?? 'Aktif Digunakan',
                      statusColorType: existing?.statusColorType ?? 'active',
                      isVerified: existing?.isVerified ?? true,
                      bannerColor:
                          existing?.bannerColor ?? const Color(0xFF2563EB),
                      imageAsset: _selectedPhoto,
                      roomTypes: _roomTypes
                          .map(
                            (r) => KosRoomTypeConfig(
                              name: r.name,
                              count: r.count,
                              price: r.price,
                              roomNumbers: r.roomNumbers,
                            ),
                          )
                          .toList(),
                    );
                    widget.onSaved(savedKos);
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 18, color: Colors.white),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan & Daftarkan Kos',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    minimumSize: const Size(double.infinity, 46),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RoomTypeEntry {
  _RoomTypeEntry({
    required this.name,
    required this.count,
    required this.price,
    this.roomNumbers = '',
  });

  String name;
  int count;
  int price;
  String roomNumbers;
}

/// Memformat angka input dengan pemisah ribuan titik secara otomatis (cth. 1.500.000).
class _RupiahInputFormatter extends TextInputFormatter {
  static String formatNumber(int number) {
    final digits = number.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digitsOnly) ?? 0;
    final formatted = formatNumber(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// Widget Metric Summary Card 2x2
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.badgeText,
    required this.badgeBgColor,
    required this.badgeTextColor,
    required this.title,
    required this.valueText,
    this.valueColor,
    this.subtitleText,
    this.bottomWidget,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String? badgeText;
  final Color badgeBgColor;
  final Color badgeTextColor;
  final String title;
  final String valueText;
  final Color? valueColor;
  final String? subtitleText;
  final Widget? bottomWidget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Icon & Pill Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 17),
                  ),
                  if (badgeText != null && badgeText!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: badgeTextColor,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Title
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),

              // Big Value
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? const Color(0xFF1E293B),
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),

              if (subtitleText != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitleText!,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              ?bottomWidget,
            ],
          ),
        ),
      ),
    );
  }
}

// Widget Aksi Cepat Button
class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol avatar profil seragam (Edit Profile & Keluar / Ganti Akun) untuk seluruh halaman pemilik.
class OwnerProfileMenuButton extends ConsumerWidget {
  const OwnerProfileMenuButton({
    super.key,
    required this.owner,
    required this.onEditProfile,
  });

  final UserModel owner;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 45),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (val) {
        if (val == 'edit_profile') {
          onEditProfile();
        } else if (val == 'logout') {
          ref.read(authControllerProvider.notifier).signOut();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                owner.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Color(0xFF1E293B),
                ),
              ),
              if (owner.email.isNotEmpty)
                Text(
                  owner.email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'edit_profile',
          child: Row(
            children: [
              Icon(Icons.person_outline_rounded,
                  size: 18, color: Color(0xFF2563EB)),
              SizedBox(width: 8),
              Text(
                'Edit Profile',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: AppColors.danger),
              SizedBox(width: 8),
              Text(
                'Keluar / Ganti Akun',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ),
      ],
      child: CircleAvatar(
        radius: 17,
        backgroundColor: const Color(0xFFDBEAFE),
        child: Text(
          owner.name.isNotEmpty ? owner.name[0].toUpperCase() : 'P',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1D4ED8),
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

/// Dialog Edit Profile Pemilik (tema biru & putih) yang bisa dipanggil dari semua halaman pemilik.
Future<void> showOwnerEditProfileDialog(
  BuildContext context,
  WidgetRef ref,
  UserModel owner,
) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: owner.name);
  final phoneController = TextEditingController(text: owner.phone ?? '');
  bool isSaving = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (stateContext, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFFEFF6FF),
                      child: Text(
                        owner.name.isNotEmpty
                            ? owner.name[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1D4ED8),
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Profile',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Perbarui data akun pemilik kos',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
              ],
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: Color(0xFF1D4ED8),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Nama Lengkap',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nameController,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Masukkan nama lengkap',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2563EB),
                          width: 1.6,
                        ),
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nama lengkap wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(
                        Icons.email_outlined,
                        size: 14,
                        color: Color(0xFF1D4ED8),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Email Akun',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    initialValue: owner.email,
                    readOnly: true,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      suffixIcon: const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        size: 14,
                        color: Color(0xFF1D4ED8),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Nomor HP / WhatsApp',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Contoh: 081234567890',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2563EB),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving
                          ? null
                          : () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1D4ED8),
                        backgroundColor: const Color(0xFFEFF6FF),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        minimumSize: const Size(0, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSaving = true);
                              final ok = await ref
                                  .read(authControllerProvider.notifier)
                                  .updateProfile(
                                    uid: owner.uid,
                                    name: nameController.text,
                                    phone: phoneController.text,
                                  );
                              if (!dialogContext.mounted) return;
                              setDialogState(() => isSaving = false);
                              if (ok) {
                                Navigator.of(dialogContext).pop();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Profil berhasil diperbarui!',
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Gagal memperbarui profil.'),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Simpan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
}

class _OwnerNotificationItem {
  const _OwnerNotificationItem({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.badgeLabel,
    required this.isUrgent,
    required this.targetTab,
  });

  final String type; // 'pembayaran' atau 'keluhan'
  final String title;
  final String subtitle;
  final String timeLabel;
  final String badgeLabel;
  final bool isUrgent;
  final int targetTab;
}

class _QrRoomOption {
  const _QrRoomOption({
    required this.roomNumber,
    required this.floorLabel,
    required this.specLabel,
    required this.monthlyPrice,
    required this.inviteCode,
  });

  final String roomNumber;
  final String floorLabel;
  final String specLabel;
  final int monthlyPrice;
  final String inviteCode;
}

class _RoomDisplayItem {
  const _RoomDisplayItem({
    required this.roomNumber,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final String roomNumber;
  final String title;
  final String subtitle;
  final String status;
}

/// Custom painter untuk menggambar QR code undangan kamar asli yang dapat dipindai
class _MockQrCodePainter extends CustomPainter {
  _MockQrCodePainter({required this.data})
      : _qr = zxing.Encoder.encode(
          data,
          zxing.ErrorCorrectionLevel.h,
        );

  final String data;
  final zxing.QRCode _qr;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = _qr.matrix;
    if (matrix == null) return;

    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final cols = matrix.width;
    final rows = matrix.height;
    if (cols <= 0 || rows <= 0) return;

    const quietZone = 1;
    final totalCols = cols + quietZone * 2;
    final totalRows = rows + quietZone * 2;
    final cellW = size.width / totalCols;
    final cellH = size.height / totalRows;

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (matrix.get(x, y) == 1) {
          canvas.drawRect(
            Rect.fromLTWH(
              (x + quietZone) * cellW,
              (y + quietZone) * cellH,
              cellW + 0.35,
              cellH + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MockQrCodePainter oldDelegate) =>
      oldDelegate.data != data;
}
