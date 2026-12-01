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

part 'widgets/owner_kos_models.dart';
part 'widgets/owner_dashboard_tab.dart';
part 'widgets/owner_dashboard_header.dart';
part 'widgets/owner_dashboard_sections.dart';
part 'widgets/owner_dashboard_urgent_sections.dart';
part 'widgets/owner_dashboard_room_sections.dart';
part 'widgets/owner_dashboard_dialogs.dart';
part 'widgets/owner_qr_invite_sheet.dart';
part 'widgets/owner_register_kos_sheet.dart';
part 'widgets/owner_profile_dialog.dart';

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

        await _syncLegacyAndMissingRooms(loaded);
        return;
      }
    } catch (_) {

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

    }
  }

  List<({String roomNumber, String roomType, int monthlyPrice, String? floor})>
      _expandKosRoomEntries(KosPropertyItem kos) {
    final result =
        <({String roomNumber, String roomType, int monthlyPrice, String? floor})>[];
    int autoNum = 101;

    for (final cfg in kos.roomTypes) {
      if (cfg.count <= 0) continue;
      final parsedNumbers =
          _generateSequentialRoomNumbers(cfg.roomNumbers, cfg.count);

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

    final roomsAsync = ref.watch(roomsStreamProvider);
    final billsAsync = ref.watch(ownerBillsStreamProvider);
    final complaintsAsync = ref.watch(ownerComplaintsStreamProvider);
    if (roomsAsync.hasValue && billsAsync.hasValue) {
      final loadedRooms = roomsAsync.value!;
      final loadedBills = billsAsync.value!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _ensureAutoMonthlyBills(loadedRooms, loadedBills);
        }
      });
    }

    final currentKosRoomIds = (roomsAsync.asData?.value ?? const <RoomModel>[])
        .where((r) => r.kosId == currentProperty.id)
        .map((r) => r.id)
        .toSet();
    final pendingBillsCount = (billsAsync.asData?.value ?? const <BillModel>[])
        .where(
          (b) =>
              currentKosRoomIds.contains(b.roomId) &&
              b.status == BillStatuses.menungguVerifikasi,
        )
        .length;
    final activeComplaintsCount =
        (complaintsAsync.asData?.value ?? const <ComplaintModel>[])
            .where(
              (c) =>
                  currentKosRoomIds.contains(c.roomId) &&
                  c.status != ComplaintStatuses.selesai,
            )
            .length;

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
        kosId: currentProperty.id,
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
        kosId: currentProperty.id,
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
