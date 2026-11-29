import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/room_model.dart';
import '../../providers/rooms_provider.dart';

/// Layar manajemen daftar kamar khusus peran `pemilik` (`feature/fe-owner`).
class OwnerRoomsScreen extends ConsumerWidget {
  const OwnerRoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(ownerRoomStatusFilterProvider);
    final filteredRoomsAsync = ref.watch(filteredOwnerRoomsProvider);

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
                      .read(ownerRoomStatusFilterProvider.notifier)
                      .setFilter(null),
                ),
                const SizedBox(width: 8),
                ...RoomStatuses.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(RoomStatuses.label(status)),
                      selected: selectedStatus == status,
                      onSelected: (_) => ref
                          .read(ownerRoomStatusFilterProvider.notifier)
                          .setFilter(status),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: filteredRoomsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat daftar kamar: $error',
                    style: const TextStyle(color: AppColors.danger),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (rooms) {
                if (rooms.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada kamar pada kategori ini.\nKetuk tombol "Tambah Kamar" untuk memulai.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: rooms.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _OwnerRoomCard(
                      room: rooms[index],
                      onEdit: () => _showAddOrEditRoomDialog(
                        context,
                        ref,
                        existingRoom: rooms[index],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_owner_add_room',
        onPressed: () => _showAddOrEditRoomDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kamar'),
      ),
    );
  }

  Future<void> _showAddOrEditRoomDialog(
    BuildContext context,
    WidgetRef ref, {
    RoomModel? existingRoom,
  }) async {
    final formKey = GlobalKey<FormState>();
    final numberController = TextEditingController(
      text: existingRoom?.roomNumber ?? '',
    );
    final floorController = TextEditingController(
      text: existingRoom?.floor ?? '',
    );
    final priceController = TextEditingController(
      text: existingRoom != null ? existingRoom.monthlyPrice.toString() : '',
    );

    String selectedType = existingRoom?.roomType ?? 'Standard';
    String selectedStatus = existingRoom?.status ?? RoomStatuses.kosong;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existingRoom == null ? 'Tambah Kamar Baru' : 'Ubah Data Kamar',
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: numberController,
                        decoration: const InputDecoration(
                          labelText: 'Nomor Kamar',
                          hintText: 'Contoh: A-01',
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Nomor kamar wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Tipe Kamar',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: ['Standard', 'Deluxe', 'VIP'].map((type) {
                          return ChoiceChip(
                            label: Text(type),
                            selected: selectedType == type,
                            onSelected: (_) {
                              setDialogState(() => selectedType = type);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: floorController,
                        decoration: const InputDecoration(
                          labelText: 'Lantai (Opsional)',
                          hintText: 'Contoh: Lantai 1',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga Sewa per Bulan (Rp)',
                          hintText: 'Contoh: 1200000',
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
                      if (existingRoom == null || !existingRoom.isOccupied) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Status Kamar',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment<String>(
                              value: RoomStatuses.kosong,
                              label: Text('Kosong'),
                            ),
                            ButtonSegment<String>(
                              value: RoomStatuses.perbaikan,
                              label: Text('Perbaikan'),
                            ),
                          ],
                          selected: <String>{
                            selectedStatus == RoomStatuses.perbaikan
                                ? RoomStatuses.perbaikan
                                : RoomStatuses.kosong,
                          },
                          onSelectionChanged: (selection) {
                            setDialogState(() {
                              selectedStatus = selection.first;
                            });
                          },
                        ),
                      ],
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
                    final price =
                        CurrencyFormatter.parseDigits(priceController.text)!;
                    final controller =
                        ref.read(roomsControllerProvider.notifier);

                    bool ok;
                    if (existingRoom == null) {
                      ok = await controller.createRoom(
                        roomNumber: numberController.text,
                        roomType: selectedType,
                        floor: floorController.text,
                        monthlyPrice: price,
                        status: selectedStatus,
                      );
                    } else {
                      final cleanedFloor = floorController.text.trim();
                      ok = await controller.updateRoom(
                        existingRoom.copyWith(
                          roomNumber: numberController.text.trim(),
                          roomType: selectedType,
                          floor: cleanedFloor.isEmpty ? null : cleanedFloor,
                          monthlyPrice: price,
                          status: existingRoom.isOccupied
                              ? RoomStatuses.terisi
                              : selectedStatus,
                        ),
                      );
                    }

                    if (!dialogContext.mounted) return;
                    if (ok) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _OwnerRoomCard extends ConsumerWidget {
  const _OwnerRoomCard({
    required this.room,
    required this.onEdit,
  });

  final RoomModel room;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = AppColors.roomStatusColor(room.status);
    final statusBg = AppColors.roomStatusBackground(room.status);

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
                    'Kamar ${room.roomNumber}',
                    style: const TextStyle(
                      fontSize: 17,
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
                    RoomStatuses.label(room.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah data kamar',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
              ],
            ),
            Text(
              '${room.roomType}${room.floor != null ? ' • ${room.floor}' : ''} • ${CurrencyFormatter.formatRupiah(room.monthlyPrice)} / bulan',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            if (room.isOccupied)
              Row(
                children: [
                  const Icon(
                    Icons.person_pin_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Penghuni: ${room.tenantName ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _confirmVacateRoom(context, ref, room),
                    child: const Text('Kosongkan'),
                  ),
                ],
              )
            else if (room.status == RoomStatuses.kosong)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.qr_code_2_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kode Undangan: ${room.inviteCode ?? '-'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Salin kode undangan',
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: room.inviteCode == null
                          ? null
                          : () {
                              Clipboard.setData(
                                ClipboardData(text: room.inviteCode!),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Kode undangan ${room.inviteCode} disalin.',
                                  ),
                                ),
                              );
                            },
                    ),
                    IconButton(
                      tooltip: 'Buat ulang kode',
                      icon: const Icon(Icons.refresh, size: 18),
                      onPressed: () {
                        ref
                            .read(roomsControllerProvider.notifier)
                            .regenerateInviteCode(room.id);
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmVacateRoom(
    BuildContext context,
    WidgetRef ref,
    RoomModel room,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Kosongkan Kamar ${room.roomNumber}?'),
        content: Text(
          'Penghuni "${room.tenantName ?? '-'}" akan dilepaskan dari kamar ini dan kode undangan baru akan dibuat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Kosongkan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(roomsControllerProvider.notifier).vacateRoom(room);
    }
  }
}
