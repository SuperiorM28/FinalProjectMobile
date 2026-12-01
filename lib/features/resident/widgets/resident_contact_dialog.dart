part of '../resident_info_dialog.dart';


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

