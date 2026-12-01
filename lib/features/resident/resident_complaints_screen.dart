import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaints_provider.dart';
import '../../providers/rooms_provider.dart';
import 'join_room_sheet.dart';
import 'resident_info_dialog.dart';

/// Menampilkan modal "Buat Laporan Keluhan Baru" sesuai desain referensi KosKu Resident.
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

/// Layar "Keluhan Penghuni" (Pusat Bantuan Kost) sesuai desain referensi KosKu Resident.
class ResidentComplaintsScreen extends ConsumerWidget {
  const ResidentComplaintsScreen({super.key});

  String _formatTicketCode(String id) {
    final code = 1000 + (id.hashCode.abs() % 9000);
    return '#KLH-$code';
  }

  void _handleOpenCreateModal(
    BuildContext context,
    WidgetRef ref,
    UserModel? currentUser,
  ) {
    if (currentUser == null) return;
    if (!currentUser.hasRoom) {
      showJoinRoomSheet(context, resident: currentUser);
      return;
    }
    showResidentCreateComplaintDialog(context, ref, currentUser);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(residentComplaintStatusFilterProvider);
    final allComplaintsAsync = ref.watch(residentComplaintsStreamProvider);
    final currentUser = ref.watch(currentUserProfileProvider).asData?.value;

    final allItems = allComplaintsAsync.asData?.value ?? const [];
    final totalCount = allItems.length;
    final waitingCount = allItems
        .where((c) => c.status == ComplaintStatuses.menunggu)
        .length;
    final inProgressCount = allItems
        .where((c) => c.status == ComplaintStatuses.diproses)
        .length;
    final resolvedCount = allItems
        .where((c) => c.status == ComplaintStatuses.selesai)
        .length;

    final filteredItems = selectedStatus == null
        ? allItems
        : allItems.where((item) => item.status == selectedStatus).toList();

    return Scaffold(
      backgroundColor: ResidentPalette.pageBg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // 1. Kartu Header Biru "Layanan Perbaikan"
          Container(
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
                  color: const Color(0xFF1D4ED8).withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '● PUSAT BANTUAN KOST',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Layanan Perbaikan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Laporkan kendala fasilitas kamar atau area bersama dengan cepat.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Colors.white,
                        size: 24,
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
                    onPressed: () =>
                        _handleOpenCreateModal(context, ref, currentUser),
                    icon: const Icon(
                      Icons.add_circle_rounded,
                      size: 19,
                      color: ResidentPalette.deepRoyalBlue,
                    ),
                    label: const Text(
                      '+ Buat Laporan Keluhan Baru',
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Baris Tab Filter Status dengan Badge Angka
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatusTabPill(
                  label: 'Semua',
                  count: totalCount,
                  isSelected: selectedStatus == null,
                  inactiveBadgeBg: const Color(0xFFDBEAFE),
                  inactiveBadgeFg: ResidentPalette.primaryBlue,
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                _StatusTabPill(
                  label: ComplaintStatuses.label(ComplaintStatuses.menunggu),
                  count: waitingCount,
                  isSelected: selectedStatus == ComplaintStatuses.menunggu,
                  inactiveBadgeBg: const Color(0xFFDBEAFE),
                  inactiveBadgeFg: ResidentPalette.primaryBlue,
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(ComplaintStatuses.menunggu),
                ),
                if (inProgressCount > 0 ||
                    selectedStatus == ComplaintStatuses.diproses) ...[
                  const SizedBox(width: 8),
                  _StatusTabPill(
                    label: ComplaintStatuses.label(ComplaintStatuses.diproses),
                    count: inProgressCount,
                    isSelected: selectedStatus == ComplaintStatuses.diproses,
                    inactiveBadgeBg: const Color(0xFFE0F2FE),
                    inactiveBadgeFg: const Color(0xFF0369A1),
                    onTap: () => ref
                        .read(residentComplaintStatusFilterProvider.notifier)
                        .setFilter(ComplaintStatuses.diproses),
                  ),
                ],
                const SizedBox(width: 8),
                _StatusTabPill(
                  label: ComplaintStatuses.label(ComplaintStatuses.selesai),
                  count: resolvedCount,
                  isSelected: selectedStatus == ComplaintStatuses.selesai,
                  inactiveBadgeBg: const Color(0xFFCCFBF1),
                  inactiveBadgeFg: const Color(0xFF0F766E),
                  onTap: () => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(ComplaintStatuses.selesai),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Daftar Kartu Tiket Keluhan
          allComplaintsAsync.when(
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
                'Gagal memuat daftar keluhan: $error',
                style: const TextStyle(color: AppColors.danger),
                textAlign: TextAlign.center,
              ),
            ),
            data: (_) {
              if (filteredItems.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 36,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: ResidentPalette.softBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.inbox_outlined,
                          color: ResidentPalette.primaryBlue,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum Ada Tiket Keluhan',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ketuk "+ Buat Laporan Keluhan Baru" di atas apabila ada fasilitas kamar yang memerlukan perbaikan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.8,
                          color: Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: filteredItems.map((complaint) {
                  final ticketCode = _formatTicketCode(complaint.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ComplaintTicketCard(
                      complaint: complaint,
                      ticketCode: ticketCode,
                      onTap: () => showResidentComplaintDetailDialog(
                        context,
                        complaint,
                        ticketCode,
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

class _StatusTabPill extends StatelessWidget {
  const _StatusTabPill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.inactiveBadgeBg,
    required this.inactiveBadgeFg,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final Color inactiveBadgeBg;
  final Color inactiveBadgeFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? ResidentPalette.deepRoyalBlue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? ResidentPalette.deepRoyalBlue
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF334155),
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.22)
                      : inactiveBadgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : inactiveBadgeFg,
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

class _ComplaintTicketCard extends StatelessWidget {
  const _ComplaintTicketCard({
    required this.complaint,
    required this.ticketCode,
    required this.onTap,
  });

  final ComplaintModel complaint;
  final String ticketCode;
  final VoidCallback onTap;

  ({IconData icon, List<Color> gradient}) _visualForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('air') || lower.contains('mandi')) {
      return (
        icon: Icons.water_drop_outlined,
        gradient: const [Color(0xFFDBEAFE), Color(0xFFBAE6FD)],
      );
    }
    if (lower.contains('listrik') || lower.contains('lampu')) {
      return (
        icon: Icons.lightbulb_outline_rounded,
        gradient: const [Color(0xFF1E293B), Color(0xFF334155)],
      );
    }
    if (lower.contains('wifi') || lower.contains('bersama')) {
      return (
        icon: Icons.wifi_rounded,
        gradient: const [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
      );
    }
    return (
      icon: Icons.ac_unit_rounded,
      gradient: const [Color(0xFFE2E8F0), Color(0xFFF1F5F9)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isResolved = complaint.status == ComplaintStatuses.selesai;
    final isInProgress = complaint.status == ComplaintStatuses.diproses;
    final photoBytes = ImageProofHelper.decodeDataUri(complaint.photoUrl);
    final hasPhotoAttachment =
        photoBytes != null || complaint.description.contains('[Bukti Foto:');
    final cleanDescription = complaint.description
        .replaceAll(RegExp(r'\n?\[Bukti Foto:.*?\]'), '')
        .trim();

    final visual = _visualForCategory(complaint.category);
    final isDarkThumb = visual.gradient.first == const Color(0xFF1E293B);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Baris Kode Tiket & Status Pill
          Row(
            children: [
              Text(
                ticketCode,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              if (isResolved) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '✓ Selesai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormatter.formatDate(
                    complaint.resolvedAt ?? complaint.createdAt,
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ] else ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isInProgress
                        ? const Color(0xFFE0F2FE)
                        : const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '● ${ComplaintStatuses.label(complaint.status)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isInProgress
                          ? const Color(0xFF0369A1)
                          : ResidentPalette.primaryBlue,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Konten Thumbnail Kategori + Judul & Deskripsi
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 78,
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: visual.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (photoBytes != null)
                      Image.memory(photoBytes, fit: BoxFit.cover)
                    else
                      Center(
                        child: isResolved
                            ? Container(
                                width: 34,
                                height: 34,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Color(0xFF0F766E),
                                  size: 20,
                                ),
                              )
                            : Icon(
                                visual.icon,
                                size: 32,
                                color: isDarkThumb
                                    ? const Color(0xFFFBBF24)
                                    : ResidentPalette.darkBlue,
                              ),
                      ),
                    if (hasPhotoAttachment)
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 10,
                              ),
                              SizedBox(width: 2),
                              Text(
                                '1',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      cleanDescription,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 9),
                    if (isResolved)
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 15,
                            color: Color(0xFF0F766E),
                          ),
                          SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Telah diselesaikan oleh Pengelola Kos',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${DateFormatter.formatDateTime(complaint.createdAt)} WIB',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                Icons.visibility_outlined,
                size: 14,
                color: ResidentPalette.primaryBlue,
              ),
              SizedBox(width: 5),
              Text(
                'Lihat detail & bukti',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ResidentPalette.primaryBlue,
                ),
              ),
              SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: ResidentPalette.primaryBlue,
              ),
            ],
          ),
        ],
          ),
        ),
      ),
    );
  }
}

/// Dialog detail laporan keluhan & foto bukti yang sudah dikirim penghuni kepada pemilik.
Future<void> showResidentComplaintDetailDialog(
  BuildContext context,
  ComplaintModel complaint,
  String ticketCode,
) {
  final isResolved = complaint.status == ComplaintStatuses.selesai;
  final isInProgress = complaint.status == ComplaintStatuses.diproses;
  final photoBytes = ImageProofHelper.decodeDataUri(complaint.photoUrl);
  final hasNetworkPhoto = photoBytes == null &&
      (complaint.photoUrl?.startsWith('http://') == true ||
          complaint.photoUrl?.startsWith('https://') == true);
  final cleanDescription = complaint.description
      .replaceAll(RegExp(r'\n?\[Bukti Foto:.*?\]'), '')
      .trim();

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
                        color: isResolved
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        isResolved
                            ? Icons.check_circle_rounded
                            : Icons.report_problem_outlined,
                        size: 20,
                        color: isResolved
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
                            'Detail Laporan Keluhan',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '$ticketCode • Kamar ${complaint.roomNumber}',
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
                const SizedBox(height: 12),

                // Status & Kategori Pill
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isResolved
                            ? const Color(0xFFCCFBF1)
                            : (isInProgress
                                ? const Color(0xFFE0F2FE)
                                : const Color(0xFFDBEAFE)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isResolved
                            ? '✓ Selesai'
                            : '● ${ComplaintStatuses.label(complaint.status)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isResolved
                              ? const Color(0xFF0F766E)
                              : (isInProgress
                                  ? const Color(0xFF0369A1)
                                  : ResidentPalette.primaryBlue),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        complaint.category,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Judul & Deskripsi
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (cleanDescription.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          cleanDescription,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                            height: 1.45,
                          ),
                        ),
                      ],
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Dilaporkan: ${DateFormatter.formatDateTime(complaint.createdAt)} WIB',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isResolved && complaint.resolvedAt != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 14,
                              color: Color(0xFF0F766E),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Diselesaikan: ${DateFormatter.formatDateTime(complaint.resolvedAt!)} WIB',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF0F766E),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                const Text(
                  'Foto Bukti Keluhan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                if (photoBytes != null || hasNetworkPhoto)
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
                                  child: photoBytes != null
                                      ? Image.memory(
                                          photoBytes,
                                          fit: BoxFit.contain,
                                        )
                                      : Image.network(
                                          complaint.photoUrl!,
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
                            child: photoBytes != null
                                ? Image.memory(photoBytes, fit: BoxFit.contain)
                                : Image.network(
                                    complaint.photoUrl!,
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
                            'Tidak ada foto bukti yang dilampirkan pada keluhan ini.',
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
