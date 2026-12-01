part of '../resident_info_dialog.dart';

/// Top sheet Profil & Akun Penghuni (muncul dari atas saat avatar kanan atas diketuk)
/// lengkap dengan fitur Edit Profil (nama & nomor telepon).
Future<void> showResidentProfileSheet(
  BuildContext context,
  WidgetRef ref, {
  required UserModel resident,
  required RoomModel? room,
}) {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: resident.name);
  final phoneController = TextEditingController(text: resident.phone ?? '');

  String currentName = resident.name;
  String? currentPhone = resident.phone;
  bool isEditing = false;
  bool isSaving = false;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Profil Penghuni',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (sheetContext, _, _) {
      final roomLabel = resident.hasRoom
          ? 'Kamar ${room?.roomNumber ?? resident.roomNumber ?? '-'}'
          : 'Belum terhubung ke kamar';

      return Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: Colors.white,
          elevation: 8,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            bottom: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.82,
              ),
              child: StatefulBuilder(
                builder: (stateContext, setSheetState) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 25,
                              backgroundColor: ResidentPalette.primaryBlue,
                              child: Text(
                                currentName.isNotEmpty
                                    ? currentName[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    resident.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                                UserRoles.label(resident.role),
                                style: const TextStyle(
                                  color: ResidentPalette.primaryBlue,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              onPressed: isSaving
                                  ? null
                                  : () => Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close_rounded, size: 20),
                              color: const Color(0xFF475569),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (isEditing) ...[
                          Form(
                            key: formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Nama Lengkap',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: nameController,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan nama lengkap',
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                      size: 19,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Nama lengkap wajib diisi.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No. Telepon / WhatsApp',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: phoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: InputDecoration(
                                    hintText: 'Misal: 08123456789',
                                    prefixIcon: const Icon(
                                      Icons.phone_outlined,
                                      size: 19,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: isSaving
                                            ? null
                                            : () {
                                                nameController.text =
                                                    currentName;
                                                phoneController.text =
                                                    currentPhone ?? '';
                                                setSheetState(
                                                  () => isEditing = false,
                                                );
                                              },
                                        child: const Text('Batal'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              ResidentPalette.primaryBlue,
                                        ),
                                        onPressed: isSaving
                                            ? null
                                            : () async {
                                                if (!formKey.currentState!
                                                    .validate()) {
                                                  return;
                                                }
                                                setSheetState(
                                                  () => isSaving = true,
                                                );
                                                try {
                                                  final newName = nameController
                                                      .text
                                                      .trim();
                                                  final newPhone =
                                                      phoneController.text
                                                          .trim();
                                                  await ref
                                                      .read(
                                                        firestoreServiceProvider,
                                                      )
                                                      .updateUserProfile(
                                                        uid: resident.uid,
                                                        name: newName,
                                                        phone: newPhone,
                                                      );
                                                  if (!sheetContext.mounted) {
                                                    return;
                                                  }
                                                  setSheetState(() {
                                                    currentName = newName;
                                                    currentPhone =
                                                        newPhone.isEmpty
                                                            ? null
                                                            : newPhone;
                                                    isEditing = false;
                                                    isSaving = false;
                                                  });
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Profil berhasil diperbarui!',
                                                        ),
                                                        backgroundColor:
                                                            AppColors.success,
                                                      ),
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (sheetContext.mounted) {
                                                    setSheetState(
                                                      () => isSaving = false,
                                                    );
                                                  }
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Gagal memperbarui profil: $e',
                                                        ),
                                                        backgroundColor:
                                                            AppColors.danger,
                                                      ),
                                                    );
                                                  }
                                                }
                                              },
                                        icon: isSaving
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.check_rounded,
                                                size: 18,
                                              ),
                                        label: const Text('Simpan'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ResidentPalette.softBlue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.meeting_room_outlined,
                                      size: 18,
                                      color: ResidentPalette.primaryBlue,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        roomLabel,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (room != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tipe ${room.roomType} • ${CurrencyFormatter.formatRupiah(room.monthlyPrice)} / bulan',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  'No. Telepon: ${currentPhone != null && currentPhone!.isNotEmpty ? currentPhone : '-'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: ResidentPalette.pillBlue,
                              foregroundColor: ResidentPalette.primaryBlue,
                            ),
                            onPressed: () {
                              nameController.text = currentName;
                              phoneController.text = currentPhone ?? '';
                              setSheetState(() => isEditing = true);
                            },
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text(
                              'Edit Profil',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (!resident.hasRoom) ...[
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: ResidentPalette.primaryBlue,
                              ),
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                showJoinRoomSheet(context, resident: resident);
                              },
                              icon: const Icon(Icons.qr_code_scanner_rounded),
                              label: const Text(
                                'Gabung Kamar dengan Kode Undangan',
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB91C1C),
                              side: const BorderSide(color: Color(0xFFFECACA)),
                            ),
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              ref
                                  .read(authControllerProvider.notifier)
                                  .signOut();
                            },
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('Keluar Akun'),
                          ),
                        ],

                        const SizedBox(height: 10),
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
