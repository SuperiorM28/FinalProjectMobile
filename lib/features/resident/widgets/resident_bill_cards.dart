part of '../resident_bills_screen.dart';

class _DueDateWarningBanner extends StatelessWidget {
  const _DueDateWarningBanner({
    required this.diffDays,
    required this.shortDate,
  });

  final int diffDays;
  final String shortDate;

  @override
  Widget build(BuildContext context) {
    final String highlightText;
    final String prefixText;
    if (diffDays < 0) {
      prefixText = 'Tagihan sewa terlambat ';
      highlightText = '${-diffDays} hari';
    } else if (diffDays == 0) {
      prefixText = 'Jatuh tempo sewa ';
      highlightText = 'hari ini';
    } else {
      prefixText = 'Jatuh tempo sewa tinggal ';
      highlightText = '$diffDays hari lagi';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_rounded,
            color: Color(0xFFB91C1C),
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF991B1B),
                ),
                children: [
                  TextSpan(text: prefixText),
                  TextSpan(
                    text: highlightText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFB91C1C),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              shortDate,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCurrentBillCard extends StatelessWidget {
  const _HeroCurrentBillCard({
    required this.bill,
    required this.monthBills,
    required this.room,
    required this.roomNumberFallback,
    required this.hasRoom,
    required this.daysUntilDue,
    required this.onUploadTap,
  });

  final BillModel? bill;
  final List<BillModel> monthBills;
  final RoomModel? room;
  final String? roomNumberFallback;
  final bool hasRoom;
  final int daysUntilDue;
  final VoidCallback onUploadTap;

  String _formatNumberWithoutRp(num amount) {
    return CurrencyFormatter.formatRupiah(amount)
        .replaceFirst(RegExp(r'^Rp\s*'), '');
  }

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
    final isSingleExtraBill =
        allUnpaidAreExtra ||
        (!hasMultipleMonthBills && (activeBill?.isAdditionalCharge ?? false));
    final targetBillsForAmount = hasUnpaid ? unpaidMonthBills : monthBills;
    final amountValue = targetBillsForAmount.isNotEmpty
        ? targetBillsForAmount.fold<int>(0, (acc, b) => acc + b.amount)
        : (activeBill?.amount ?? room?.monthlyPrice ?? 0);
    final roomNumber =
        activeBill?.roomNumber ?? room?.roomNumber ?? roomNumberFallback ?? '-';

    String rightBadgeLabel = 'Belum Ada Tagihan';
    Color rightBadgeFg = ResidentPalette.primaryBlue;
    IconData rightBadgeIcon = Icons.check_circle_outline_rounded;

    if (activeBill != null) {
      if (activeBill.status == BillStatuses.belumBayar) {
        rightBadgeFg = const Color(0xFFDC2626);
        if (isSingleExtraBill) {
          rightBadgeIcon = Icons.receipt_long_outlined;
          rightBadgeLabel = 'Belum Bayar';
        } else {
          rightBadgeIcon = Icons.timer_outlined;
          rightBadgeLabel = daysUntilDue < 0
              ? 'Lewat ${-daysUntilDue} Hari'
              : (daysUntilDue == 0 ? 'Hari Ini' : 'Sisa $daysUntilDue Hari');
        }
      } else if (activeBill.status == BillStatuses.menungguVerifikasi) {
        rightBadgeFg = AppColors.warning;
        rightBadgeIcon = Icons.hourglass_top_rounded;
        rightBadgeLabel = 'Menunggu Verifikasi';
      } else {
        rightBadgeFg = AppColors.success;
        rightBadgeIcon = Icons.verified_rounded;
        rightBadgeLabel = 'Lunas';
      }
    }

    return Container(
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
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: activeBill?.status == BillStatuses.lunas
                      ? const Color(0xFF059669)
                      : const Color(0xFFB91C1C),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSingleExtraBill ? 'TAGIHAN' : 'TAGIHAN BULAN INI',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(rightBadgeIcon, size: 13, color: rightBadgeFg),
                    const SizedBox(width: 4),
                    Text(
                      rightBadgeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: rightBadgeFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Rp ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              Flexible(
                child: Text(
                  _formatNumberWithoutRp(amountValue),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasRoom
                      ? (hasUnpaid
                          ? (unpaidMonthBills.length == 1 &&
                                  unpaidMonthBills.first.isAdditionalCharge
                              ? '${unpaidMonthBills.first.displayExtraTitle} • Kamar $roomNumber'
                              : 'Kamar $roomNumber • ${unpaidMonthBills.length} tagihan belum dibayar')
                          : (isSingleExtraBill
                              ? '${activeBill!.displayExtraTitle} • Kamar $roomNumber'
                              : (hasMultipleMonthBills
                                  ? 'Kamar $roomNumber • ${room?.kosName ?? 'Kos Anda'} (${monthBills.length} tagihan)'
                                  : 'Kamar $roomNumber • ${room?.kosName ?? 'Kos Anda'}')))
                      : 'Belum terhubung ke kamar',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                  overflow: TextOverflow.ellipsis,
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
              onPressed: onUploadTap,
              icon: Icon(
                !hasRoom
                    ? Icons.vpn_key_outlined
                    : (activeBill?.status == BillStatuses.lunas
                        ? Icons.verified_rounded
                        : Icons.cloud_upload_rounded),
                size: 19,
                color: ResidentPalette.deepRoyalBlue,
              ),
              label: Text(
                !hasRoom
                    ? 'Masukkan Kode Undangan Kamar'
                    : (activeBill?.status == BillStatuses.menungguVerifikasi
                        ? 'Menunggu Verifikasi Pemilik'
                        : (activeBill?.status == BillStatuses.lunas
                            ? 'Tagihan Bulan Ini Sudah Lunas'
                            : 'Upload Bukti Pembayaran')),
                style: const TextStyle(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
