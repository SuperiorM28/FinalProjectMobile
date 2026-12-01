part of '../owner_home_screen.dart';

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
}
