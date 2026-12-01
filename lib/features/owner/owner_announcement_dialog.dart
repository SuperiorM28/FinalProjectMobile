import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/announcement_model.dart';
import '../../providers/announcements_provider.dart';

Future<void> showOwnerCreateAnnouncementDialog(
  BuildContext context,
  WidgetRef ref, {
  String? kosId,
  String kosName = 'Kos Saya',
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _OwnerBroadcastDialog(kosId: kosId, kosName: kosName),
  );
}

class _OwnerBroadcastDialog extends ConsumerStatefulWidget {
  const _OwnerBroadcastDialog({this.kosId, required this.kosName});

  final String? kosId;
  final String kosName;

  @override
  ConsumerState<_OwnerBroadcastDialog> createState() =>
      _OwnerBroadcastDialogState();
}

class _OwnerBroadcastDialogState extends ConsumerState<_OwnerBroadcastDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  static const _categories = <String>[
    'Pengumuman Umum',
    'Maintenance / Perbaikan',
    'Darurat',
    'Info Tagihan',
  ];

  int _selectedTab = 0;
  String _selectedCategory = 'Pengumuman Umum';
  AnnouncementModel? _editingAnnouncement;
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _applyTemplate(String category) {
    final kosName = widget.kosName;
    switch (category) {
      case 'Maintenance / Perbaikan':
        _titleController.text = 'Pembersihan Toren Air Bersih Besok Pagi';
        _messageController.text =
            'Yth. Seluruh Penghuni $kosName, besok pukul 08.00 - 11.00 WIB akan dilakukan perawatan fasilitas berkala. Mohon persiapkan kebutuhan secukupnya. Terima kasih.';
        break;
      case 'Darurat':
        _titleController.text = 'Pemberitahuan Gangguan Listrik Sementara';
        _messageController.text =
            'Yth. Seluruh Penghuni $kosName, saat ini sedang terjadi gangguan listrik sementara. Mohon cabut perangkat elektronik yang tidak diperlukan.';
        break;
      case 'Info Tagihan':
        _titleController.text = 'Pengingat Pembayaran Sewa Bulanan';
        _messageController.text =
            'Yth. Seluruh Penghuni $kosName, mohon cek tagihan sewa bulan ini dan unggah bukti transfer melalui aplikasi KosKu. Terima kasih.';
        break;
      case 'Pengumuman Umum':
      default:
        _titleController.text = 'Informasi Lingkungan Kos';
        _messageController.text =
            'Yth. Seluruh Penghuni $kosName, mohon selalu menjaga kebersihan dan ketertiban bersama di area kos. Terima kasih.';
        break;
    }
  }

  void _startEdit(AnnouncementModel item) {
    setState(() {
      _editingAnnouncement = item;
      _selectedCategory = _categories.contains(item.category)
          ? item.category
          : 'Pengumuman Umum';
      _titleController.text = item.title;
      _messageController.text = item.message;
      _selectedTab = 0;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingAnnouncement = null;
      _selectedCategory = 'Pengumuman Umum';
      _titleController.clear();
      _messageController.clear();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    final editing = _editingAnnouncement;
    final notifier = ref.read(announcementsControllerProvider.notifier);
    final bool ok;
    if (editing != null) {
      ok = await notifier.updateAnnouncement(
        announcementId: editing.id,
        title: _titleController.text,
        message: _messageController.text,
        category: _selectedCategory,
      );
    } else {
      ok = await notifier.createAnnouncement(
        title: _titleController.text,
        message: _messageController.text,
        category: _selectedCategory,
        kosId: widget.kosId,
      );
    }

    if (!mounted) return;
    setState(() => _isSending = false);

    if (ok) {
      final wasEditing = editing != null;
      _cancelEdit();
      setState(() => _selectedTab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasEditing
                ? 'Broadcast berhasil diperbarui!'
                : 'Broadcast berhasil dikirim ke seluruh penghuni!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      final err = ref.read(announcementsControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err?.toString() ?? 'Gagal menyimpan broadcast.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _deleteBroadcast(AnnouncementModel item) async {
    final ok = await ref
        .read(announcementsControllerProvider.notifier)
        .deleteAnnouncement(item.id);
    if (!mounted) return;
    if (_editingAnnouncement?.id == item.id) {
      _cancelEdit();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Broadcast "${item.title}" dihapus.'
              : 'Gagal menghapus broadcast.',
        ),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _deleteAllBroadcasts(List<AnnouncementModel> broadcasts) async {
    if (broadcasts.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Semua Broadcast?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Semua ${broadcasts.length} pengumuman pada ${widget.kosName} akan dihapus dari papan pengumuman penghuni.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final notifier = ref.read(announcementsControllerProvider.notifier);
    var deletedCount = 0;
    for (final item in broadcasts) {
      final ok = await notifier.deleteAnnouncement(item.id);
      if (ok) deletedCount++;
    }
    if (!mounted) return;
    _cancelEdit();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$deletedCount broadcast berhasil dihapus.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allAnnouncements =
        ref.watch(announcementsStreamProvider).asData?.value ?? const [];
    final broadcasts = allAnnouncements
        .where(
          (a) =>
              a.targetUid == null &&
              (widget.kosId == null || a.kosId == widget.kosId),
        )
        .toList();
    final maxHeight = MediaQuery.of(context).size.height * 0.86;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            Container(
              color: const Color(0xFFF7F9FD),
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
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
                          _editingAnnouncement != null
                              ? 'Edit Broadcast'
                              : 'Broadcast Pengumuman',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Kirim & kelola pengumuman untuk ${widget.kosName}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSending
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: const Color(0xFF64748B),
                  ),
                ],
              ),
            ),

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
                    _BroadcastTabPill(
                      label: _editingAnnouncement != null
                          ? 'Edit Pesan'
                          : 'Buat Baru',
                      selected: _selectedTab == 0,
                      onTap: () => setState(() => _selectedTab = 0),
                    ),
                    _BroadcastTabPill(
                      label: 'Riwayat (${broadcasts.length})',
                      selected: _selectedTab == 1,
                      onTap: () => setState(() => _selectedTab = 1),
                    ),
                  ],
                ),
              ),
            ),

            Flexible(
              child: _selectedTab == 0
                  ? _buildFormBody()
                  : _buildHistoryBody(broadcasts),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_editingAnnouncement != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_note_rounded,
                      size: 18,
                      color: Color(0xFF1D4ED8),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Sedang mengedit broadcast sebelumnya',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _cancelEdit,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kategori Pengumuman',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                if (_editingAnnouncement == null)
                  InkWell(
                    onTap: () =>
                        setState(() => _applyTemplate(_selectedCategory)),
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        'Isi Template',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              items: _categories
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c, style: const TextStyle(fontSize: 13)),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 12),

            const Text(
              'Judul Broadcast',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'Contoh: Jadwal Fogging Besok Pagi',
                hintStyle:
                    const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Judul broadcast wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 12),

            const Text(
              'Isi Pesan Pengumuman',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _messageController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tulis informasi penting untuk seluruh penghuni...',
                hintStyle:
                    const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Isi pesan wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 18),

            SizedBox(
              height: 46,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0D47E1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isSending ? null : _submit,
                icon: _isSending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _editingAnnouncement != null
                            ? Icons.save_outlined
                            : Icons.send_rounded,
                        size: 18,
                      ),
                label: Text(
                  _editingAnnouncement != null
                      ? 'Simpan Perubahan'
                      : 'Kirim Broadcast Sekarang',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryBody(List<AnnouncementModel> broadcasts) {
    if (broadcasts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.campaign_outlined, size: 38, color: Color(0xFF94A3B8)),
            SizedBox(height: 8),
            Text(
              'Belum Ada Broadcast',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Broadcast pengumuman yang Anda kirim akan tersimpan di sini dan dapat diedit kapan saja.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          child: Row(
            children: [
              Text(
                '${broadcasts.length} Pengumuman Aktif',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _deleteAllBroadcasts(broadcasts),
                icon: const Icon(
                  Icons.delete_sweep_outlined,
                  size: 16,
                  color: Color(0xFFDC2626),
                ),
                label: const Text(
                  'Hapus Semua',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFDC2626),
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: broadcasts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final item = broadcasts[index];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.category,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            DateFormatter.formatDate(item.createdAt),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Broadcast',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _startEdit(item),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Hapus Broadcast',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _deleteBroadcast(item),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BroadcastTabPill extends StatelessWidget {
  const _BroadcastTabPill({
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
              fontSize: 12,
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
