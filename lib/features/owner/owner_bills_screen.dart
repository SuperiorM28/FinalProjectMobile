import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/bill_model.dart';
import '../../models/room_model.dart';
import '../../providers/bills_provider.dart';
import '../../providers/rooms_provider.dart';

/// Layar manajemen dan verifikasi tagihan khusus peran `pemilik` (`feature/fe-owner`).
class OwnerBillsScreen extends ConsumerWidget {
  const OwnerBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(ownerBillStatusFilterProvider);
    final filteredBillsAsync = ref.watch(filteredOwnerBillsProvider);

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
                      .read(ownerBillStatusFilterProvider.notifier)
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
                          .read(ownerBillStatusFilterProvider.notifier)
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
                        'Belum ada tagihan pada filter ini.\nKetuk "Buat Tagihan" untuk menerbitkan tagihan bulanan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: bills.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _OwnerBillCard(bill: bills[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_owner_create_bill',
        onPressed: () => _showCreateBillDialog(context, ref),
        icon: const Icon(Icons.post_add_rounded),
        label: const Text('Buat Tagihan'),
      ),
    );
  }

  Future<void> _showCreateBillDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final rooms = ref.read(roomsStreamProvider).asData?.value ?? const [];
    final occupiedRooms = rooms.where((r) => r.isOccupied).toList();

    if (occupiedRooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Belum ada kamar berstatus Terisi untuk diterbitkan tagihan.',
          ),
        ),
      );
      return;
    }

    RoomModel selectedRoom = occupiedRooms.first;
    final now = DateTime.now();
    final monthController = TextEditingController(
      text: DateFormatter.toYearMonthKey(now),
    );
    final amountController = TextEditingController(
      text: selectedRoom.monthlyPrice.toString(),
    );
    DateTime selectedDueDate = DateTime(now.year, now.month, 10).isBefore(now)
        ? now.add(const Duration(days: 7))
        : DateTime(now.year, now.month, 10);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Terbitkan Tagihan Bulanan'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Pilih Kamar Terisi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: occupiedRooms.map((room) {
                          return ChoiceChip(
                            label: Text(
                              'Kamar ${room.roomNumber} (${room.tenantName ?? '-'})',
                            ),
                            selected: selectedRoom.id == room.id,
                            onSelected: (_) {
                              setDialogState(() {
                                selectedRoom = room;
                                amountController.text =
                                    room.monthlyPrice.toString();
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: monthController,
                        decoration: const InputDecoration(
                          labelText: 'Periode Bulan (YYYY-MM)',
                          hintText: 'Contoh: 2026-12',
                        ),
                        validator: (val) {
                          final text = val?.trim() ?? '';
                          if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(text)) {
                            return 'Gunakan format YYYY-MM, contoh: 2026-12.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Nominal Tagihan (Rp)',
                        ),
                        validator: (val) {
                          final parsed =
                              CurrencyFormatter.parseDigits(val ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Masukkan nominal tagihan yang valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDueDate,
                            firstDate: DateTime(now.year - 1),
                            lastDate: DateTime(now.year + 2),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDueDate = picked);
                          }
                        },
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          'Jatuh Tempo: ${DateFormatter.formatDate(selectedDueDate)}',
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
                    final amount =
                        CurrencyFormatter.parseDigits(amountController.text)!;
                    final ok = await ref
                        .read(billsControllerProvider.notifier)
                        .createBill(
                          room: selectedRoom,
                          month: monthController.text,
                          amount: amount,
                          dueDate: selectedDueDate,
                        );
                    if (ok && dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Terbitkan'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _OwnerBillCard extends ConsumerWidget {
  const _OwnerBillCard({required this.bill});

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
              'Kamar ${bill.roomNumber}${bill.tenantName != null ? ' • ${bill.tenantName}' : ''}',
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
            if (bill.status == BillStatuses.menungguVerifikasi) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        ref
                            .read(billsControllerProvider.notifier)
                            .verifyBillPayment(
                              billId: bill.id,
                              approve: false,
                            );
                      },
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        ref
                            .read(billsControllerProvider.notifier)
                            .verifyBillPayment(
                              billId: bill.id,
                              approve: true,
                            );
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Tandai Lunas'),
                    ),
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
