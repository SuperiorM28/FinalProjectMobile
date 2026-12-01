part of '../resident_home_screen.dart';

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
