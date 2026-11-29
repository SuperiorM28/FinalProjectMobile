import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/announcements_provider.dart';

/// Menampilkan dialog pembuatan pengumuman / broadcast baru khusus Pemilik Kos.
Future<void> showOwnerCreateAnnouncementDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final messageController = TextEditingController();
  String selectedCategory = 'Informasi';

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Siarkan Pengumuman Kos'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Kategori Pengumuman',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        'Informasi',
                        'Perawatan',
                        'Tagihan',
                        'Penting',
                      ].map((cat) {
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
                        labelText: 'Judul Pengumuman',
                        hintText: 'Contoh: Jadwal Pembersihan Tandon Air',
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Judul pengumuman wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: messageController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Isi Pesan',
                        hintText:
                            'Tuliskan informasi lengkap untuk seluruh penghuni...',
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Isi pengumuman wajib diisi.'
                          : null,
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
                      .read(announcementsControllerProvider.notifier)
                      .createAnnouncement(
                        title: titleController.text,
                        message: messageController.text,
                        category: selectedCategory,
                      );
                  if (ok && dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                },
                child: const Text('Kirim'),
              ),
            ],
          );
        },
      );
    },
  );
}
