import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/role_bottom_nav.dart';
import '../../models/announcement_model.dart';
import '../../models/bill_model.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/kos_settings_provider.dart';
import '../../providers/rooms_provider.dart';
import 'join_room_sheet.dart';
import 'resident_bills_screen.dart';
import 'resident_complaints_screen.dart';
import 'resident_info_dialog.dart';

part 'widgets/resident_home_cards.dart';
part 'widgets/resident_home_featured_cards.dart';

/// Kerangka layar utama Penghuni (`penghuni` - branch `feature/fe-resident`).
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
    final personalNotifications =
        ref.watch(residentPersonalNotificationsProvider);
    final room = ref.watch(residentRoomProvider).asData?.value;

    const titles = <String>[
      'Beranda Penghuni',
      'Tagihan Penghuni',
      'Keluhan Penghuni',
    ];

    final hasNotificationDot = ref.watch(residentHasUnreadNotificationProvider);

    final pages = <Widget>[
      _ResidentDashboardTab(
        resident: widget.resident,
        onNavigateTab: (index) => setState(() => _selectedTab = index),
      ),
      const ResidentBillsScreen(),
      const ResidentComplaintsScreen(),
    ];

    return Scaffold(
      backgroundColor: ResidentPalette.pageBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        toolbarHeight: 66,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9)),
        ),
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.apartment_rounded,
                color: ResidentPalette.darkBlue,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'KOSKU PENGHUNI',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    titles[_selectedTab],
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () {
              final sig = ref.read(residentNotificationSignatureProvider);
              ref.read(residentSeenNotificationProvider.notifier).markSeen(sig);
              showResidentAnnouncementsSheet(
                context,
                personalNotifications,
                title: 'Notifikasi',
                emptyMessage: 'Belum ada notifikasi pengingat tagihan.',
                headerIcon: Icons.notifications_active_outlined,
              );
            },
            icon: Badge(
              isLabelVisible: hasNotificationDot,
              smallSize: 8,
              backgroundColor: const Color(0xFFDC2626),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF475569),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14, left: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => showResidentProfileSheet(
                context,
                ref,
                resident: widget.resident,
                room: room,
              ),
              child: const CircleAvatar(
                radius: 17,
                backgroundColor: ResidentPalette.primaryBlue,
                child: Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: pages,
      ),
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            indicatorColor: ResidentPalette.pillBlue,
            elevation: 3,
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: ResidentPalette.primaryBlue);
              }
              return const IconThemeData(color: Color(0xFF64748B));
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? ResidentPalette.primaryBlue
                    : const Color(0xFF64748B),
              );
            }),
          ),
        ),
        child: RoleBottomNav(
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
      ),
    );
  }
}

class _ResidentDashboardTab extends ConsumerWidget {
  const _ResidentDashboardTab({
    required this.resident,
    required this.onNavigateTab,
  });

  final UserModel resident;
  final ValueChanged<int> onNavigateTab;

  /// Memilih tagihan paling relevan untuk ditampilkan pada kartu utama Beranda.
  BillModel? _pickFeaturedBill(List<BillModel> bills) {
    if (bills.isEmpty) return null;

    final unpaid = bills
        .where((b) => b.status == BillStatuses.belumBayar)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    if (unpaid.isNotEmpty) return unpaid.first;

    final waiting = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .toList();
    if (waiting.isNotEmpty) return waiting.first;

    return bills.first;
  }

