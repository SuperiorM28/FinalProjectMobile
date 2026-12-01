import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../models/kos_settings_model.dart';
import '../../providers/kos_settings_provider.dart';

/// Menampilkan modal pengelolaan Tata Tertib Kos & Kontak Darurat khusus Pemilik.
Future<void> showOwnerKosSettingsDialog(
  BuildContext context,
  WidgetRef ref, {
  required String kosName,
  int initialTab = 0,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _OwnerKosSettingsDialog(
      kosName: kosName,
      initialTab: initialTab,
    ),
  );
}

class _OwnerKosSettingsDialog extends ConsumerStatefulWidget {
  const _OwnerKosSettingsDialog({
    required this.kosName,
    required this.initialTab,
  });

  final String kosName;
  final int initialTab;

  @override
  ConsumerState<_OwnerKosSettingsDialog> createState() =>
      _OwnerKosSettingsDialogState();
}

class _OwnerKosSettingsDialogState
    extends ConsumerState<_OwnerKosSettingsDialog> {
  late int _selectedTab;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  Future<void> _saveSettings(
    KosSettingsModel updated,
    String successMessage,
  ) async {
    setState(() => _isSaving = true);
    final ok = await ref
        .read(kosSettingsControllerProvider.notifier)
        .saveSettings(updated.copyWith(kosName: widget.kosName));
    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? successMessage
              : (ref.read(kosSettingsControllerProvider).error?.toString() ??
                  'Gagal menyimpan pengaturan kos.'),
        ),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _openRuleForm(
    KosSettingsModel current, {
    int? editIndex,
  }) async {
    final existing = editIndex != null ? current.rules[editIndex] : null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<KosRuleItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          existing == null ? 'Tambah Aturan Kos' : 'Ubah Aturan Kos',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Judul Aturan',
                  hintText: 'Contoh: Jam Malam & Akses Gerbang',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Judul aturan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Detail Aturan',
                  hintText:
                      'Contoh: Gerbang dikunci pukul 22.00 WIB. Penghuni harap membawa kunci masing-masing.',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Detail aturan wajib diisi.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0D47E1),
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(
                KosRuleItem(
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == null) return;
    final nextRules = List<KosRuleItem>.from(current.rules);
    if (editIndex != null) {
      nextRules[editIndex] = saved;
    } else {
      nextRules.add(saved);
    }
    await _saveSettings(
      current.copyWith(rules: nextRules),
      editIndex == null
          ? 'Aturan kos berhasil ditambahkan!'
          : 'Aturan kos berhasil diperbarui!',
    );
  }

  Future<void> _openContactForm(
    KosSettingsModel current, {
    int? editIndex,
  }) async {
    final existing = editIndex != null ? current.contacts[editIndex] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String selectedRole = existing?.role ?? 'Pemilik Kos';
    const roles = <String>[
      'Pemilik Kos',
      'Penjaga Kos',
      'Kontak Darurat',
      'Teknisi / Keamanan',
    ];
    if (!roles.contains(selectedRole)) {
      selectedRole = 'Kontak Darurat';
    }
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<KosContactItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            existing == null ? 'Tambah Kontak / Darurat' : 'Ubah Kontak',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Kontak',
                    ),
                    items: roles
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedRole = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kontak',
                      hintText: 'Contoh: Bapak Hendra / Pak Satpam',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama kontak wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP / WhatsApp',
                      hintText: 'Contoh: 0812-3456-7890',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nomor telepon wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Contoh: Aktif 24 jam / Jam kerja 08.00-21.00',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0D47E1),
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop(
                  KosContactItem(
                    role: selectedRole,
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    note: noteCtrl.text.trim(),
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == null) return;
    final nextContacts = List<KosContactItem>.from(current.contacts);
    if (editIndex != null) {
      nextContacts[editIndex] = saved;
    } else {
      nextContacts.add(saved);
    }
    await _saveSettings(
      current.copyWith(contacts: nextContacts),
      editIndex == null
          ? 'Kontak berhasil ditambahkan!'
          : 'Kontak berhasil diperbarui!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(kosSettingsStreamProvider).asData?.value ??
            KosSettingsModel.empty;
    final maxHeight = MediaQuery.of(context).size.height * 0.84;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: const Color(0xFFF7F9FD),
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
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
                              Icons.gavel_rounded,
                              size: 19,
                              color: Color(0xFF0D47E1),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Aturan & Kontak Kos',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Data ini tampil otomatis pada aplikasi Penghuni ${widget.kosName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: const Color(0xFF475569),
                  ),
                ],
              ),
            ),

            // Segmented Tabs
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _TabPill(
                      label: 'Tata Tertib (${settings.rules.length})',
                      selected: _selectedTab == 0,
                      onTap: () => setState(() => _selectedTab = 0),
                    ),
                    _TabPill(
                      label: 'Kontak & Darurat (${settings.contacts.length})',
                      selected: _selectedTab == 1,
                      onTap: () => setState(() => _selectedTab = 1),
                    ),
                  ],
                ),
              ),
            ),

            // Body List
            Flexible(
              child: _selectedTab == 0
                  ? _buildRulesList(settings)
                  : _buildContactsList(settings),
            ),

            // Footer Add Button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: SizedBox(
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47E1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSaving
                      ? null
                      : () {
                          if (_selectedTab == 0) {
                            _openRuleForm(settings);
                          } else {
                            _openContactForm(settings);
                          }
                        },
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_rounded, size: 19),
                  label: Text(
                    _selectedTab == 0
                        ? 'Tambah Aturan Kos'
                        : 'Tambah Kontak / Darurat',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRulesList(KosSettingsModel settings) {
    if (settings.rules.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 36, color: Color(0xFF94A3B8)),
            SizedBox(height: 8),
            Text(
              'Belum Ada Tata Tertib Kos',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Tambahkan aturan jam malam, tamu, kebersihan, atau parkir untuk penghuni kos Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      itemCount: settings.rules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final rule = settings.rules[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rule.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _openRuleForm(settings, editIndex: index),
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: const Color(0xFF1D4ED8),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () {
                  final next = List<KosRuleItem>.from(settings.rules)
                    ..removeAt(index);
                  _saveSettings(
                    settings.copyWith(rules: next),
                    'Aturan kos berhasil dihapus.',
                  );
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: const Color(0xFFDC2626),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContactsList(KosSettingsModel settings) {
    if (settings.contacts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.contact_phone_outlined,
                size: 36, color: Color(0xFF94A3B8)),
            SizedBox(height: 8),
            Text(
              'Belum Ada Kontak Pemilik / Darurat',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Tambahkan nomor WhatsApp pemilik kos, penjaga kos, atau kontak darurat agar mudah dihubungi penghuni.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      itemCount: settings.contacts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final contact = settings.contacts[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 20,
                  color: Color(0xFF15803D),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contact.role,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    Text(
                      contact.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      contact.phone,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (contact.note.isNotEmpty)
                      Text(
                        contact.note,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _openContactForm(settings, editIndex: index),
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: const Color(0xFF1D4ED8),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () {
                  final next = List<KosContactItem>.from(settings.contacts)
                    ..removeAt(index);
                  _saveSettings(
                    settings.copyWith(contacts: next),
                    'Kontak berhasil dihapus.',
                  );
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: const Color(0xFFDC2626),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected
                  ? const Color(0xFF0D47E1)
                  : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}
