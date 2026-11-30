import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/complaint_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaints_provider.dart';
import 'resident_info_dialog.dart';

/// Menampilkan dialog pembuatan laporan kerusakan / keluhan fasilitas penghuni.
/// Dapat dipanggil dari kartu Aksi Cepat di Beranda maupun tombol di tab Keluhan.
Future<void> showResidentCreateComplaintDialog(
  BuildContext context,
  WidgetRef ref,
  UserModel resident,
) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  String selectedCategory = 'Air & Kamar Mandi';
  String selectedUrgency = ComplaintUrgencies.sedang;

  const categories = <String>[
    'Air & Kamar Mandi',
    'Listrik & Lampu',
    'AC & Ventilasi',
    'Kunci & Pintu',
    'Internet / Wi-Fi',
    'Lainnya',
  ];

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Lapor Kerusakan Fasilitas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Kategori Fasilitas',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: categories.map((cat) {
                        return ChoiceChip(
                          label: Text(cat),
                          selected: selectedCategory == cat,
                          onSelected: (_) {
                            setDialogState(() => selectedCategory = cat);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Judul Kendala',
                        hintText: 'Contoh: Keran wastafel bocor',
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Judul keluhan wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Detail Kendala (& Link Foto bila ada)',
                        hintText:
                            'Jelaskan lokasi dan kondisi kerusakan fasilitas...',
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Deskripsi keluhan wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Tingkat Urgensi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: ComplaintUrgencies.values.map((urg) {
                        return ChoiceChip(
                          label: Text(ComplaintUrgencies.label(urg)),
                          selected: selectedUrgency == urg,
                          onSelected: (_) {
                            setDialogState(() => selectedUrgency = urg);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ResidentPalette.primaryBlue,
                ),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final ok = await ref
                      .read(complaintsControllerProvider.notifier)
                      .createComplaint(
                        resident: resident,
                        category: selectedCategory,
                        title: titleController.text,
                        description: descriptionController.text,
                        urgency: selectedUrgency,
                      );
                  if (ok && dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Laporan kerusakan berhasil dikirim ke pemilik kos.',
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                child: const Text('Kirim Laporan'),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Layar pelaporan dan pemantauan keluhan khusus peran `penghuni` (`feature/fe-resident`).
class ResidentComplaintsScreen extends ConsumerWidget {
  const ResidentComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(residentComplaintStatusFilterProvider);
    final filteredComplaintsAsync =
        ref.watch(filteredResidentComplaintsProvider);
    final currentUser = ref.watch(currentUserProfileProvider).asData?.value;

    return Scaffold(
      backgroundColor: ResidentPalette.pageBg,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua'),
                  selected: selectedStatus == null,
                  onSelected: (_) => ref
                      .read(residentComplaintStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                ...ComplaintStatuses.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(ComplaintStatuses.label(status)),
                      selected: selectedStatus == status,
                      onSelected: (_) => ref
                          .read(residentComplaintStatusFilterProvider.notifier)
                          .setFilter(status),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: filteredComplaintsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat daftar keluhan: $error',
                    style: const TextStyle(color: AppColors.danger),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (complaints) {
                if (complaints.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada keluhan yang dilaporkan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: complaints.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _ResidentComplaintCard(complaint: complaints[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_resident_add_complaint',
        backgroundColor: ResidentPalette.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () {
          if (currentUser == null || !currentUser.hasRoom) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Hubungkan akun ke kamar terlebih dahulu di tab Beranda sebelum membuat keluhan.',
                ),
              ),
            );
            return;
          }
          showResidentCreateComplaintDialog(context, ref, currentUser);
        },
        icon: const Icon(Icons.handyman_outlined),
        label: const Text('Lapor Kerusakan'),
      ),
    );
  }
}

class _ResidentComplaintCard extends StatelessWidget {
  const _ResidentComplaintCard({required this.complaint});

  final ComplaintModel complaint;

  @override
  Widget build(BuildContext context) {
    final statusColor = AppColors.complaintStatusColor(complaint.status);
    final statusBg = AppColors.complaintStatusBackground(complaint.status);
    final urgencyColor = AppColors.urgencyColor(complaint.urgency);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complaint.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    ComplaintStatuses.label(complaint.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Kamar ${complaint.roomNumber} • ${complaint.category}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(complaint.description),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.flag_rounded, size: 16, color: urgencyColor),
                const SizedBox(width: 4),
                Text(
                  'Urgensi: ${ComplaintUrgencies.label(complaint.urgency)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: urgencyColor,
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormatter.formatDateTime(complaint.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
