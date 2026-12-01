part of '../resident_bills_screen.dart';

class _KosPaymentMethodsSection extends StatelessWidget {
  const _KosPaymentMethodsSection({
    required this.hasRoom,
    required this.settings,
  });

  final bool hasRoom;
  final KosSettingsModel settings;

  void _copyAccount(BuildContext context, String label, String rawNumber) {
    Clipboard.setData(ClipboardData(text: rawNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Nomor rekening $label ($rawNumber) disalin.')),
    );
  }

  String _shortBankBadge(String bankName) {
    final upper = bankName.toUpperCase();
    if (upper.contains('BCA')) return 'BCA';
    if (upper.contains('BNI')) return 'BNI';
    if (upper.contains('BRI')) return 'BRI';
    if (upper.contains('MANDIRI')) return 'MDR';
    if (upper.contains('BSI')) return 'BSI';
    return bankName.length >= 3
        ? bankName.substring(0, 3).toUpperCase()
        : bankName.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5FB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Pembayaran Kos
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ResidentPalette.primaryBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pembayaran Kos',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Rekening resmi sewa dari pemilik kos',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E8F0),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_outlined,
                  size: 17,
                  color: ResidentPalette.darkBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (!hasRoom)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'Gabung ke kamar kos terlebih dahulu untuk melihat rekening pembayaran dari pemilik kos.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            )
          else if (settings.bankAccounts.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'Pemilik kos belum menambahkan rekening pembayaran.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            )
          else
            ...settings.bankAccounts.asMap().entries.map((entry) {
              final index = entry.key;
              final acc = entry.value;
              final badge = _shortBankBadge(acc.bankName);
              final isBni = badge == 'BNI';
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index < settings.bankAccounts.length - 1 ? 10 : 0,
                ),
                child: _BankAccountCard(
                  badgeText: badge,
                  badgeBg:
                      isBni ? const Color(0xFFEA580C) : const Color(0xFFDBEAFE),
                  badgeFg: isBni ? Colors.white : ResidentPalette.primaryBlue,
                  bankName: acc.bankName,
                  accountInfo: '${acc.accountNumber} • ${acc.accountHolder}',
                  onTap: () => _copyAccount(
                    context,
                    badge,
                    acc.accountNumber.replaceAll(RegExp(r'[^0-9]'), ''),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _BankAccountCard extends StatelessWidget {
  const _BankAccountCard({
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.bankName,
    required this.accountInfo,
    required this.onTap,
  });

  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final String bankName;
  final String accountInfo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bankName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      accountInfo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE7FE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '● Aktif',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: ResidentPalette.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillFilterTabChip extends StatelessWidget {
  const _BillFilterTabChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? ResidentPalette.deepRoyalBlue : const Color(0xFFE4ECFB),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResidentInvoiceCard extends StatelessWidget {
  const _ResidentInvoiceCard({
    required this.bill,
    required this.invoiceCode,
    required this.shortDueDate,
    required this.shortPaidDate,
    required this.onPayTap,
    required this.onCardTap,
  });

  final BillModel bill;
  final String invoiceCode;
  final String shortDueDate;
  final String shortPaidDate;
  final VoidCallback onPayTap;
  final VoidCallback onCardTap;

  @override
  Widget build(BuildContext context) {
    final isPaid = bill.status == BillStatuses.lunas;
    final isWaiting = bill.status == BillStatuses.menungguVerifikasi;
    final isExtra = bill.isAdditionalCharge;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onCardTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          // Header Invoice & Pill Status
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFCCFBF1)
                      : const Color(0xFFDCE7FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isPaid
                      ? Icons.check_circle_outline_rounded
                      : Icons.receipt_long_outlined,
                  size: 20,
                  color: isPaid
                      ? const Color(0xFF0F766E)
                      : ResidentPalette.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isExtra
                          ? bill.displayExtraTitle
                          : 'Periode ${DateFormatter.formatYearMonth(bill.month)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      invoiceCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFF065F46)
                      : (isWaiting
                          ? AppColors.warningContainer
                          : const Color(0xFFFEE2E2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isPaid
                      ? '✓ Lunas'
                      : '● ${BillStatuses.label(bill.status)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isPaid
                        ? Colors.white
                        : (isWaiting
                            ? AppColors.warning
                            : const Color(0xFFB91C1C)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kotak Ringkasan Nominal & Tanggal
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F7FC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPaid ? 'NOMINAL TERBAYAR' : 'TOTAL TAGIHAN',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      CurrencyFormatter.formatRupiah(bill.amount),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: isPaid
                            ? const Color(0xFF0F172A)
                            : ResidentPalette.deepRoyalBlue,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isPaid
                          ? 'TERVERIFIKASI'
                          : (isExtra ? 'TANGGAL TAGIHAN' : 'JATUH TEMPO'),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPaid
                              ? Icons.done_all_rounded
                              : (isExtra
                                  ? Icons.calendar_today_outlined
                                  : Icons.event_outlined),
                          size: 14,
                          color: isPaid
                              ? const Color(0xFF0F766E)
                              : (isExtra
                                  ? const Color(0xFF475569)
                                  : const Color(0xFFDC2626)),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPaid ? shortPaidDate : shortDueDate,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isPaid
                                ? const Color(0xFF0F766E)
                                : (isExtra
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFDC2626)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (bill.status == BillStatuses.belumBayar) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: ResidentPalette.deepRoyalBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: onPayTap,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text(
                  'Bayar / Unggah Bukti',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  Icons.receipt_outlined,
                  size: 14,
                  color: isPaid
                      ? const Color(0xFF0F766E)
                      : ResidentPalette.primaryBlue,
                ),
                const SizedBox(width: 5),
                Text(
                  'Lihat bukti pembayaran',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isPaid
                        ? const Color(0xFF0F766E)
                        : ResidentPalette.primaryBlue,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: isPaid
                      ? const Color(0xFF0F766E)
                      : ResidentPalette.primaryBlue,
                ),
              ],
            ),
          ],
        ],
          ),
        ),
      ),
    );
  }
}

