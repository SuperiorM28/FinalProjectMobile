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

part 'widgets/resident_contact_dialog.dart';
part 'widgets/resident_announcements_profile_sheets.dart';
part 'widgets/resident_profile_sheet.dart';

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
