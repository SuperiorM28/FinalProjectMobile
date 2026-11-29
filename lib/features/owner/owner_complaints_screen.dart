import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/complaint_model.dart';
import '../../providers/complaints_provider.dart';

/// Layar manajemen keluhan fasilitas khusus peran `pemilik` (`feature/fe-owner`).
class OwnerComplaintsScreen extends ConsumerWidget {
  const OwnerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(ownerComplaintStatusFilterProvider);
    final filteredComplaintsAsync = ref.watch(filteredOwnerComplaintsProvider);

    return Scaffold(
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
                      .read(ownerComplaintStatusFilterProvider.notifier)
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
                          .read(ownerComplaintStatusFilterProvider.notifier)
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
                        'Belum ada laporan keluhan penghuni pada filter ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: complaints.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _OwnerComplaintCard(complaint: complaints[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerComplaintCard extends ConsumerWidget {
  const _OwnerComplaintCard({required this.complaint});

  final ComplaintModel complaint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              'Kamar ${complaint.roomNumber}${complaint.tenantName != null ? ' • ${complaint.tenantName}' : ''} • ${complaint.category}',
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
            if (complaint.status != ComplaintStatuses.selesai) ...[
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (complaint.status == ComplaintStatuses.menunggu)
                    OutlinedButton(
                      onPressed: () {
                        ref
                            .read(complaintsControllerProvider.notifier)
                            .updateComplaintStatus(
                              complaintId: complaint.id,
                              newStatus: ComplaintStatuses.diproses,
                            );
                      },
                      child: const Text('Tandai Diproses'),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () {
                      ref
                          .read(complaintsControllerProvider.notifier)
                          .updateComplaintStatus(
                            complaintId: complaint.id,
                            newStatus: ComplaintStatuses.selesai,
                          );
                    },
                    icon: const Icon(Icons.task_alt_rounded, size: 18),
                    label: const Text('Selesai'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
