import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/role_bottom_nav.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';
import 'join_room_sheet.dart';
import 'resident_bills_screen.dart';
import 'resident_complaints_screen.dart';
import 'resident_info_dialog.dart';

/// Kerangka layar utama khusus peran Penghuni (`penghuni` - branch `feature/fe-resident`).
class ResidentHomeScreen extends ConsumerStatefulWidget {
  const ResidentHomeScreen({
    super.key,
    required this.resident,
  });

  final UserModel resident;

  @override
  ConsumerState<ResidentHomeScreen> createState() => _ResidentHomeScreenState();
}

class _ResidentHomeScreenState extends ConsumerState<ResidentHomeScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final pendingBillsCount = ref.watch(residentUnpaidBillsBadgeProvider);
    final activeComplaintsCount =
        ref.watch(residentActiveComplaintsBadgeProvider);

    const titles = <String>[
      'Beranda Penghuni',
      'Tagihan Saya',
      'Keluhan Saya',
    ];

    final pages = <Widget>[
      _ResidentOverviewTab(
        resident: widget.resident,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
      ),
      const ResidentBillsScreen(),
      const ResidentComplaintsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedTab]),
        actions: [
          IconButton(
            tooltip: 'Info & Aturan Kos',
            onPressed: () => showResidentKosInfoDialog(context),
            icon: const Icon(Icons.info_outline),
          ),
          IconButton(
            tooltip: 'Keluar Akun',
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: pages,
      ),
      bottomNavigationBar: RoleBottomNav(
        role: UserRoles.penghuni,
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

class _ResidentOverviewTab extends ConsumerWidget {
  const _ResidentOverviewTab({
    required this.resident,
    required this.onNavigateTab,
  });

  final UserModel resident;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(residentRoomProvider);
    final bills =
        ref.watch(residentBillsStreamProvider).asData?.value ?? const [];
    final complaints =
        ref.watch(residentComplaintsStreamProvider).asData?.value ?? const [];
    final announcementsAsync = ref.watch(announcementsStreamProvider);

    final unpaidCount =
        bills.where((b) => b.status == BillStatuses.belumBayar).length;
    final activeComplaints = complaints
        .where((c) => c.status != ComplaintStatuses.selesai)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!resident.hasRoom)
          Card(
            color: AppColors.warningContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.vpn_key_rounded, color: AppColors.warning),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Belum Terhubung ke Kamar Kos',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Mintalah kode undangan kamar dari pemilik kos agar tagihan bulanan dan pelaporan fasilitas Anda aktif.',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () =>
                        showJoinRoomSheet(context, resident: resident),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Masukkan Kode Undangan Kamar'),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            color: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: roomAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                error: (_, _) => Text(
                  'Halo, ${resident.name} • Kamar ${resident.roomNumber ?? '-'}',
                  style: const TextStyle(color: Colors.white),
                ),
                data: (room) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${resident.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kamar ${room?.roomNumber ?? resident.roomNumber ?? '-'}${room != null ? ' • ${room.roomType}' : ''}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (room != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Biaya sewa: ${CurrencyFormatter.formatRupiah(room.monthlyPrice)} / bulan',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onNavigateTab(1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$unpaidCount Tagihan',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Status Belum Bayar',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onNavigateTab(2),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.build_circle_outlined,
                          color: AppColors.info,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '$activeComplaints Keluhan',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Menunggu / Diproses',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Papan Pengumuman Kos',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        announcementsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Gagal memuat pengumuman: $error',
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          ),
          data: (announcements) {
            if (announcements.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Belum ada pengumuman terbaru dari pemilik kos.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              );
            }

            return Column(
              children: announcements.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        foregroundColor: AppColors.primary,
                        child: Icon(Icons.campaign_outlined),
                      ),
                      title: Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(item.message),
                          const SizedBox(height: 6),
                          Text(
                            '${item.category} • ${DateFormatter.formatDateTime(item.createdAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
