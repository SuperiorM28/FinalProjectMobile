import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zxing2/qrcode.dart' as zxing;

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../models/bill_model.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';

part 'widgets/owner_room_card.dart';
part 'widgets/owner_rooms_dialogs.dart';
part 'widgets/owner_room_form_dialog.dart';

/// Layar manajemen daftar kamar khusus peran `pemilik`.
class OwnerRoomsScreen extends ConsumerStatefulWidget {
  const OwnerRoomsScreen({
    super.key,
    this.owner,
    this.kosId,
    this.kosName = 'Kos Saya',
    this.onNavigateTab,
    this.onEditProfile,
    this.onOpenKosSwitcher,
    this.onOpenNotifications,
  });

  final UserModel? owner;
  final String? kosId;
  final String kosName;
  final ValueChanged<int>? onNavigateTab;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenKosSwitcher;
  final VoidCallback? onOpenNotifications;

  @override
  ConsumerState<OwnerRoomsScreen> createState() => _OwnerRoomsScreenState();
}

class _OwnerRoomsScreenState extends ConsumerState<OwnerRoomsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedFilter; // null = Semua, 'terisi', 'kosong', 'perbaikan'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(roomsStreamProvider);
    final allRooms = roomsAsync.asData?.value ?? const <RoomModel>[];
    final rooms = widget.kosId == null
        ? allRooms
        : allRooms.where((r) => r.kosId == widget.kosId).toList();
    final bills = ref.watch(ownerBillsStreamProvider).asData?.value ?? const <BillModel>[];
    final complaints =
        ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const <ComplaintModel>[];

    // Bangun daftar tampilan (dari Firestore jika ada, atau data contoh sesuai desain)
    final allDisplayRooms = _buildDisplayRooms(rooms, bills, complaints);

    final totalCount = allDisplayRooms.length;
    final occupiedCount = allDisplayRooms
        .where((r) => r.status == RoomStatuses.terisi || r.pendingBill != null)
        .length;
    final availableCount =
        allDisplayRooms.where((r) => r.status == RoomStatuses.kosong).length;
    final occupancyPercent =
        totalCount > 0 ? ((occupiedCount / totalCount) * 100).round() : 0;

    // Filter berdasarkan chip & pencarian
    final filteredRooms = allDisplayRooms.where((item) {
      if (_selectedFilter != null) {
        if (_selectedFilter == RoomStatuses.terisi) {
          if (item.status != RoomStatuses.terisi) return false;
        } else if (item.status != _selectedFilter) {
          return false;
        }
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchNum = item.roomNumber.toLowerCase().contains(q);
        final matchTenant = (item.tenantName ?? '').toLowerCase().contains(q);
        final matchType = item.roomType.toLowerCase().contains(q);
        return matchNum || matchTenant || matchType;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header Atas
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: _buildHeader(context),
            ),

            // 2. Konten Scrollable
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(roomsStreamProvider);
                  ref.invalidate(ownerBillsStreamProvider);
                  ref.invalidate(ownerComplaintsStreamProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                  children: [
                    // Kartu Okupansi Kamar
                    _buildOccupancyCard(
                      occupancyPercent: occupancyPercent,
                      occupiedCount: occupiedCount,
                      totalCount: totalCount,
                      availableCount: availableCount,
                    ),
                    const SizedBox(height: 12),

                    // Search Bar
                    _buildSearchBar(),
                    const SizedBox(height: 12),

                    // Filter Chips Row
                    _buildFilterChips(
                      totalCount: totalCount,
                      occupiedCount: occupiedCount,
                      availableCount: availableCount,
                    ),
                    const SizedBox(height: 14),

                    // Daftar Kartu Kamar
                    if (filteredRooms.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 36,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.meeting_room_outlined,
                              size: 40,
                              color: Color(0xFF94A3B8),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Tidak ada kamar ditemukan',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Coba ubah kata kunci pencarian atau filter status kamar.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filteredRooms.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RoomManagementCard(
                            item: item,
                            kosName: widget.kosName,
                            onReviewComplaint: () =>
                                widget.onNavigateTab?.call(3),
                            onCheckProof: () => _showTransferProofDialog(
                              context,
                              item: item,
                            ),
                            onContactTenant: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Menghubungi ${item.tenantName ?? 'Penghuni'} (Kamar ${item.roomNumber})...',
                                  ),
                                ),
                              );
                            },
                            onAssignTenant: () => _showInviteCodeDialog(
                              context,
                              item: item,
                            ),
                            onVerifyBill: () async {
                              if (item.pendingBill != null) {
                                await ref
                                    .read(billsControllerProvider.notifier)
                                    .verifyBillPayment(
                                      billId: item.pendingBill!.id,
                                      approve: true,
                                    );
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Pembayaran Kamar ${item.roomNumber} berhasil diverifikasi (Lunas)!',
                                    ),
                                  ),
                                );
                              }
                            },
                            onEditRoom: item.rawRoom != null
                                ? () => showOwnerAddOrEditRoomDialog(
                                      context,
                                      ref,
                                      existingRoom: item.rawRoom,
                                      kosId: widget.kosId,
                                      kosName: widget.kosName,
                                    )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_owner_add_room',
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        onPressed: () => showOwnerAddOrEditRoomDialog(
          context,
          ref,
          kosId: widget.kosId,
          kosName: widget.kosName,
        ),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Tambah Kamar',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ownerName = widget.owner?.name ?? 'Pemilik';
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: widget.onOpenKosSwitcher,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.kosName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Pemilik',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Kamar',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: widget.onOpenNotifications,
          tooltip: 'Notifikasi',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 23,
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
        PopupMenuButton<String>(
          offset: const Offset(0, 44),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (val) {
            if (val == 'edit_profile') {
              widget.onEditProfile?.call();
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
                    ownerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  if ((widget.owner?.email ?? '').isNotEmpty)
                    Text(
                      widget.owner!.email,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            if (widget.onEditProfile != null)
              const PopupMenuItem(
                value: 'edit_profile',
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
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
              ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'P',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF1D4ED8),
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOccupancyCard({
    required int occupancyPercent,
    required int occupiedCount,
    required int totalCount,
    required int availableCount,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: Color(0xFF2563EB),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OKUPANSI KAMAR',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$occupancyPercent% ',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      TextSpan(
                        text: 'Terisi ($occupiedCount/$totalCount)',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.circle, size: 7, color: Color(0xFF2563EB)),
              const SizedBox(width: 5),
              Text(
                '$availableCount Siap Huni',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (val) => setState(() => _searchQuery = val.trim()),
      style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
      decoration: InputDecoration(
        hintText: 'Cari nomor kamar atau nama penghuni...',
        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: Color(0xFF94A3B8),
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFilterChips({
    required int totalCount,
    required int occupiedCount,
    required int availableCount,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterPill(
            label: 'Semua ($totalCount)',
            isSelected: _selectedFilter == null,
            leadingIcon: Icons.grid_view_rounded,
            onTap: () => setState(() => _selectedFilter = null),
          ),
          const SizedBox(width: 8),
          _buildFilterPill(
            label: 'Terisi ($occupiedCount)',
            isSelected: _selectedFilter == RoomStatuses.terisi,
            dotColor: const Color(0xFF16A34A),
            onTap: () => setState(() => _selectedFilter = RoomStatuses.terisi),
          ),
          const SizedBox(width: 8),
          _buildFilterPill(
            label: 'Kosong ($availableCount)',
            isSelected: _selectedFilter == RoomStatuses.kosong,
            dotColor: const Color(0xFF38BDF8),
            onTap: () => setState(() => _selectedFilter = RoomStatuses.kosong),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    IconData? leadingIcon,
    Color? dotColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1D4ED8) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1D4ED8)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                size: 14,
                color: isSelected ? Colors.white : const Color(0xFF2563EB),
              ),
              const SizedBox(width: 6),
            ] else if (dotColor != null) ...[
              Icon(
                Icons.circle,
                size: 7,
                color: isSelected ? Colors.white : dotColor,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_RoomCardDisplayModel> _buildDisplayRooms(
    List<RoomModel> rooms,
    List<BillModel> bills,
    List<ComplaintModel> complaints,
  ) {
    if (rooms.isNotEmpty) {
      return rooms.map((r) {
        final roomBills = bills.where((b) => b.roomId == r.id || b.roomNumber == r.roomNumber).toList();
        final pendingBill = roomBills
            .where((b) => b.status == BillStatuses.menungguVerifikasi)
            .firstOrNull;
        final latestBillWithProof = pendingBill?.proofUrl != null
            ? pendingBill
            : roomBills
                .where((b) => b.proofUrl != null && b.proofUrl!.isNotEmpty)
                .firstOrNull;
        final roomComplaints = complaints
            .where((c) =>
                (c.roomId == r.id || c.roomNumber == r.roomNumber) &&
                c.status != ComplaintStatuses.selesai)
            .toList();

        final floorShort = (r.floor ?? 'LT 1')
            .toUpperCase()
            .replaceAll('LANTAI ', 'LT ');

        return _RoomCardDisplayModel(
          roomNumber: r.roomNumber,
          floorShort: floorShort,
          roomType: r.roomType,
          facilities: r.roomType == 'Deluxe'
              ? 'AC, KM Dalam'
              : (r.roomType == 'VIP'
                  ? 'Balkon, Water Heater'
                  : 'AC, KM Luar'),
          status: r.status,
          monthlyPrice: r.monthlyPrice,
          tenantName: r.tenantName,
          dueDateLabel: pendingBill != null
              ? 'Jatuh tempo: ${DateFormatter.formatDate(pendingBill.dueDate)}'
              : (roomBills.isNotEmpty
                  ? 'Jatuh tempo: ${DateFormatter.formatDate(roomBills.first.dueDate)}'
                  : 'Belum ada tagihan'),
          isPaid: pendingBill == null &&
              roomBills.isNotEmpty &&
              roomBills.every((b) => b.status == BillStatuses.lunas),
          activeComplaintSummary: roomComplaints.isNotEmpty
              ? '${roomComplaints.length} Keluhan Aktif: ${roomComplaints.first.title}'
              : null,
          pendingBill: pendingBill,
          proofUrl: latestBillWithProof?.proofUrl,
          isPendingVerification: pendingBill != null,
          inviteCode: r.inviteCode ?? 'KOS-${r.roomNumber}',
          rawRoom: r,
        );
      }).toList();
    }

    // Saat Firestore belum memiliki data kamar, tampilkan daftar kosong (bukan data dummy).
    return const [];
  }
}
