import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/announcements_provider.dart';

/// Menampilkan pop-up Kirim Broadcast / Pengumuman ke semua penghuni khusus Pemilik Kos.
Future<void> showOwnerCreateAnnouncementDialog(
  BuildContext context,
  WidgetRef ref, {
  String kosName = 'Kost Griya Harmoni',
}) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final messageController = TextEditingController();
  String selectedCategory = 'Pengumuman Umum';
  bool isSending = false;

  const categories = <String>[
    'Pengumuman Umum',
    'Maintenance / Perbaikan',
    'Darurat',
    'Info Tagihan',
  ];

  void applyTemplate(String category) {
    switch (category) {
      case 'Maintenance / Perbaikan':
        titleController.text = 'Pembersihan Toren Air Bersih Besok Pagi';
        messageController.text =
            'Yth. Seluruh Penghuni $kosName, besok Sabtu pukul 08.00 - 11.00 WIB akan dilakukan kuras toren air berkala. Mohon tampung air secukupnya. Terima kasih.';
        break;
      case 'Darurat':
        titleController.text = 'Pemberitahuan Gangguan Listrik Sementara';
        messageController.text =
            'Yth. Seluruh Penghuni $kosName, saat ini sedang terjadi pemadaman listrik sementara dari PLN. Teknisi sedang memantau situasi. Harap cabut perangkat elektronik yang tidak diperlukan.';
        break;
      case 'Info Tagihan':
        titleController.text = 'Pengingat Pembayaran Sewa Bulanan';
        messageController.text =
            'Yth. Seluruh Penghuni $kosName, mengingatkan bahwa pembayaran sewa bulan ini jatuh tempo tanggal 5. Mohon unggah bukti transfer melalui aplikasi KosKu. Terima kasih.';
        break;
      case 'Pengumuman Umum':
      default:
        titleController.text = 'Pembersihan Toren Air Bersih Besok Pagi';
        messageController.text =
            'Yth. Seluruh Penghuni $kosName, besok Sabtu pukul 08.00 - 11.00 WIB akan dilakukan kuras toren air berkala. Mohon tampung air secukupnya. Terima kasih.';
        break;
    }
  }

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
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                            Icons.campaign_rounded,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kirim Broadcast',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Pengumuman ke Semua Penghuni',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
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

                    // Kategori Pengumuman
                    const Text(
                      'Kategori Pengumuman',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final isSelected = selectedCategory == cat;
                        return InkWell(
                          onTap: () {
                            setDialogState(() => selectedCategory = cat);
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Judul Broadcast
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Judul Broadcast',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          'Maks. 60 Karakter',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: titleController,
                      maxLength: 60,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Pembersihan Toren Air Bersih Besok Pagi',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w400,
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
                          ? 'Judul broadcast wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Isi Pesan + Template Siap
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Isi Pesan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            setDialogState(() {
                              applyTemplate(selectedCategory);
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 13,
                                color: Color(0xFF0F766E),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Template Siap',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F766E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: messageController,
                      minLines: 4,
                      maxLines: 5,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF1E293B),
                        height: 1.45,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Yth. Seluruh Penghuni $kosName, besok Sabtu pukul 08.00 - 11.00 WIB akan dilakukan kuras toren air berkala. Mohon tampung air secukupnya. Terima kasih.',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          height: 1.45,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF1F5FD),
                        contentPadding: const EdgeInsets.all(14),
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
                          ? 'Isi pesan wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 18),

                    // Tombol Kirim Broadcast Sekarang
                    ElevatedButton.icon(
                      onPressed: isSending
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSending = true);
                              final ok = await ref
                                  .read(
                                      announcementsControllerProvider.notifier)
                                  .createAnnouncement(
                                    title: titleController.text,
                                    message: messageController.text,
                                    category: selectedCategory,
                                  );
                              if (!dialogContext.mounted) return;
                              setDialogState(() => isSending = false);
                              if (ok) {
                                Navigator.of(dialogContext).pop();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Broadcast pengumuman berhasil dikirim!',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: isSending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              size: 17,
                              color: Colors.white,
                            ),
                      label: Text(
                        isSending ? 'Mengirim...' : 'Kirim Broadcast Sekarang',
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
