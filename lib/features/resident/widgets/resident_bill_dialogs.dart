part of '../resident_bills_screen.dart';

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

