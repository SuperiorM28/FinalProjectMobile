import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';
import 'join_room_sheet.dart';
import 'resident_info_dialog.dart';

/// Menampilkan modal "Buat Laporan Keluhan Baru" sesuai desain referensi KosKu Resident.
part 'widgets/resident_complaint_dialogs.dart';
part 'widgets/resident_complaint_detail_dialog.dart';
part 'widgets/resident_complaint_cards.dart';

/// Layar "Keluhan Penghuni" (Pusat Bantuan Kost) sesuai desain referensi KosKu Resident.
class ResidentComplaintsScreen extends ConsumerWidget {
  const ResidentComplaintsScreen({super.key});

  String _formatTicketCode(String id) {
    final code = 1000 + (id.hashCode.abs() % 9000);
    return '#KLH-$code';
  }

  void _handleOpenCreateModal(
    BuildContext context,
    WidgetRef ref,
    UserModel? currentUser,
  ) {
    if (currentUser == null) return;
    if (!currentUser.hasRoom) {
      showJoinRoomSheet(context, resident: currentUser);
      return;
    }
    showResidentCreateComplaintDialog(context, ref, currentUser);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(residentComplaintStatusFilterProvider);
    final allComplaintsAsync = ref.watch(residentComplaintsStreamProvider);
    final currentUser = ref.watch(currentUserProfileProvider).asData?.value;

    final allItems = allComplaintsAsync.asData?.value ?? const [];
    final totalCount = allItems.length;
    final waitingCount = allItems
        .where((c) => c.status == ComplaintStatuses.menunggu)
        .length;
    final inProgressCount = allItems
        .where((c) => c.status == ComplaintStatuses.diproses)
        .length;
    final resolvedCount = allItems
        .where((c) => c.status == ComplaintStatuses.selesai)
        .length;

    final filteredItems = selectedStatus == null
        ? allItems
        : allItems.where((item) => item.status == selectedStatus).toList();

    return Scaffold(
      backgroundColor: ResidentPalette.pageBg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // 1. Kartu Header Biru "Layanan Perbaikan"
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0A3EB6), Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1D4ED8).withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '● PUSAT BANTUAN KOST',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Layanan Perbaikan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Laporkan kendala fasilitas kamar atau area bersama dengan cepat.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: ResidentPalette.deepRoyalBlue,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        _handleOpenCreateModal(context, ref, currentUser),
                    icon: const Icon(
                      Icons.add_circle_rounded,
                      size: 19,
                      color: ResidentPalette.deepRoyalBlue,
                    ),
                    label: const Text(
                      '+ Buat Laporan Keluhan Baru',
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Baris Tab Filter Status dengan Badge Angka
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatusTabPill(
                  label: 'Semua',
                  count: totalCount,
                  isSelected: selectedStatus == null,
                  inactiveBadgeBg: const Color(0xFFDBEAFE),
                  inactiveBadgeFg: ResidentPalette.primaryBlue,
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                _StatusTabPill(
                  label: ComplaintStatuses.label(ComplaintStatuses.menunggu),
                  count: waitingCount,
                  isSelected: selectedStatus == ComplaintStatuses.menunggu,
                  inactiveBadgeBg: const Color(0xFFDBEAFE),
                  inactiveBadgeFg: ResidentPalette.primaryBlue,
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(ComplaintStatuses.menunggu),
                ),
                if (inProgressCount > 0 ||
                    selectedStatus == ComplaintStatuses.diproses) ...[
                  const SizedBox(width: 8),
                  _StatusTabPill(
                    label: ComplaintStatuses.label(ComplaintStatuses.diproses),
                    count: inProgressCount,
                    isSelected: selectedStatus == ComplaintStatuses.diproses,
                    inactiveBadgeBg: const Color(0xFFE0F2FE),
                    inactiveBadgeFg: const Color(0xFF0369A1),
                    onTap: () => ref
                        .read(residentComplaintStatusFilterProvider.notifier)
                        .setFilter(ComplaintStatuses.diproses),
                  ),
                ],
                const SizedBox(width: 8),
                _StatusTabPill(
                  label: ComplaintStatuses.label(ComplaintStatuses.selesai),
                  count: resolvedCount,
                  isSelected: selectedStatus == ComplaintStatuses.selesai,
                  inactiveBadgeBg: const Color(0xFFCCFBF1),
                  inactiveBadgeFg: const Color(0xFF0F766E),
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(ComplaintStatuses.selesai),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Daftar Kartu Tiket Keluhan
          allComplaintsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Gagal memuat daftar keluhan: $error',
                style: const TextStyle(color: AppColors.danger),
                textAlign: TextAlign.center,
              ),
            ),
            data: (_) {
              if (filteredItems.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 36,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: ResidentPalette.softBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.inbox_outlined,
                          color: ResidentPalette.primaryBlue,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum Ada Tiket Keluhan',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ketuk "+ Buat Laporan Keluhan Baru" di atas apabila ada fasilitas kamar yang memerlukan perbaikan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.8,
                          color: Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: filteredItems.map((complaint) {
                  final ticketCode = _formatTicketCode(complaint.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ComplaintTicketCard(
                      complaint: complaint,
                      ticketCode: ticketCode,
                      onTap: () => showResidentComplaintDetailDialog(
                        context,
                        complaint,
                        ticketCode,
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

