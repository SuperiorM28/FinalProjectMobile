part of '../owner_rooms_screen.dart';

/// Dialog tambah / edit data kamar yang dapat dipanggil dari berbagai layar pemilik.
Future<void> showOwnerAddOrEditRoomDialog(
  BuildContext context,
  WidgetRef ref, {
  RoomModel? existingRoom,
  String? kosId,
  String kosName = 'Kos Saya',
}) async {
  final formKey = GlobalKey<FormState>();
  final numberController = TextEditingController(
    text: existingRoom?.roomNumber ?? '',
  );
  final floorController = TextEditingController(
    text: existingRoom?.floor ?? '',
  );
  final priceController = TextEditingController(
    text: existingRoom != null
        ? _formatThousandDots(existingRoom.monthlyPrice)
        : '',
  );

  String selectedType = existingRoom?.roomType ?? 'Standard';
  bool isSaving = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (stateContext, setDialogState) {
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag bar accent
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFBFDBFE),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Header
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.meeting_room_outlined,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                existingRoom == null
                                    ? 'Tambah Kamar Baru'
                                    : 'Ubah Data Kamar',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_work_rounded,
                                    size: 12,
                                    color: Color(0xFF2563EB),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      kosName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(dialogContext).pop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Field 1: Nomor Kamar *
                    const Row(
                      children: [
                        Text(
                          'Nomor Kamar ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: numberController,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: '205',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        prefixIcon: const Icon(
                          Icons.door_front_door_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Nomor kamar wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Field 2: Tipe Kamar *
                    const Row(
                      children: [
                        Text(
                          'Tipe Kamar ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: ['Standard', 'Deluxe', 'VIP']
                              .contains(selectedType)
                          ? selectedType
                          : 'Standard',
                      dropdownColor: Colors.white,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.bed_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      items: ['Standard', 'Deluxe', 'VIP']
                          .map(
                            (type) => DropdownMenuItem<String>(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // Field 3: Harga Sewa (Rp) *
                    const Row(
                      children: [
                        Text(
                          'Harga Sewa (Rp) ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          '*',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        _RoomPriceFormatter(),
                      ],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: '1.500.000',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                        prefixIcon: const Icon(
                          Icons.payments_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        suffixText: '/ bulan',
                        suffixStyle: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF2563EB),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        final parsed =
                            CurrencyFormatter.parseDigits(val ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Masukkan nominal sewa yang valid.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // Tombol Simpan & Tambah Kamar
                    ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSaving = true);
                              try {
                                final price = CurrencyFormatter.parseDigits(
                                  priceController.text,
                                )!;
                                final controller =
                                    ref.read(roomsControllerProvider.notifier);

                                bool ok;
                                if (existingRoom == null) {
                                  ok = await controller.createRoom(
                                    kosId: kosId,
                                    kosName: kosName,
                                    roomNumber: numberController.text,
                                    roomType: selectedType,
                                    floor: floorController.text,
                                    monthlyPrice: price,
                                    status: RoomStatuses.kosong,
                                  );
                                } else {
                                  final cleanedFloor =
                                      floorController.text.trim();
                                  ok = await controller.updateRoom(
                                    existingRoom.copyWith(
                                      roomNumber: numberController.text.trim(),
                                      roomType: selectedType,
                                      floor: cleanedFloor.isEmpty
                                          ? null
                                          : cleanedFloor,
                                      monthlyPrice: price,
                                      status: existingRoom.isOccupied
                                          ? RoomStatuses.terisi
                                          : RoomStatuses.kosong,
                                    ),
                                  );
                                }

                                if (!dialogContext.mounted) return;
                                if (ok) {
                                  Navigator.of(dialogContext).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        existingRoom == null
                                            ? 'Kamar ${numberController.text.trim()} berhasil ditambahkan!'
                                            : 'Data kamar berhasil diperbarui!',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                } else {
                                  final error =
                                      ref.read(roomsControllerProvider).error;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        error?.toString() ??
                                            'Gagal menyimpan data kamar. Coba lagi.',
                                      ),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal menyimpan kamar: $e'),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } finally {
                                if (dialogContext.mounted) {
                                  setDialogState(() => isSaving = false);
                                }
                              }
                            },
                      icon: isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: Colors.white,
                            ),
                      label: Text(
                        existingRoom == null
                            ? 'Simpan & Tambah Kamar'
                            : 'Simpan Perubahan',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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

String _formatThousandDots(int number) {
  final digits = number.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final reverseIndex = digits.length - i;
    buffer.write(digits[i]);
    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write('.');
    }
  }
  return buffer.toString();
}

class _RoomPriceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digitsOnly) ?? 0;
    final formatted = _formatThousandDots(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _RoomQrCodePainter extends CustomPainter {
  _RoomQrCodePainter({required this.data})
      : _qr = zxing.Encoder.encode(
          data,
          zxing.ErrorCorrectionLevel.h,
        );

  final String data;
  final zxing.QRCode _qr;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = _qr.matrix;
    if (matrix == null) return;

    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final cols = matrix.width;
    final rows = matrix.height;
    if (cols <= 0 || rows <= 0) return;

    // Quiet zone 1 modul di sekeliling QR agar mudah terbaca kamera/galeri
    const quietZone = 1;
    final totalCols = cols + quietZone * 2;
    final totalRows = rows + quietZone * 2;
    final cellW = size.width / totalCols;
    final cellH = size.height / totalRows;

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (matrix.get(x, y) == 1) {
          canvas.drawRect(
            Rect.fromLTWH(
              (x + quietZone) * cellW,
              (y + quietZone) * cellH,
              cellW + 0.35,
              cellH + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RoomQrCodePainter oldDelegate) =>
      oldDelegate.data != data;
}
