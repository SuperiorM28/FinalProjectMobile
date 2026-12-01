import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/announcement_model.dart';
import '../../models/kos_settings_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/kos_settings_provider.dart';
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

/// Dialog "Tata Tertib Kos" (Pedoman Wajib) yang tersinkronisasi dari Pemilik Kos.
Future<void> showResidentKosInfoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.82;

      return Consumer(
        builder: (context, ref, _) {
          final resident = ref.watch(currentUserProfileProvider).asData?.value;
          final hasRoom = resident != null && resident.hasRoom;
          final settings =
              ref.watch(kosSettingsStreamProvider).asData?.value ??
                  KosSettingsModel.empty;
          final kosTitle = hasRoom && settings.kosName.isNotEmpty
              ? settings.kosName
              : (hasRoom ? 'Informasi Kos Anda' : 'Belum terhubung ke kamar');

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
                              Text(
                                kosTitle,
                                style: const TextStyle(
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

                  // Daftar Tata Tertib (Dinamis dari Firestore)
                  Flexible(
                    child: !hasRoom
                        ? const Padding(
                            padding: EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.meeting_room_outlined,
                                  size: 40,
                                  color: Color(0xFF94A3B8),
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Belum Terhubung ke Kamar',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Gabung ke kamar kos terlebih dahulu untuk melihat tata tertib kos dari pemilik.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF64748B),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : settings.rules.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.menu_book_outlined,
                                      size: 40,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Belum Ada Tata Tertib Kos',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Pemilik kos belum menambahkan aturan tata tertib kos.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF64748B),
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding:
                                    const EdgeInsets.fromLTRB(18, 16, 18, 16),
                                itemCount: settings.rules.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, index) {
                                  final rule = settings.rules[index];
                                  return _RuleCardItem(
                                    number: '${index + 1}',
                                    icon: Icons.gavel_rounded,
                                    title: rule.title,
                                    bodySpans: [
                                      TextSpan(text: rule.description),
                                    ],
                                  );
                                },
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
                        label: Text(
                          hasRoom && settings.rules.isNotEmpty
                              ? 'Saya Mengerti & Patuhi'
                              : 'Tutup',
                          style: const TextStyle(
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

/// Dialog "Kontak Pengelola Kos" (Kontak Resmi) yang tersinkronisasi dari Pemilik Kos.
Future<void> showResidentOwnerContactDialog(
  BuildContext context, {
  VoidCallback? onNavigateToComplaints,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      return Consumer(
        builder: (context, ref, _) {
          final resident = ref.watch(currentUserProfileProvider).asData?.value;
          final hasRoom = resident != null && resident.hasRoom;
          final settings =
              ref.watch(kosSettingsStreamProvider).asData?.value ??
                  KosSettingsModel.empty;

          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
                      'Kontak Pengelola & Darurat',
                      style: TextStyle(
                        fontSize: 19,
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
                    const SizedBox(height: 16),

                    if (!hasRoom)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.meeting_room_outlined,
                              size: 36,
                              color: Color(0xFF94A3B8),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum Terhubung ke Kamar',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Gabung ke kamar kos terlebih dahulu untuk melihat kontak pemilik & kontak darurat.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (settings.contacts.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.contact_phone_outlined,
                              size: 36,
                              color: Color(0xFF94A3B8),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum Ada Kontak Tersedia',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Pemilik kos belum menambahkan kontak pengelola atau kontak darurat.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...settings.contacts.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final contact = entry.value;
                        final isEmergency =
                            contact.role.toLowerCase().contains('darurat');
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                idx < settings.contacts.length - 1 ? 10 : 0,
                          ),
                          child: _ContactChannelTile(
                            icon: isEmergency
                                ? Icons.call_outlined
                                : Icons.chat_outlined,
                            iconBg: isEmergency
                                ? const Color(0xFFFEE2E2)
                                : ResidentPalette.waEmerald,
                            iconColor: isEmergency
                                ? const Color(0xFFDC2626)
                                : Colors.white,
                            phone: '${contact.name} (${contact.role})',
                            subtitle: contact.note.isNotEmpty
                                ? '${contact.phone} • ${contact.note}'
                                : contact.phone,
                            buttonLabel: 'Salin',
                            buttonIcon: Icons.copy_rounded,
                            buttonColor: isEmergency
                                ? const Color(0xFFDC2626)
                                : ResidentPalette.primaryBlue,
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: contact.phone),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Nomor ${contact.name} (${contact.phone}) disalin ke papan klip.',
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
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

/// Top sheet daftar Pengumuman Kos atau Notifikasi Penghuni (meluncur dari atas).
Future<void> showResidentAnnouncementsSheet(
  BuildContext context,
  List<AnnouncementModel> announcements, {
  String title = 'Papan Pengumuman Kos',
  String emptyMessage = 'Belum ada pengumuman dari pemilik kos.',
  IconData headerIcon = Icons.campaign_rounded,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (sheetContext, animation, secondaryAnimation) {
      final maxHeight = MediaQuery.of(sheetContext).size.height * 0.72;

      return Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          elevation: 8,
          child: SafeArea(
            bottom: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: maxHeight,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ResidentPalette.amberBg,
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: ResidentPalette.amberBorder),
                          ),
                          child: Icon(
                            headerIcon,
                            color: ResidentPalette.amberIcon,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  Flexible(
                    child: announcements.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 32,
                            ),
                            child: Text(
                              emptyMessage,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFF64748B)),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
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
                  // Handle bar di bawah karena sheet turun dari atas
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 10),
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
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
          ? 'Kamar ${room?.roomNumber ?? resident.roomNumber ?? '-'}${room?.floor != null ? ' • ${room!.floor}' : ''}'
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
