import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/announcement_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import 'join_room_sheet.dart';

/// Palet aksen biru modern khusus antarmuka Penghuni sesuai desain KosKu Resident.
abstract final class ResidentPalette {
  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color deepRoyalBlue = Color(0xFF0A3EB6);
  static const Color darkBlue = Color(0xFF1E3A8A);
  static const Color softBlue = Color(0xFFEFF6FF);
  static const Color pillBlue = Color(0xFFDBEAFE);
  static const Color surfaceTint = Color(0xFFF1F5FF);
  static const Color pageBg = Color(0xFFF8FAFC);
  static const Color waEmerald = Color(0xFF065F46);

  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color amberBadge = Color(0xFFF59E0B);
  static const Color amberIcon = Color(0xFFF97316);
  static const Color amberTitle = Color(0xFF78350F);
  static const Color amberBody = Color(0xFF92400E);
}

/// Dialog "Tata Tertib Kos" (Pedoman Wajib) sesuai desain referensi KosKu Resident.
Future<void> showResidentKosInfoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.82;

      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bagian Header Dialog
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 52,
                      decoration: BoxDecoration(
                        color: ResidentPalette.deepRoyalBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ResidentPalette.pillBlue,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'PEDOMAN WAJIB',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                                color: ResidentPalette.darkBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tata Tertib Kos',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Kost Griya Harmoni Sentosa',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(dialogContext).pop(),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Daftar 5 Poin Tata Tertib (Scrollable)
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  children: const [
                    _RuleCardItem(
                      number: '1',
                      icon: Icons.lock_clock_outlined,
                      title: 'Jam Malam & Akses Gerbang',
                      bodySpans: [
                        TextSpan(text: 'Gerbang utama dikunci pukul '),
                        TextSpan(
                          text: '23:00 WIB',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        TextSpan(
                          text:
                              '. Akses gerbang malam wajib konfirmasi terlebih dahulu kepada penjaga kos.',
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _RuleCardItem(
                      number: '2',
                      icon: Icons.group_off_outlined,
                      title: 'Aturan Tamu & Menginap',
                      bodySpans: [
                        TextSpan(text: 'Tamu lawan jenis '),
                        TextSpan(
                          text: 'dilarang masuk',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' kamar tidur (gunakan ruang tamu). Tamu menginap maksimal 2 hari & wajib melapor.',
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _RuleCardItem(
                      number: '3',
                      icon: Icons.volume_off_outlined,
                      title: 'Ketenangan & Istirahat',
                      bodySpans: [
                        TextSpan(
                          text: 'Jaga ketenangan bersama setelah pukul ',
                        ),
                        TextSpan(
                          text: '22:00 WIB',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        TextSpan(
                          text:
                              '. Hindari suara musik keras atau kegaduhan di lingkungan kos.',
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _RuleCardItem(
                      number: '4',
                      icon: Icons.delete_sweep_outlined,
                      title: 'Kebersihan & Sampah',
                      bodySpans: [
                        TextSpan(
                          text:
                              'Buang sampah pada bak sampah utama di tiap lantai. Dilarang meninggalkan sampah basah berbau di lorong atau depan pintu.',
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    _RuleCardItem(
                      number: '5',
                      icon: Icons.bolt_rounded,
                      title: 'Listrik & Fasilitas Kamar',
                      bodySpans: [
                        TextSpan(
                          text:
                              'Matikan pendingin ruangan (AC), lampu, dan kran saat keluar kamar. Penggunaan alat daya tinggi wajib lapor pengelola.',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Tombol Konfirmasi Bawah
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ResidentPalette.deepRoyalBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 20,
                    ),
                    label: const Text(
                      'Saya Mengerti & Patuhi',
                      style: TextStyle(
                        fontSize: 15,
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
    },
  );
}

class _RuleCardItem extends StatelessWidget {
  const _RuleCardItem({
    required this.number,
    required this.icon,
    required this.title,
    required this.bodySpans,
  });

  final String number;
  final IconData icon;
  final String title;
  final List<InlineSpan> bodySpans;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFD6E8FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0369A1),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 17,
                      color: ResidentPalette.darkBlue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12.8,
                      color: Color(0xFF475569),
                      height: 1.45,
                    ),
                    children: bodySpans,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog "Kontak Pengelola Kos" (Kontak Resmi) sesuai desain referensi KosKu Resident.
Future<void> showResidentOwnerContactDialog(
  BuildContext context, {
  VoidCallback? onNavigateToComplaints,
}) {
  const formattedPhone = '+62 812-3456-7890';
  const rawPhone = '+6281234567890';

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Baris Label KONTAK RESMI & Tombol Tutup
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: ResidentPalette.primaryBlue,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'KONTAK RESMI',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: ResidentPalette.primaryBlue,
                        ),
                      ),
                    ),
                    Material(
                      color: ResidentPalette.softBlue,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(dialogContext).pop(),
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kontak Pengelola Kos',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Hubungi pengelola jika ada kendala darurat atau informasi umum.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 18),

                // Kartu Profil Pengelola Kos
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6FC),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF1E3A8A),
                              Color(0xFF0F766E),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: const TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Hartono Wijaya ',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  TextSpan(
                                    text: '(Pak Har)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Pemilik / Penanggung Jawab',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF15803D),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Flexible(
                                  child: Text(
                                    'Aktif (08:00 - 21:00 WIB)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF15803D),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Baris Aksi Chat WhatsApp
                _ContactChannelTile(
                  icon: Icons.chat_outlined,
                  iconBg: ResidentPalette.waEmerald,
                  iconColor: Colors.white,
                  phone: formattedPhone,
                  subtitle: 'Respon cepat via WhatsApp',
                  buttonLabel: 'Chat WA',
                  buttonIcon: Icons.send_rounded,
                  buttonColor: ResidentPalette.waEmerald,
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: rawPhone));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Nomor WhatsApp (+62 812-3456-7890) disalin ke papan klip.',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),

                // Baris Aksi Panggilan Darurat
                _ContactChannelTile(
                  icon: Icons.call_outlined,
                  iconBg: const Color(0xFFE0E7FF),
                  iconColor: ResidentPalette.primaryBlue,
                  phone: formattedPhone,
                  subtitle: 'Khusus panggilan darurat',
                  buttonLabel: 'Panggil',
                  buttonIcon: Icons.phone_in_talk_outlined,
                  buttonColor: ResidentPalette.primaryBlue,
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: rawPhone));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Nomor telepon darurat (+62 812-3456-7890) disalin.',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Kotak Tips Lapor via Menu Keluhan
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: ResidentPalette.softBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 19,
                          color: ResidentPalette.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 12.3,
                              color: Color(0xFF475569),
                              height: 1.45,
                            ),
                            children: [
                              const TextSpan(
                                text: 'Tips: ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const TextSpan(
                                text:
                                    'Untuk kerusakan fasilitas kamar atau listrik, disarankan melapor via menu ',
                              ),
                              TextSpan(
                                text: 'Keluhan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ResidentPalette.primaryBlue,
                                ),
                                recognizer: onNavigateToComplaints == null
                                    ? null
                                    : (TapGestureRecognizer()
                                      ..onTap = () {
                                        Navigator.of(dialogContext).pop();
                                        onNavigateToComplaints();
                                      }),
                              ),
                              const TextSpan(
                                text: ' agar perbaikan terpantau sistem.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ContactChannelTile extends StatelessWidget {
  const _ContactChannelTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.phone,
    required this.subtitle,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.buttonColor,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String phone;
  final String subtitle;
  final String buttonLabel;
  final IconData buttonIcon;
  final Color buttonColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEF5)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  phone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: onPressed,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 5),
                Icon(buttonIcon, size: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet daftar seluruh Pengumuman Kos (saat ikon lonceng diketuk).
Future<void> showResidentAnnouncementsSheet(
  BuildContext context,
  List<AnnouncementModel> announcements,
) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: ResidentPalette.amberBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: ResidentPalette.amberBorder),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: ResidentPalette.amberIcon,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Papan Pengumuman Kos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: announcements.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada pengumuman dari pemilik kos.',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: announcements.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            final item = announcements[index];
                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: ResidentPalette.amberBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: ResidentPalette.amberBorder,
                                ),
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
                                          color: ResidentPalette.amberBadge,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          item.category.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        DateFormatter.formatDateTime(
                                          item.createdAt,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: ResidentPalette.amberBody,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: ResidentPalette.amberTitle,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.message,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: ResidentPalette.amberBody,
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
            ),
          );
        },
      );
    },
  );
}

/// Bottom sheet Profil & Akun Penghuni (saat avatar kanan atas diketuk).
Future<void> showResidentProfileSheet(
  BuildContext context,
  WidgetRef ref, {
  required UserModel resident,
  required RoomModel? room,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final roomLabel = resident.hasRoom
          ? 'Kamar ${room?.roomNumber ?? resident.roomNumber ?? '-'}${room?.floor != null ? ' • ${room!.floor}' : ''}'
          : 'Belum terhubung ke kamar';

      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            const SizedBox(height: 20),
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: ResidentPalette.primaryBlue,
                  child: Text(
                    resident.name.isNotEmpty
                        ? resident.name[0].toUpperCase()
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
                        resident.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        resident.email,
                        style: const TextStyle(
                          fontSize: 13,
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
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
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
                  if (resident.phone != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'No. Telepon: ${resident.phone}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!resident.hasRoom) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: ResidentPalette.primaryBlue,
                ),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  showJoinRoomSheet(context, resident: resident);
                },
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Gabung Kamar dengan Kode Undangan'),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
                side: const BorderSide(color: Color(0xFFFECACA)),
              ),
              onPressed: () {
                Navigator.of(sheetContext).pop();
                ref.read(authControllerProvider.notifier).signOut();
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar Akun'),
            ),
          ],
        ),
      );
    },
  );
}
