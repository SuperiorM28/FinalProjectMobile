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

/// Menampilkan modal "Unggah Bukti Bayar" sesuai desain referensi KosKu Resident.
/// Dapat dipanggil dari halaman Beranda maupun halaman Tagihan Penghuni.
Future<void> showResidentSubmitPaymentDialog(
  BuildContext context,
  WidgetRef ref,
  BillModel bill,
) async {
  final noteController = TextEditingController();
  DateTime selectedTransferDate = DateTime.now();
  PickedProofImage? attachedProof;
  bool isPickingProof = false;
  String? validationError;

  bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.88;

      return StatefulBuilder(
        builder: (context, setDialogState) {
          final isSubmitting = ref.watch(billsControllerProvider).isLoading;
          final today = DateTime.now();
          final dateLabel = isSameDay(selectedTransferDate, today)
              ? '${DateFormatter.formatDate(selectedTransferDate)} (Hari ini)'
              : DateFormatter.formatDate(selectedTransferDate);

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 430, maxHeight: maxHeight),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Header Modal
                    Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: ResidentPalette.primaryBlue,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Unggah Bukti Bayar',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Material(
                          color: ResidentPalette.softBlue,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(dialogContext).pop(),
                            child: const SizedBox(
                              width: 32,
                              height: 32,
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bill.isAdditionalCharge
                          ? '${bill.displayExtraTitle} • Kamar ${bill.roomNumber}'
                          : 'Periode ${DateFormatter.formatYearMonth(bill.month)} • Kamar ${bill.roomNumber}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Kotak Ringkasan Status & Total Ditransfer
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ResidentPalette.surfaceTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ResidentPalette.pillBlue,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '● ${BillStatuses.label(bill.status)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: ResidentPalette.primaryBlue,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(
                              height: 1,
                              color: Color(0xFFDCE4F2),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Ditransfer',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatRupiah(bill.amount),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  color: ResidentPalette.deepRoyalBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3. Tanggal Transfer
                    const Text(
                      'Tanggal Transfer',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Material(
                      color: const Color(0xFFF3F6FC),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedTransferDate,
                            firstDate: DateTime(today.year - 1),
                            lastDate: today.add(const Duration(days: 30)),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedTransferDate = picked);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 17,
                                color: Color(0xFF475569),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  dateLabel,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. Foto / File Bukti Transfer
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Foto / File Bukti Transfer',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Maks. 5 MB',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Material(
                      color: const Color(0xFFF3F6FC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: validationError != null
                              ? AppColors.danger
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: isPickingProof || isSubmitting
                            ? null
                            : () async {
                                setDialogState(() => isPickingProof = true);
                                try {
                                  final picked =
                                      await ImageProofHelper.pickAndCompress(
                                    dialogContext,
                                  );
                                  if (picked != null && dialogContext.mounted) {
                                    setDialogState(() {
                                      attachedProof = picked;
                                      validationError = null;
                                    });
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Gagal memuat bukti: $e'),
                                        backgroundColor: AppColors.danger,
                                      ),
                                    );
                                  }
                                } finally {
                                  if (dialogContext.mounted) {
                                    setDialogState(
                                      () => isPickingProof = false,
                                    );
                                  }
                                }
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                          child: isPickingProof
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: ResidentPalette.primaryBlue,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Memproses gambar bukti...',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: ResidentPalette.primaryBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : attachedProof == null
                                  ? Column(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFDCE7FE),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.cloud_upload_outlined,
                                            color: ResidentPalette.primaryBlue,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Ketuk untuk unggah bukti bayar',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Format JPG atau PNG (maks. 5 MB)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            _UploadSourceChip(
                                              icon: Icons.photo_camera_outlined,
                                              label: 'Kamera',
                                              onTap: () async {
                                                setDialogState(
                                                  () => isPickingProof = true,
                                                );
                                                try {
                                                  final picked =
                                                      await ImageProofHelper
                                                          .pickAndCompress(
                                                    dialogContext,
                                                    source: ImageSource.camera,
                                                  );
                                                  if (picked != null &&
                                                      dialogContext.mounted) {
                                                    setDialogState(() {
                                                      attachedProof = picked;
                                                      validationError = null;
                                                    });
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Gagal membuka kamera: $e',
                                                        ),
                                                        backgroundColor:
                                                            AppColors.danger,
                                                      ),
                                                    );
                                                  }
                                                } finally {
                                                  if (dialogContext.mounted) {
                                                    setDialogState(
                                                      () => isPickingProof =
                                                          false,
                                                    );
                                                  }
                                                }
                                              },
                                            ),
                                            const SizedBox(width: 10),
                                            _UploadSourceChip(
                                              icon:
                                                  Icons.photo_library_outlined,
                                              label: 'Galeri',
                                              onTap: () async {
                                                setDialogState(
                                                  () => isPickingProof = true,
                                                );
                                                try {
                                                  final picked =
                                                      await ImageProofHelper
                                                          .pickAndCompress(
                                                    dialogContext,
                                                    source: ImageSource.gallery,
                                                  );
                                                  if (picked != null &&
                                                      dialogContext.mounted) {
                                                    setDialogState(() {
                                                      attachedProof = picked;
                                                      validationError = null;
                                                    });
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Gagal memilih galeri: $e',
                                                        ),
                                                        backgroundColor:
                                                            AppColors.danger,
                                                      ),
                                                    );
                                                  }
                                                } finally {
                                                  if (dialogContext.mounted) {
                                                    setDialogState(
                                                      () => isPickingProof =
                                                          false,
                                                    );
                                                  }
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    )
                                  : Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Image.memory(
                                            attachedProof!.bytes,
                                            width: 54,
                                            height: 54,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Bukti Pembayaran Siap Dikirim',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF15803D),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${attachedProof!.fileName} • ${attachedProof!.formattedSize}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: Color(0xFF334155),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              const Text(
                                                'Ketuk untuk ganti gambar',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: ResidentPalette
                                                      .primaryBlue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Hapus bukti',
                                          onPressed: () {
                                            setDialogState(() {
                                              attachedProof = null;
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                        ),
                      ),
                    ),
                    if (validationError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        validationError!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // 5. Catatan Tambahan (Opsional)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Catatan Tambahan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Opsional',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Misal: Transfer a.n Dimas Kurniawan',
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF3F6FC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 6. Tombol Kirim Bukti Pembayaran
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ResidentPalette.deepRoyalBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                                onPressed: isSubmitting || isPickingProof
                                    ? null
                                    : () async {
                                        final userNote =
                                            noteController.text.trim();
                                        if (attachedProof == null &&
                                            userNote.isEmpty) {
                                          setDialogState(() {
                                            validationError =
                                                'Unggah bukti bayar atau isi catatan pengirim terlebih dahulu.';
                                          });
                                          return;
                                        }

                                        final transferDateStr =
                                            DateFormatter.formatDate(
                                          selectedTransferDate,
                                        );
                                        final composedNote = userNote.isEmpty
                                            ? 'Transfer tanggal $transferDateStr'
                                            : '$userNote • Tgl transfer: $transferDateStr';

                                        final ok = await ref
                                            .read(
                                              billsControllerProvider.notifier,
                                            )
                                            .submitBillPayment(
                                              billId: bill.id,
                                              paymentNote: composedNote,
                                              proofUrl: attachedProof?.dataUri,
                                            );
                                        if (!dialogContext.mounted) return;
                                        if (ok) {
                                          Navigator.of(dialogContext).pop();
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Bukti pembayaran berhasil dikirim dan menunggu verifikasi pemilik.',
                                              ),
                                              backgroundColor:
                                                  AppColors.success,
                                            ),
                                          );
                                        } else {
                                          final err = ref
                                              .read(billsControllerProvider)
                                              .error;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                err?.toString() ??
                                                    'Gagal mengirim bukti pembayaran.',
                                              ),
                                              backgroundColor: AppColors.danger,
                                            ),
                                          );
                                        }
                                      },
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 20),
                        label: const Text(
                          'Kirim Bukti Pembayaran',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _UploadSourceChip extends StatelessWidget {
  const _UploadSourceChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFDCE7FE)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: ResidentPalette.primaryBlue),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ResidentPalette.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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

