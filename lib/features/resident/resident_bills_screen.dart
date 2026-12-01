import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../models/bill_model.dart';
import '../../models/kos_settings_model.dart';
import '../../models/room_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/kos_settings_provider.dart';
import '../../providers/rooms_provider.dart';
import 'join_room_sheet.dart';
import 'resident_info_dialog.dart';

part 'widgets/resident_bill_dialogs.dart';
part 'widgets/resident_bill_proof_dialog.dart';
part 'widgets/resident_bill_cards.dart';
part 'widgets/resident_bill_invoice_cards.dart';

/// Layar "Tagihan Penghuni" sesuai desain referensi KosKu Resident.
class ResidentBillsScreen extends ConsumerWidget {
  const ResidentBillsScreen({super.key});

  static const List<String> _shortIndoMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _romanMonths = <String>[
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
  ];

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

  String _formatShortDayMonth(DateTime date) {
    return '${date.day} ${_shortIndoMonths[date.month - 1]}';
  }

  String _formatShortFullDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${_shortIndoMonths[date.month - 1]} ${date.year}';
  }

  String _formatInvoiceNumber(BillModel bill) {
    final parts = bill.month.split('-');
    final year = parts.isNotEmpty ? parts[0] : '${bill.dueDate.year}';
    final mIndex = parts.length > 1
        ? (int.tryParse(parts[1]) ?? bill.dueDate.month)
        : bill.dueDate.month;
    final roman = _romanMonths[(mIndex - 1).clamp(0, 11)];
    final seq = (1 + (bill.id.hashCode.abs() % 999)).toString().padLeft(4, '0');
    return 'INV/$year/$roman/$seq';
  }

  int _daysUntilDue(DateTime dueDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return due.difference(today).inDays;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(residentBillStatusFilterProvider);
    final allBillsAsync = ref.watch(residentBillsStreamProvider);
    final filteredBillsAsync = ref.watch(filteredResidentBillsProvider);
    final currentUser = ref.watch(currentUserProfileProvider).asData?.value;
    final room = ref.watch(residentRoomProvider).asData?.value;

    final allBills = allBillsAsync.asData?.value ?? const [];
    final featuredBill = _pickFeaturedBill(allBills);
    final currentMonthKey = DateFormatter.toYearMonthKey(DateTime.now());
    final currentMonthBills =
        allBills.where((b) => b.month == currentMonthKey).toList();
    final monthBills = currentMonthBills.isNotEmpty
        ? currentMonthBills
        : (featuredBill != null
            ? allBills.where((b) => b.month == featuredBill.month).toList()
            : const <BillModel>[]);
    final unpaidFeatured =
        featuredBill?.status == BillStatuses.belumBayar ? featuredBill : null;

    return Scaffold(
      backgroundColor: ResidentPalette.pageBg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // 1. Banner Peringatan Jatuh Tempo (hanya untuk tagihan sewa bulanan belum bayar)
          if (unpaidFeatured != null && !unpaidFeatured.isAdditionalCharge) ...[
            _DueDateWarningBanner(
              diffDays: _daysUntilDue(unpaidFeatured.dueDate),
              shortDate: _formatShortDayMonth(unpaidFeatured.dueDate),
            ),
            const SizedBox(height: 14),
          ],

          // 2. Kartu Utama Biru "Tagihan Bulan Ini"
          _HeroCurrentBillCard(
            bill: featuredBill,
            monthBills: monthBills,
            room: room,
            roomNumberFallback: currentUser?.roomNumber,
            hasRoom: currentUser?.hasRoom ?? false,
            daysUntilDue:
                featuredBill != null ? _daysUntilDue(featuredBill.dueDate) : 0,
            onUploadTap: () {
              if (currentUser != null && !currentUser.hasRoom) {
                showJoinRoomSheet(context, resident: currentUser);
                return;
              }
              if (featuredBill != null &&
                  featuredBill.status == BillStatuses.belumBayar) {
                showResidentSubmitPaymentDialog(context, ref, featuredBill);
                return;
              }
              if (featuredBill != null) {
                showResidentBillProofDialog(
                  context,
                  featuredBill,
                  _formatInvoiceNumber(featuredBill),
                );
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Belum ada tagihan baru yang perlu dibayar.'),
                ),
              );
            },
          ),
          const SizedBox(height: 18),

          // 3. Seksi "Pembayaran Kos" (disinkronkan dari Pemilik Kos)
          _KosPaymentMethodsSection(
            hasRoom: currentUser != null && currentUser.hasRoom,
            settings: ref.watch(kosSettingsStreamProvider).asData?.value ??
                KosSettingsModel.empty,
          ),
          const SizedBox(height: 22),

          // 4. Header "Riwayat & Daftar Tagihan" + Filter Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Riwayat & Daftar Tagihan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                'Tahun ${DateTime.now().year}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _BillFilterTabChip(
                  label: 'Semua',
                  isSelected: selectedStatus == null,
                  onTap: () => ref
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                _BillFilterTabChip(
                  label: BillStatuses.label(BillStatuses.menungguVerifikasi),
                  isSelected:
                      selectedStatus == BillStatuses.menungguVerifikasi,
                  onTap: () => ref
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(BillStatuses.menungguVerifikasi),
                ),
                const SizedBox(width: 8),
                _BillFilterTabChip(
                  label: BillStatuses.label(BillStatuses.lunas),
                  isSelected: selectedStatus == BillStatuses.lunas,
                  onTap: () => ref
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(BillStatuses.lunas),
                ),
                const SizedBox(width: 8),
                _BillFilterTabChip(
                  label: BillStatuses.label(BillStatuses.belumBayar),
                  isSelected: selectedStatus == BillStatuses.belumBayar,
                  onTap: () => ref
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(BillStatuses.belumBayar),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 5. Daftar Kartu Invoice Tagihan
          filteredBillsAsync.when(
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
                'Gagal memuat daftar tagihan: $error',
                style: const TextStyle(color: AppColors.danger),
                textAlign: TextAlign.center,
              ),
            ),
            data: (bills) {
              if (bills.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 34,
                        color: ResidentPalette.primaryBlue,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Belum Ada Data Tagihan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Tagihan bulanan kamar Anda akan muncul di sini setelah diterbitkan pemilik kos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: bills.map((bill) {
                  final invoiceCode = _formatInvoiceNumber(bill);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ResidentInvoiceCard(
                      bill: bill,
                      invoiceCode: invoiceCode,
                      shortDueDate: _formatShortFullDate(bill.dueDate),
                      shortPaidDate: _formatShortFullDate(
                        bill.paidAt ?? bill.dueDate,
                      ),
                      onPayTap: () =>
                          showResidentSubmitPaymentDialog(context, ref, bill),
                      onCardTap: bill.status == BillStatuses.belumBayar
                          ? () => showResidentSubmitPaymentDialog(
                                context,
                                ref,
                                bill,
                              )
                          : () => showResidentBillProofDialog(
                                context,
                                bill,
                                invoiceCode,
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