  /// Memilih keluhan aktif terbaru (atau keluhan terakhir bila semua sudah selesai).
  ComplaintModel? _pickFeaturedComplaint(List<ComplaintModel> complaints) {
    if (complaints.isEmpty) return null;
    final active = complaints
        .where((c) => c.status != ComplaintStatuses.selesai)
        .toList();
    if (active.isNotEmpty) return active.first;
    return complaints.first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(residentRoomProvider).asData?.value;
    final bills =
        ref.watch(residentBillsStreamProvider).asData?.value ?? const [];
    final complaints =
        ref.watch(residentComplaintsStreamProvider).asData?.value ?? const [];
    final announcements = ref.watch(residentBroadcastsProvider);
    final kosSettings = ref.watch(kosSettingsStreamProvider).asData?.value;
    final displayKosName = resident.hasRoom
        ? (room?.kosName ??
            ((kosSettings?.kosName.isNotEmpty ?? false)
                ? kosSettings!.kosName
                : 'Kos Anda'))
        : 'Belum terhubung ke kos';

    final featuredBill = _pickFeaturedBill(bills);
    final currentMonthKey = DateFormatter.toYearMonthKey(DateTime.now());
    final currentMonthBills =
        bills.where((b) => b.month == currentMonthKey).toList();
    final monthBills = currentMonthBills.isNotEmpty
        ? currentMonthBills
        : (featuredBill != null
            ? bills.where((b) => b.month == featuredBill.month).toList()
            : const <BillModel>[]);
    final featuredComplaint = _pickFeaturedComplaint(complaints);
    final activeComplaintCount = complaints
        .where((c) => c.status != ComplaintStatuses.selesai)
        .length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // 1. Bagian Sapaan & Badge Kamar
        _GreetingHeaderSection(
          resident: resident,
          room: room,
          kosName: displayKosName,
          onTapJoinRoom: () => showJoinRoomSheet(context, resident: resident),
        ),
        const SizedBox(height: 16),

        // 2. Banner Onboarding Kamar (tampil bila penghuni belum punya kamar)
        if (!resident.hasRoom) ...[
          _JoinRoomPromptBanner(
            onJoinTap: () => showJoinRoomSheet(context, resident: resident),
          ),
          const SizedBox(height: 16),
        ],

        // 3. Banner Pengumuman Kos (Kuning/Oranye hangat)
        _AnnouncementHighlightBanner(
          latestAnnouncement:
              announcements.isNotEmpty ? announcements.first : null,
          totalCount: announcements.length,
          onTap: () => showResidentAnnouncementsSheet(context, announcements),
        ),
        const SizedBox(height: 16),

        // 4. Kartu Tagihan Bulan Ini
        _MonthlyBillFeaturedCard(
          bill: featuredBill,
          monthBills: monthBills,
          room: room,
          hasRoom: resident.hasRoom,
          onPayTap: (bill) =>
              showResidentSubmitPaymentDialog(context, ref, bill),
          onViewBillsTap: () {
            ref.read(residentBillStatusFilterProvider.notifier).setFilter(null);
            onNavigateTab(1);
          },
          onJoinRoomTap: () => showJoinRoomSheet(context, resident: resident),
        ),
        const SizedBox(height: 22),

        // 5. Status Laporan Terkini
        _RecentComplaintSection(
          complaint: featuredComplaint,
          activeCount: activeComplaintCount,
          onTapSection: () {
            ref
                .read(residentComplaintStatusFilterProvider.notifier)
                .setFilter(null);
            onNavigateTab(2);
          },
        ),
        const SizedBox(height: 22),

        // 6. Aksi Cepat Penghuni (Grid 2x2 bebas overflow)
        const Text(
          'Aksi Cepat Penghuni',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.history_rounded,
                iconColor: ResidentPalette.primaryBlue,
                iconBg: ResidentPalette.softBlue,
                title: 'Riwayat Tagihan',
                subtitle: 'Semua kwitansi lunas',
                onTap: () {
                  final hasPaidBills =
                      bills.any((b) => b.status == BillStatuses.lunas);
                  ref
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(hasPaidBills ? BillStatuses.lunas : null);
                  onNavigateTab(1);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.handyman_outlined,
                iconColor: const Color(0xFFDC2626),
                iconBg: ResidentPalette.softBlue,
                title: 'Lapor Kerusakan',
                subtitle: 'Kirim foto & kendala',
                onTap: () {
                  if (!resident.hasRoom) {
                    showJoinRoomSheet(context, resident: resident);
                    return;
                  }
                  showResidentCreateComplaintDialog(context, ref, resident);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.chat_outlined,
                iconColor: ResidentPalette.primaryBlue,
                iconBg: ResidentPalette.softBlue,
                title: 'Kontak Pemilik',
                subtitle: 'WhatsApp Pengelola Kos',
                onTap: () => showResidentOwnerContactDialog(
                  context,
                  onNavigateToComplaints: () => onNavigateTab(2),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.gavel_rounded,
                iconColor: const Color(0xFF0F766E),
                iconBg: ResidentPalette.softBlue,
                title: 'Tata Tertib Kos',
                subtitle: 'Jam malam & tamu',
                onTap: () => showResidentKosInfoDialog(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
