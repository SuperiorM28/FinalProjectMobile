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

  void _showTransferProofDialog(
    BuildContext context, {
    required _RoomCardDisplayModel item,
  }) {
    final proofUrl = item.proofUrl ?? item.pendingBill?.proofUrl;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.78,
                  minWidth: 280,
                ),
                child: (proofUrl != null && proofUrl.isNotEmpty)
                    ? Builder(
                        builder: (_) {
                          final proofBytes =
                              ImageProofHelper.decodeDataUri(proofUrl);
                          if (proofBytes != null) {
                            return InteractiveViewer(
                              minScale: 1,
                              maxScale: 3.5,
                              child: Image.memory(
                                proofBytes,
                                fit: BoxFit.contain,
                              ),
                            );
                          }
                          return InteractiveViewer(
                            minScale: 1,
                            maxScale: 3.5,
                            child: Image.network(
                              proofUrl,
                              fit: BoxFit.contain,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  height: 260,
                                  color: Colors.white,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF1D4ED8),
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (_, _, _) => _buildEmptyProofBox(
                                'Gagal memuat foto bukti transfer.',
                              ),
                            ),
                          );
                        },
                      )
                    : _buildEmptyProofBox(
                        'Belum ada foto bukti transfer yang diunggah penghuni.',
                      ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: InkWell(
                onTap: () => Navigator.pop(dialogContext),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyProofBox(String message) {
    return Container(
      width: double.infinity,
      height: 260,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.image_outlined,
              size: 28,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  void _showInviteCodeDialog(
    BuildContext context, {
    required _RoomCardDisplayModel item,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tombol Close di pojok kanan atas
              Align(
                alignment: Alignment.topRight,
                child: InkWell(
                  onTap: () => Navigator.pop(dialogContext),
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

              // Ikon QR bulat biru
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

              // Judul & Subtitle
              Text(
                'Scan QR • Kamar ${item.roomNumber}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Minta calon penghuni scan QR code ini untuk langsung masuk ke Kamar ${item.roomNumber} (${item.roomType}).',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Kartu QR dengan ikon rumah biru di tengah
              Container(
                width: 176,
                height: 176,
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
                      color: Colors.black.withValues(alpha: 0.04),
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
                        painter: _RoomQrCodePainter(
                          data: 'KOSKU:ROOM:${item.inviteCode}',
                        ),
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.home_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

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
                    Icon(Icons.circle, size: 8, color: Color(0xFF0D9488)),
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
              const SizedBox(height: 14),

              // Info Kamar & Kode Undangan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kode: ${item.inviteCode}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1D4ED8),
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${CurrencyFormatter.formatRupiah(item.monthlyPrice)}/bln • ${item.floorShort}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: item.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Kode undangan ${item.inviteCode} disalin!',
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
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomCardDisplayModel {
  const _RoomCardDisplayModel({
    required this.roomNumber,
    required this.floorShort,
    required this.roomType,
    required this.facilities,
    required this.status,
    required this.monthlyPrice,
    this.tenantName,
    this.dueDateLabel,
    this.isPaid = false,
    this.activeComplaintSummary,
    this.pendingBill,
    this.proofUrl,
    this.isPendingVerification = false,
    required this.inviteCode,
    this.rawRoom,
  });

  final String roomNumber;
  final String floorShort;
  final String roomType;
  final String facilities;
  final String status;
  final int monthlyPrice;
  final String? tenantName;
  final String? dueDateLabel;
  final bool isPaid;
  final String? activeComplaintSummary;
  final BillModel? pendingBill;
  final String? proofUrl;
  final bool isPendingVerification;
  final String inviteCode;
  final RoomModel? rawRoom;
}

class _RoomManagementCard extends StatelessWidget {
  const _RoomManagementCard({
    required this.item,
    required this.kosName,
    required this.onReviewComplaint,
    required this.onCheckProof,
    required this.onContactTenant,
    required this.onAssignTenant,
    required this.onVerifyBill,
    this.onEditRoom,
  });

  final _RoomCardDisplayModel item;
  final String kosName;
  final VoidCallback onReviewComplaint;
  final VoidCallback onCheckProof;
  final VoidCallback onContactTenant;
  final VoidCallback onAssignTenant;
  final VoidCallback onVerifyBill;
  final VoidCallback? onEditRoom;

  @override
  Widget build(BuildContext context) {
    final isAvailable = item.status == RoomStatuses.kosong;
    final isVerifying = item.isPendingVerification;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Kamar
          Row(
            children: [
              // Box Nomor Kamar & Lantai
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.roomNumber,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2563EB),
                        height: 1.1,
                      ),
                    ),
                    Text(
                      item.floorShort,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Nama Kamar & Fasilitas
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamar ${item.roomNumber}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.roomType} • ${item.facilities}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Status Badge kanan
              if (isVerifying)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 12,
                        color: Color(0xFFEA580C),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Verifikasi Bayar',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFEA580C),
                        ),
                      ),
                    ],
                  ),
                )
              else if (!isAvailable)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 12,
                        color: Color(0xFF15803D),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Terisi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),

              if (onEditRoom != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: onEditRoom,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.more_vert,
                      size: 18,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Alert Banner Keluhan Aktif (jika ada)
          if (item.activeComplaintSummary != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 15,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.activeComplaintSummary!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onReviewComplaint,
                    child: const Text(
                      'Tinjau',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFDC2626),
                        decoration: TextDecoration.underline,
                        decorationColor: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Inner Info Box
          if (isAvailable)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tarif Sewa Ditawarkan',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: CurrencyFormatter.formatRupiah(
                                  item.monthlyPrice,
                                ),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                              const TextSpan(
                                text: '/bln',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bed_outlined,
                        size: 15,
                        color: Color(0xFF2563EB),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Siap Huni',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 15,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.tenantName ?? 'Penghuni',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: CurrencyFormatter.formatRupiah(
                                item.monthlyPrice,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isVerifying
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                            if (!isVerifying)
                              const TextSpan(
                                text: '/bln',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        isVerifying
                            ? Icons.receipt_outlined
                            : Icons.calendar_today_outlined,
                        size: 13,
                        color: const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.dueDateLabel ?? 'Jatuh tempo bulan ini',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerifying)
                        InkWell(
                          onTap: onCheckProof,
                          child: const Text(
                            'Cek Bukti',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2563EB),
                              decoration: TextDecoration.underline,
                              decorationColor: Color(0xFF2563EB),
                            ),
                          ),
                        )
                      else if (item.isPaid)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Lunas',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),

          // Tombol Aksi Bawah
          if (isAvailable)
            ElevatedButton.icon(
              onPressed: onAssignTenant,
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                size: 16,
                color: Colors.white,
              ),
              label: const Text(
                '+ Masukkan Penghuni',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onCheckProof,
                    icon: const Icon(
                      Icons.receipt_long_outlined,
                      size: 15,
                      color: Color(0xFF1D4ED8),
                    ),
                    label: const Text(
                      'Bukti TF',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEFF6FF),
                      foregroundColor: const Color(0xFF1D4ED8),
                      elevation: 0,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isVerifying ? onVerifyBill : onContactTenant,
                    icon: Icon(
                      isVerifying
                          ? Icons.check_circle_outline_rounded
                          : Icons.chat_bubble_outline_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    label: Text(
                      isVerifying ? 'Verifikasi' : 'Hubungi',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 38),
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
}

/// Dialog tambah / edit data kamar yang dapat dipanggil dari berbagai layar pemilik.
Future<void> showOwnerAddOrEditRoomDialog(
  BuildContext context,
  WidgetRef ref, {
  RoomModel? existingRoom,
  String? kosId,
  String kosName = 'Kos Saya',
}) async {
  final formKey = GlobalKey<FormState>();
  final numberController = TextEditingController(
    text: existingRoom?.roomNumber ?? '',
  );
  final floorController = TextEditingController(
    text: existingRoom?.floor ?? '',
  );
  final priceController = TextEditingController(
    text: existingRoom != null
        ? _formatThousandDots(existingRoom.monthlyPrice)
        : '',
  );

  String selectedType = existingRoom?.roomType ?? 'Standard';
  bool isSaving = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (stateContext, setDialogState) {
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag bar accent
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFBFDBFE),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Header
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.meeting_room_outlined,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                existingRoom == null
                                    ? 'Tambah Kamar Baru'
                                    : 'Ubah Data Kamar',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_work_rounded,
                                    size: 12,
                                    color: Color(0xFF2563EB),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      kosName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(dialogContext).pop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Field 1: Nomor Kamar *
                    const Row(
                      children: [
                        Text(
                          'Nomor Kamar ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: numberController,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: '205',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        prefixIcon: const Icon(
                          Icons.door_front_door_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Nomor kamar wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Field 2: Tipe Kamar *
                    const Row(
                      children: [
                        Text(
                          'Tipe Kamar ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: ['Standard', 'Deluxe', 'VIP']
                              .contains(selectedType)
                          ? selectedType
                          : 'Standard',
                      dropdownColor: Colors.white,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.bed_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      items: ['Standard', 'Deluxe', 'VIP']
                          .map(
                            (type) => DropdownMenuItem<String>(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // Field 3: Harga Sewa (Rp) *
                    const Row(
                      children: [
                        Text(
                          'Harga Sewa (Rp) ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        _RoomPriceFormatter(),
                      ],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: '1.500.000',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        prefixIcon: const Icon(
                          Icons.payments_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        suffixText: '/ bulan',
                        suffixStyle: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        final parsed =
                            CurrencyFormatter.parseDigits(val ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Masukkan nominal sewa yang valid.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // Tombol Simpan & Tambah Kamar
                    ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSaving = true);
                              try {
                                final price = CurrencyFormatter.parseDigits(
                                  priceController.text,
                                )!;
                                final controller =
                                    ref.read(roomsControllerProvider.notifier);

                                bool ok;
                                if (existingRoom == null) {
                                  ok = await controller.createRoom(
                                    kosId: kosId,
                                    kosName: kosName,
                                    roomNumber: numberController.text,
                                    roomType: selectedType,
                                    floor: floorController.text,
                                    monthlyPrice: price,
                                    status: RoomStatuses.kosong,
                                  );
                                } else {
                                  final cleanedFloor =
                                      floorController.text.trim();
                                  ok = await controller.updateRoom(
                                    existingRoom.copyWith(
                                      roomNumber: numberController.text.trim(),
                                      roomType: selectedType,
                                      floor: cleanedFloor.isEmpty
                                          ? null
                                          : cleanedFloor,
                                      monthlyPrice: price,
                                      status: existingRoom.isOccupied
                                          ? RoomStatuses.terisi
                                          : RoomStatuses.kosong,
                                    ),
                                  );
                                }

                                if (!dialogContext.mounted) return;
                                if (ok) {
                                  Navigator.of(dialogContext).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        existingRoom == null
                                            ? 'Kamar ${numberController.text.trim()} berhasil ditambahkan!'
                                            : 'Data kamar berhasil diperbarui!',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                } else {
                                  final error =
                                      ref.read(roomsControllerProvider).error;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        error?.toString() ??
                                            'Gagal menyimpan data kamar. Coba lagi.',
                                      ),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal menyimpan kamar: $e'),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } finally {
                                if (dialogContext.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                              }
                            },
                      icon: isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: Colors.white,
                            ),
                      label: Text(
                        existingRoom == null
                            ? 'Simpan & Tambah Kamar'
                            : 'Simpan Perubahan',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _formatThousandDots(int number) {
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

class _RoomPriceFormatter extends TextInputFormatter {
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
    final formatted = _formatThousandDots(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _RoomQrCodePainter extends CustomPainter {
  _RoomQrCodePainter({required this.data})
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

    // Quiet zone 1 modul di sekeliling QR agar mudah terbaca kamera/galeri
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
  bool shouldRepaint(covariant _RoomQrCodePainter oldDelegate) =>
      oldDelegate.data != data;
}