/// Dialog detail & bukti pembayaran yang sudah dikirim penghuni kepada pemilik.
Future<void> showResidentBillProofDialog(
  BuildContext context,
  BillModel bill,
  String invoiceCode,
) {
  final isPaid = bill.status == BillStatuses.lunas;
  final isWaiting = bill.status == BillStatuses.menungguVerifikasi;
  final isExtra = bill.isAdditionalCharge;
  final proofBytes = ImageProofHelper.decodeDataUri(bill.proofUrl);
  final hasNetworkProof = proofBytes == null &&
      (bill.proofUrl?.startsWith('http://') == true ||
          bill.proofUrl?.startsWith('https://') == true);

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.85;
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 430, maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isPaid
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        isPaid
                            ? Icons.verified_rounded
                            : Icons.receipt_long_rounded,
                        size: 20,
                        color: isPaid
                            ? const Color(0xFF0F766E)
                            : ResidentPalette.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bukti Pembayaran',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '$invoiceCode • Kamar ${bill.roomNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: const Color(0xFF475569),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Ringkasan tagihan
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              isExtra
                                  ? bill.displayExtraTitle
                                  : 'Periode ${DateFormatter.formatYearMonth(bill.month)}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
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
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: Color(0xFFDCE4F2)),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Nominal Pembayaran',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatRupiah(bill.amount),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: ResidentPalette.deepRoyalBlue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isPaid
                                ? 'Tanggal Terverifikasi'
                                : (isExtra
                                    ? 'Tanggal Tagihan'
                                    : 'Jatuh Tempo'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                          Text(
                            DateFormatter.formatDate(
                              isPaid ? (bill.paidAt ?? bill.dueDate) : bill.dueDate,
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (bill.paymentNote != null &&
                    bill.paymentNote!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Catatan Pembayaran',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      bill.paymentNote!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),
                const Text(
                  'Foto Bukti Transfer',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                if (proofBytes != null || hasNetworkProof)
                  GestureDetector(
                    onTap: () {
                      showDialog<void>(
                        context: dialogContext,
                        barrierColor: Colors.black87,
                        builder: (zoomCtx) => Dialog(
                          backgroundColor: Colors.transparent,
                          insetPadding: const EdgeInsets.all(12),
                          child: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 4.0,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: proofBytes != null
                                      ? Image.memory(
                                          proofBytes,
                                          fit: BoxFit.contain,
                                        )
                                      : Image.network(
                                          bill.proofUrl!,
                                          fit: BoxFit.contain,
                                        ),
                                ),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => Navigator.of(zoomCtx).pop(),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxHeight: 260),
                            color: const Color(0xFFF1F5F9),
                            child: proofBytes != null
                                ? Image.memory(proofBytes, fit: BoxFit.contain)
                                : Image.network(
                                    bill.proofUrl!,
                                    fit: BoxFit.contain,
                                  ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Ketuk untuk perbesar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.image_not_supported_outlined,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tidak ada foto bukti transfer yang dilampirkan.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),

                SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ResidentPalette.deepRoyalBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
