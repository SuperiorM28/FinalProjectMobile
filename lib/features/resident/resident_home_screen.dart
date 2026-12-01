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

class _GreetingHeaderSection extends StatelessWidget {
  const _GreetingHeaderSection({
    required this.resident,
    required this.room,
    required this.kosName,
    required this.onTapJoinRoom,
  });

  final UserModel resident;
  final RoomModel? room;
  final String kosName;
  final VoidCallback onTapJoinRoom;

  @override
  Widget build(BuildContext context) {
    final String badgeText;
    if (resident.hasRoom) {
      final number = room?.roomNumber ?? resident.roomNumber ?? '-';
      final extra = room?.floor ?? room?.roomType;
      badgeText = extra != null && extra.isNotEmpty
          ? 'Kamar $number • $extra'
          : 'Kamar $number';
    } else {
      badgeText = 'Belum Ada Kamar • Gabung';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: resident.hasRoom ? null : onTapJoinRoom,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: resident.hasRoom
                        ? ResidentPalette.pillBlue
                        : ResidentPalette.amberBg,
                    borderRadius: BorderRadius.circular(20),
                    border: resident.hasRoom
                        ? null
                        : Border.all(color: ResidentPalette.amberBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        resident.hasRoom
                            ? Icons.apartment_rounded
                            : Icons.vpn_key_rounded,
                        size: 14,
                        color: resident.hasRoom
                            ? ResidentPalette.darkBlue
                            : ResidentPalette.amberTitle,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: resident.hasRoom
                                ? ResidentPalette.darkBlue
                                : ResidentPalette.amberTitle,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Halo, ${resident.name} 👋',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                kosName,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JoinRoomPromptBanner extends StatelessWidget {
  const _JoinRoomPromptBanner({required this.onJoinTap});

  final VoidCallback onJoinTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ResidentPalette.pillBlue, width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ResidentPalette.softBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              color: ResidentPalette.primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aktifkan Kamar Anda',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Masukkan kode undangan 6 digit dari pemilik kos.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ResidentPalette.primaryBlue,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: onJoinTap,
            child: const Text('Gabung'),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementHighlightBanner extends StatelessWidget {
  const _AnnouncementHighlightBanner({
    required this.latestAnnouncement,
    required this.totalCount,
    required this.onTap,
  });

  final AnnouncementModel? latestAnnouncement;
  final int totalCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = latestAnnouncement?.title ?? 'Informasi Lingkungan Kos';
    final message = latestAnnouncement?.message ??
        'Belum ada pengumuman darurat saat ini. Ketuk di sini untuk melihat papan pengumuman kos.';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFFEF9E7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ResidentPalette.amberBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ResidentPalette.amberIcon,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ResidentPalette.amberBadge,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '● PENGUMUMAN KOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        if (totalCount > 1) ...[
                          const Spacer(),
                          Text(
                            '+${totalCount - 1} lainnya',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: ResidentPalette.amberTitle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: ResidentPalette.amberTitle,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ResidentPalette.amberBody,
                        height: 1.42,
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

class _MonthlyBillFeaturedCard extends StatelessWidget {
  const _MonthlyBillFeaturedCard({
    required this.bill,
    required this.monthBills,
    required this.room,
    required this.hasRoom,
    required this.onPayTap,
    required this.onViewBillsTap,
    required this.onJoinRoomTap,
  });

  final BillModel? bill;
  final List<BillModel> monthBills;
  final RoomModel? room;
  final bool hasRoom;
  final ValueChanged<BillModel> onPayTap;
  final VoidCallback onViewBillsTap;
  final VoidCallback onJoinRoomTap;

  @override
  Widget build(BuildContext context) {
    final activeBill = bill;
    final unpaidMonthBills = monthBills
        .where((b) => b.status == BillStatuses.belumBayar)
        .toList();
    final hasUnpaid = unpaidMonthBills.isNotEmpty;
    final hasMultipleMonthBills = monthBills.length > 1;
    final allUnpaidAreExtra =
        hasUnpaid && unpaidMonthBills.every((b) => b.isAdditionalCharge);
    final isExtraBill =
        allUnpaidAreExtra ||
        (!hasMultipleMonthBills && (activeBill?.isAdditionalCharge ?? false));

    // Hitung badge sisa hari / status tagihan
    String badgeText = 'Tidak Ada Tagihan';
    Color badgeBg = const Color(0xFFF1F5F9);
    Color badgeFg = const Color(0xFF475569);
    IconData badgeIcon = Icons.check_circle_outline;

    if (activeBill != null) {
      if (hasUnpaid || activeBill.status == BillStatuses.belumBayar) {
        if (isExtraBill) {
          badgeBg = const Color(0xFFFEE2E2);
          badgeFg = const Color(0xFFDC2626);
          badgeIcon = Icons.receipt_long_outlined;
          badgeText = 'Belum Bayar';
        } else {
          final rentDueBill = unpaidMonthBills
                  .where((b) => !b.isAdditionalCharge)
                  .firstOrNull ??
              activeBill;
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final due = DateTime(
            rentDueBill.dueDate.year,
            rentDueBill.dueDate.month,
            rentDueBill.dueDate.day,
          );
          final diffDays = due.difference(today).inDays;

          badgeBg = const Color(0xFFFEE2E2);
          badgeFg = const Color(0xFFDC2626);
          badgeIcon = Icons.timer_outlined;
          if (diffDays < 0) {
            badgeText = 'Lewat ${-diffDays} Hari';
          } else if (diffDays == 0) {
            badgeText = 'Hari Ini';
          } else {
            badgeText = 'Sisa $diffDays Hari';
          }
        }
      } else if (activeBill.status == BillStatuses.menungguVerifikasi) {
        badgeBg = AppColors.warningContainer;
        badgeFg = AppColors.warning;
        badgeIcon = Icons.hourglass_top_rounded;
        badgeText = BillStatuses.label(activeBill.status);
      } else {
        badgeBg = AppColors.successContainer;
        badgeFg = AppColors.success;
        badgeIcon = Icons.verified_rounded;
        badgeText = BillStatuses.label(activeBill.status);
      }
    }

    final periodTitle = activeBill != null
        ? (unpaidMonthBills.length == 1 && unpaidMonthBills.first.isAdditionalCharge
            ? unpaidMonthBills.first.displayExtraTitle
            : (!hasMultipleMonthBills && activeBill.isAdditionalCharge
                ? activeBill.displayExtraTitle
                : 'Periode ${DateFormatter.formatYearMonth(activeBill.month)}'))
        : 'Periode ${DateFormatter.formatYearMonth(DateFormatter.toYearMonthKey(DateTime.now()))}';

    final targetBillsForAmount =
        hasUnpaid ? unpaidMonthBills : monthBills;
    final totalDisplayAmount = targetBillsForAmount.isNotEmpty
        ? targetBillsForAmount.fold<int>(0, (acc, b) => acc + b.amount)
        : (activeBill?.amount ?? room?.monthlyPrice ?? 0);

    final displayAmount = activeBill != null || monthBills.isNotEmpty
        ? CurrencyFormatter.formatRupiah(totalDisplayAmount)
        : (room != null
            ? CurrencyFormatter.formatRupiah(room!.monthlyPrice)
            : 'Rp 0');

    final String dueSubtitle;
    if (activeBill == null) {
      dueSubtitle = hasRoom
          ? 'Belum ada tagihan baru yang diterbitkan pemilik'
          : 'Hubungkan kamar untuk melihat tagihan bulanan';
    } else if (hasUnpaid) {
      final unpaidCount = unpaidMonthBills.length;
      if (allUnpaidAreExtra) {
        dueSubtitle = unpaidCount == 1
            ? 'Tanggal tagihan: ${DateFormatter.formatDate(unpaidMonthBills.first.dueDate)}'
            : '$unpaidCount tagihan belum dibayar';
      } else {
        final rentDueBill = unpaidMonthBills
                .where((b) => !b.isAdditionalCharge)
                .firstOrNull ??
            activeBill;
        dueSubtitle = unpaidCount > 1
            ? '$unpaidCount tagihan belum dibayar • Jatuh tempo: ${DateFormatter.formatDate(rentDueBill.dueDate)}'
            : 'Jatuh tempo: ${DateFormatter.formatDate(rentDueBill.dueDate)}';
      }
    } else if (activeBill.status == BillStatuses.lunas) {
      dueSubtitle = hasMultipleMonthBills
          ? 'Semua ${monthBills.length} tagihan bulan ini sudah lunas'
          : (activeBill.isAdditionalCharge
              ? 'Tagihan tambahan ini sudah lunas'
              : 'Tagihan periode ini sudah lunas');
    } else {
      dueSubtitle = activeBill.isAdditionalCharge
          ? 'Tanggal tagihan: ${DateFormatter.formatDate(activeBill.dueDate)}'
          : 'Jatuh tempo: ${DateFormatter.formatDate(activeBill.dueDate)}';
    }

    final dueSubtitleColor = activeBill == null
        ? const Color(0xFF64748B)
        : (activeBill.status == BillStatuses.belumBayar
            ? (isExtraBill
                ? const Color(0xFF475569)
                : const Color(0xFFDC2626))
            : (activeBill.status == BillStatuses.menungguVerifikasi
                ? AppColors.warning
                : AppColors.success));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ResidentPalette.softBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: ResidentPalette.primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isExtraBill ? 'TAGIHAN' : 'TAGIHAN BULAN INI',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      periodTitle,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 13, color: badgeFg),
                    const SizedBox(width: 4),
                    Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ResidentPalette.surfaceTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeBill?.status == BillStatuses.lunas
                      ? 'Nominal tagihan terakhir'
                      : 'Total yang harus dibayar',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  displayAmount,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F3CC9),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dueSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: dueSubtitleColor,
                  ),
                ),
              ],
            ),
          ),
          if (activeBill?.status != BillStatuses.menungguVerifikasi) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: ResidentPalette.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  if (!hasRoom) {
                    onJoinRoomTap();
                    return;
                  }
                  if (activeBill != null &&
                      activeBill.status == BillStatuses.belumBayar) {
                    onPayTap(activeBill);
                    return;
                  }
                  onViewBillsTap();
                },
                icon: Icon(
                  !hasRoom
                      ? Icons.vpn_key_outlined
                      : (activeBill?.status == BillStatuses.belumBayar
                          ? Icons.payments_outlined
                          : Icons.receipt_long_outlined),
                  size: 20,
                ),
                label: Text(
                  !hasRoom
                      ? 'Masukkan Kode Kamar'
                      : (activeBill?.status == BillStatuses.belumBayar
                          ? 'Bayar & Kirim Bukti Transfer'
                          : 'Lihat Riwayat Tagihan'),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentComplaintSection extends StatelessWidget {
  const _RecentComplaintSection({
    required this.complaint,
    required this.activeCount,
    required this.onTapSection,
  });

  final ComplaintModel? complaint;
  final int activeCount;
  final VoidCallback onTapSection;

  @override
  Widget build(BuildContext context) {
    final item = complaint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.engineering_outlined,
              size: 20,
              color: ResidentPalette.primaryBlue,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Status Laporan Terkini',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE0E7FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$activeCount Aktif',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: ResidentPalette.primaryBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTapSection,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: item == null
                  ? Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: ResidentPalette.softBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.check_circle_outline_rounded,
                            color: ResidentPalette.primaryBlue,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Belum ada laporan aktif',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Fasilitas kamar Anda tercatat dalam kondisi baik.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: ResidentPalette.softBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.build_rounded,
                            color: ResidentPalette.primaryBlue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.complaintStatusBackground(
                              item.status,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '● ${ComplaintStatuses.label(item.status)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.complaintStatusColor(
                                item.status,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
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
