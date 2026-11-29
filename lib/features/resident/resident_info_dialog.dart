import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Menampilkan dialog tata tertib dan informasi pembayaran khusus layar Penghuni (`feature/fe-resident`).
Future<void> showResidentKosInfoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.menu_book_rounded, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(child: Text('Informasi & Tata Tertib Kos')),
        ],
      ),
      content: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ketentuan Umum Penghuni:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              '1. Menjaga kebersihan, ketenangan, dan keamanan lingkungan kos.',
            ),
            SizedBox(height: 4),
            Text(
              '2. Pembayaran sewa dilakukan setiap bulan sebelum tanggal jatuh tempo.',
            ),
            SizedBox(height: 4),
            Text(
              '3. Konfirmasikan bukti transfer melalui menu Tagihan agar diverifikasi pemilik.',
            ),
            SizedBox(height: 4),
            Text(
              '4. Laporkan kerusakan fasilitas segera melalui menu Keluhan sesuai tingkat urgensi.',
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}
