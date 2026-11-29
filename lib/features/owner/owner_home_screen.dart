import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/role_bottom_nav.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';
import 'owner_announcement_dialog.dart';
import 'owner_bills_screen.dart';
import 'owner_complaints_screen.dart';
import 'owner_rooms_screen.dart';

/// Kerangka layar utama khusus peran Pemilik Kos (`pemilik` - branch `feature/fe-owner`).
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

  @override
  Widget build(BuildContext context) {
    final pendingBillsCount = ref.watch(ownerPendingBillsBadgeProvider);
    final activeComplaintsCount = ref.watch(ownerActiveComplaintsBadgeProvider);

    const titles = <String>[
      'Dashboard Pemilik',
      'Manajemen Kamar',
      'Tagihan Bulanan',
      'Keluhan Penghuni',
    ];

    final pages = <Widget>[
      _OwnerDashboardTab(
        owner: widget.owner,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
      ),
      const OwnerRoomsScreen(),
      const OwnerBillsScreen(),
      const OwnerComplaintsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedTab]),
        actions: [
          if (_selectedTab == 0)
            IconButton(
              tooltip: 'Buat Pengumuman Kos',
              onPressed: () => showOwnerCreateAnnouncementDialog(context, ref),
              icon: const Icon(Icons.campaign_outlined),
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
    required this.onNavigateTab,
  });

  final UserModel owner;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(roomsStreamProvider).asData?.value ?? const [];
    final bills = ref.watch(ownerBillsStreamProvider).asData?.value ?? const [];
    final complaints =
        ref.watch(ownerComplaintsStreamProvider).asData?.value ?? const [];
    final announcementsAsync = ref.watch(announcementsStreamProvider);

    final occupiedCount =
        rooms.where((r) => r.status == RoomStatuses.terisi).length;
    final emptyCount =
        rooms.where((r) => r.status == RoomStatuses.kosong).length;
    final maintenanceCount =
        rooms.where((r) => r.status == RoomStatuses.perbaikan).length;

    final waitingVerifyCount = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .length;
    final unpaidCount =
        bills.where((b) => b.status == BillStatuses.belumBayar).length;
    final activeComplaintCount = complaints
        .where((c) => c.status != ComplaintStatuses.selesai)
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${owner.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peran: ${UserRoles.label(owner.role)} • ${rooms.length} Total Kamar',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Ringkasan Operasional Kos',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _MetricSummaryCard(
              title: 'Kamar Terisi',
              value: '$occupiedCount / ${rooms.length}',
              subtitle: '$emptyCount kosong • $maintenanceCount perbaikan',
              icon: Icons.meeting_room_outlined,
              color: AppColors.success,
              onTap: () => onNavigateTab(1),
            ),
            _MetricSummaryCard(
              title: 'Perlu Verifikasi',
              value: '$waitingVerifyCount',
              subtitle: '$unpaidCount tagihan belum bayar',
              icon: Icons.fact_check_outlined,
              color: AppColors.warning,
              onTap: () => onNavigateTab(2),
            ),
            _MetricSummaryCard(
              title: 'Keluhan Aktif',
              value: '$activeComplaintCount',
              subtitle: 'Menunggu & sedang diproses',
              icon: Icons.build_circle_outlined,
              color: AppColors.info,
              onTap: () => onNavigateTab(3),
            ),
            _MetricSummaryCard(
              title: 'Siarkan Info',
              value: 'Pengumuman',
              subtitle: 'Kirim pesan ke semua penghuni',
              icon: Icons.campaign_outlined,
              color: AppColors.primary,
              onTap: () => showOwnerCreateAnnouncementDialog(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Pengumuman Kos Terbaru',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: () => showOwnerCreateAnnouncementDialog(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ),
        const SizedBox(height: 8),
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
                    'Belum ada pengumuman yang disiarkan ke penghuni.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              );
            }

            return Column(
              children: announcements.take(5).map((item) {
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
                      trailing: IconButton(
                        tooltip: 'Hapus pengumuman',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.danger,
                        ),
                        onPressed: () {
                          ref
                              .read(announcementsControllerProvider.notifier)
                              .deleteAnnouncement(item.id);
                        },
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

class _MetricSummaryCard extends StatelessWidget {
  const _MetricSummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, color: color, size: 20),
                ],
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
