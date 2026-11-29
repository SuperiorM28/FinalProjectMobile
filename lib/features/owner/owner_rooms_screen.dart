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
                      onEdit: () => showOwnerAddOrEditRoomDialog(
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
        onPressed: () => showOwnerAddOrEditRoomDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kamar'),
      ),
    );
  }
}

/// Dialog tambah / edit data kamar yang dapat dipanggil dari berbagai layar pemilik.
Future<void> showOwnerAddOrEditRoomDialog(
  BuildContext context,
  WidgetRef ref, {
  RoomModel? existingRoom,
  String kosName = 'Kost Griya Harmoni',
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
  String selectedStatus = existingRoom?.status ?? RoomStatuses.kosong;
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

                    if (existingRoom != null && !existingRoom.isOccupied) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Status Kamar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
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
                    const SizedBox(height: 20),

                    // Tombol Simpan & Tambah Kamar
                    ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSaving = true);
                              final price = CurrencyFormatter.parseDigits(
                                priceController.text,
                              )!;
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
                                        : selectedStatus,
                                  ),
                                );
                              }

                              if (!dialogContext.mounted) return;
                              setDialogState(() => isSaving = false);
                              if (ok) {
                                Navigator.of(dialogContext).pop();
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
