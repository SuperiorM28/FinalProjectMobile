import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/bill_model.dart';
import '../../providers/bills_provider.dart';

/// Layar daftar tagihan dan konfirmasi bukti bayar khusus peran `penghuni` (`feature/fe-resident`).
class ResidentBillsScreen extends ConsumerWidget {
  const ResidentBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(residentBillStatusFilterProvider);
    final filteredBillsAsync = ref.watch(filteredResidentBillsProvider);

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
                      .read(residentBillStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                ...BillStatuses.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(BillStatuses.label(status)),
                      selected: selectedStatus == status,
                      onSelected: (_) => ref
                          .read(residentBillStatusFilterProvider.notifier)
                          .setFilter(status),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: filteredBillsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat daftar tagihan: $error',
                    style: const TextStyle(color: AppColors.danger),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (bills) {
                if (bills.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada tagihan pada filter ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: bills.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _ResidentBillCard(bill: bills[index]);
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

class _ResidentBillCard extends ConsumerWidget {
  const _ResidentBillCard({required this.bill});

  final BillModel bill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = AppColors.billStatusColor(bill.status);
    final statusBg = AppColors.billStatusBackground(bill.status);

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
                    DateFormatter.formatYearMonth(bill.month),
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
                    BillStatuses.label(bill.status),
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
              'Kamar ${bill.roomNumber}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              CurrencyFormatter.formatRupiah(bill.amount),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jatuh tempo: ${DateFormatter.formatDate(bill.dueDate)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            if (bill.paymentNote != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan Pembayaran: ${bill.paymentNote}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (bill.proofUrl != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Bukti: ${bill.proofUrl}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.info,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (bill.status == BillStatuses.belumBayar) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    _showSubmitPaymentDialog(context, ref, bill.id),
                icon: const Icon(Icons.upload_file_outlined),
                label: const Text('Konfirmasi Pembayaran'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showSubmitPaymentDialog(
    BuildContext context,
    WidgetRef ref,
    String billId,
  ) async {
    final formKey = GlobalKey<FormState>();
    final noteController = TextEditingController();
    final proofUrlController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pembayaran'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Transfer / Pembayaran',
                    hintText: 'Contoh: Transfer BCA a.n. Budi tanggal 5 Des',
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Catatan pembayaran wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: proofUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Tautan Bukti Bayar (Opsional)',
                    hintText: 'Contoh: link Google Drive / nomor referensi',
                  ),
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
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final ok = await ref
                  .read(billsControllerProvider.notifier)
                  .submitBillPayment(
                    billId: billId,
                    paymentNote: noteController.text,
                    proofUrl: proofUrlController.text,
                  );
              if (ok && dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
            },
            child: const Text('Kirim Konfirmasi'),
          ),
        ],
      ),
    );
  }
}
