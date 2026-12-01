part of '../resident_complaints_screen.dart';

/// Dapat dipanggil dari tombol di halaman Keluhan maupun dari kartu Aksi Cepat di Beranda.
Future<void> showResidentCreateComplaintDialog(
  BuildContext context,
  WidgetRef ref,
  UserModel resident,
) async {
  final room = ref.read(residentRoomProvider).asData?.value;
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  String selectedCategory = 'Fasilitas Kamar';
  PickedProofImage? attachedPhoto;
  bool isPickingPhoto = false;

  const categoryItems = <({String label, IconData icon})>[
    (label: 'Fasilitas Kamar', icon: Icons.bed_outlined),
    (label: 'Kamar Mandi / Air', icon: Icons.bathtub_outlined),
    (label: 'Area Bersama / WiFi', icon: Icons.wifi_rounded),
    (label: 'Lainnya', icon: Icons.more_horiz_rounded),
  ];

  final roomBadgeText = _formatRegisteredUnit(resident, room);

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.88;

      return StatefulBuilder(
        builder: (context, setDialogState) {
          final isSubmitting = ref.watch(complaintsControllerProvider).isLoading;

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Modal Bernuansa Biru Lembut + Ikon + Subjudul
                      Container(
                        color: const Color(0xFFF7F9FD),
                        padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.assignment_late_rounded,
                                        size: 20,
                                        color: ResidentPalette.deepRoyalBlue,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Buat Laporan Keluhan',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Sampaikan kendala fasilitas kamar atau area kos Anda',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF64748B),
                                      height: 1.38,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: const Color(0xFFE4ECFB),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.of(dialogContext).pop(),
                                child: const SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Isi Formulir Modal
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Kategori Kendala (Grid 2x2 Pill)
                            const Text(
                              'Kategori Kendala',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _CategoryOptionButton(
                                    icon: categoryItems[0].icon,
                                    label: categoryItems[0].label,
                                    isSelected: selectedCategory ==
                                        categoryItems[0].label,
                                    onTap: () => setDialogState(() {
                                      selectedCategory = categoryItems[0].label;
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _CategoryOptionButton(
                                    icon: categoryItems[1].icon,
                                    label: categoryItems[1].label,
                                    isSelected: selectedCategory ==
                                        categoryItems[1].label,
                                    onTap: () => setDialogState(() {
                                      selectedCategory = categoryItems[1].label;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _CategoryOptionButton(
                                    icon: categoryItems[2].icon,
                                    label: categoryItems[2].label,
                                    isSelected: selectedCategory ==
                                        categoryItems[2].label,
                                    onTap: () => setDialogState(() {
                                      selectedCategory = categoryItems[2].label;
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _CategoryOptionButton(
                                    icon: categoryItems[3].icon,
                                    label: categoryItems[3].label,
                                    isSelected: selectedCategory ==
                                        categoryItems[3].label,
                                    onTap: () => setDialogState(() {
                                      selectedCategory = categoryItems[3].label;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // 2. Unit Terdaftar Bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5FF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.door_front_door_outlined,
                                    size: 18,
                                    color: ResidentPalette.primaryBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Unit Terdaftar:',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCE7FE),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      roomBadgeText,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // 3. Input Judul Kendala
                            const Text(
                              'Judul Kendala',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: titleController,
                              style: const TextStyle(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText:
                                    'Contoh: Keran air bocor, AC tidak dingin',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFFAFBFD),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFEFF3F8),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFEFF3F8),
                                  ),
                                ),
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                      ? 'Judul kendala wajib diisi.'
                                      : null,
                            ),
                            const SizedBox(height: 14),

                            // 4. Input Deskripsi Kendala
                            const Text(
                              'Deskripsi Kendala',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: descriptionController,
                              maxLines: 3,
                              style: const TextStyle(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText:
                                    'Jelaskan detail kendala yang dialami secara singkat...',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFFAFBFD),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFEFF3F8),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFEFF3F8),
                                  ),
                                ),
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                      ? 'Deskripsi kendala wajib diisi.'
                                      : null,
                            ),
                            const SizedBox(height: 16),

                            // 5. Foto Bukti Kendala (Opsional)
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Foto Bukti Kendala',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  'Opsional',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Material(
                              color: const Color(0xFFF0F4FF),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: isPickingPhoto || isSubmitting
                                    ? null
                                    : () async {
                                        setDialogState(
                                          () => isPickingPhoto = true,
                                        );
                                        try {
                                          final picked =
                                              await ImageProofHelper
                                                  .pickAndCompress(
                                            dialogContext,
                                          );
                                          if (picked != null &&
                                              dialogContext.mounted) {
                                            setDialogState(() {
                                              attachedPhoto = picked;
                                            });
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Gagal memuat foto: $e',
                                                ),
                                                backgroundColor:
                                                    AppColors.danger,
                                              ),
                                            );
                                          }
                                        } finally {
                                          if (dialogContext.mounted) {
                                            setDialogState(
                                              () => isPickingPhoto = false,
                                            );
                                          }
                                        }
                                      },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  child: isPickingPhoto
                                      ? const Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: ResidentPalette
                                                      .deepRoyalBlue,
                                                ),
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                'Memproses foto...',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: ResidentPalette
                                                      .deepRoyalBlue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : attachedPhoto == null
                                          ? const Column(
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .photo_camera_outlined,
                                                      color: ResidentPalette
                                                          .deepRoyalBlue,
                                                      size: 22,
                                                    ),
                                                    SizedBox(width: 8),
                                                    Icon(
                                                      Icons
                                                          .add_photo_alternate_outlined,
                                                      color: ResidentPalette
                                                          .deepRoyalBlue,
                                                      size: 22,
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(height: 8),
                                                Text(
                                                  'Ambil Foto / Unggah Bukti',
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: ResidentPalette
                                                        .deepRoyalBlue,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'JPG, PNG maksimal 5MB',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: Image.memory(
                                                    attachedPhoto!.bytes,
                                                    width: 52,
                                                    height: 52,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'Bukti Foto Terlampir',
                                                        style: TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              Color(0xFF15803D),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        '${attachedPhoto!.fileName} • ${attachedPhoto!.formattedSize}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          color:
                                                              Color(0xFF334155),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      const Text(
                                                        'Ketuk untuk ganti foto',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: ResidentPalette
                                                              .primaryBlue,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Hapus lampiran',
                                                  onPressed: () {
                                                    setDialogState(() {
                                                      attachedPhoto = null;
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
                            const SizedBox(height: 18),

                            // 6. Tombol Kirim Laporan Keluhan
                            SizedBox(
                              height: 48,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0D47E1),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: isSubmitting || isPickingPhoto
                                    ? null
                                    : () async {
                                        if (!formKey.currentState!.validate()) {
                                          return;
                                        }
                                        final ok = await ref
                                            .read(
                                              complaintsControllerProvider
                                                  .notifier,
                                            )
                                            .createComplaint(
                                              resident: resident,
                                              category: selectedCategory,
                                              title: titleController.text,
                                              description:
                                                  descriptionController.text
                                                      .trim(),
                                              urgency:
                                                  ComplaintUrgencies.sedang,
                                              photoUrl: attachedPhoto?.dataUri,
                                            );
                                        if (!dialogContext.mounted) return;
                                        if (ok) {
                                          Navigator.of(dialogContext).pop();
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Laporan keluhan berhasil dikirim!',
                                              ),
                                              backgroundColor:
                                                  AppColors.success,
                                            ),
                                          );
                                        } else {
                                          final err = ref
                                              .read(
                                                complaintsControllerProvider,
                                              )
                                              .error;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                err?.toString() ??
                                                    'Gagal mengirim keluhan.',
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
                                    : const Icon(Icons.send_outlined, size: 19),
                                label: const Text(
                                  'Kirim Laporan Keluhan',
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
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _formatRegisteredUnit(UserModel resident, RoomModel? room) {
  final number = room?.roomNumber ?? resident.roomNumber ?? '-';
  final floor = room?.floor;
  if (floor != null && floor.isNotEmpty) {
    return 'Kamar $number ($floor)';
  }
  return 'Kamar $number';
}

class _CategoryOptionButton extends StatelessWidget {
  const _CategoryOptionButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFFDCE7FE) : const Color(0xFFF3F6FC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected
                    ? ResidentPalette.primaryBlue
                    : const Color(0xFF475569),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? ResidentPalette.primaryBlue
                        : const Color(0xFF334155),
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

