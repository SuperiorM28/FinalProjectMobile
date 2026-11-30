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
  static const Color darkBlue = Color(0xFF1E3A8A);
  static const Color softBlue = Color(0xFFEFF6FF);
  static const Color pillBlue = Color(0xFFDBEAFE);
  static const Color surfaceTint = Color(0xFFF1F5FF);
  static const Color pageBg = Color(0xFFF8FAFC);

  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color amberBadge = Color(0xFFF59E0B);
  static const Color amberIcon = Color(0xFFF97316);
  static const Color amberTitle = Color(0xFF78350F);
  static const Color amberBody = Color(0xFF92400E);
}

/// Dialog Tata Tertib Kos (Jam malam, tamu, kebersihan, dan pembayaran).
Future<void> showResidentKosInfoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ResidentPalette.softBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.gavel_rounded,
              color: ResidentPalette.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Tata Tertib Kos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _RuleItem(
              number: '1',
              title: 'Jam Malam & Akses Gerbang',
              description:
                  'Batas jam tenang pukul 22.00 WIB. Penghuni yang pulang di atas pukul 23.00 WIB wajib mengunci kembali pagar utama.',
            ),
            SizedBox(height: 12),
            _RuleItem(
              number: '2',
              title: 'Ketentuan Tamu',
              description:
                  'Tamu berkunjung maksimal pukul 21.30 WIB di ruang tamu yang disediakan dan dilarang menginap tanpa izin pengelola.',
            ),
            SizedBox(height: 12),
            _RuleItem(
              number: '3',
              title: 'Pembayaran Sewa Bulanan',
              description:
                  'Pembayaran dilakukan paling lambat sesuai tanggal jatuh tempo tagihan dan wajib mengunggah konfirmasi transfer di menu Tagihan.',
            ),
            SizedBox(height: 12),
            _RuleItem(
              number: '4',
              title: 'Kebersihan & Fasilitas Kamar',
              description:
                  'Jaga kebersihan kamar dan area bersama. Segera laporkan kendala air, listrik, atau fasilitas melalui fitur Lapor Kerusakan.',
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: ResidentPalette.primaryBlue,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Saya Mengerti'),
        ),
      ],
    ),
  );
}

class _RuleItem extends StatelessWidget {
  const _RuleItem({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ResidentPalette.pillBlue,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: ResidentPalette.primaryBlue,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dialog Kontak Pemilik / WhatsApp Pengelola Kos & Informasi Rekening Pembayaran.
Future<void> showResidentOwnerContactDialog(BuildContext context) {
  const whatsappNumber = '0812-3456-7890';
  const bankAccount = '1234567890';

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ResidentPalette.softBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.chat_outlined,
              color: ResidentPalette.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Kontak Pengelola Kos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Hubungi pemilik atau penjaga kos untuk keperluan darurat, konfirmasi tamu, maupun pertanyaan pembayaran.',
            style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 16),
          _CopyableInfoTile(
            icon: Icons.phone_android_rounded,
            label: 'WhatsApp Pengelola Kos',
            value: whatsappNumber,
            subtitle: 'Jam respons cepat: 08.00 – 21.00 WIB',
            onCopy: () {
              Clipboard.setData(
                const ClipboardData(text: '081234567890'),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nomor WhatsApp pengelola berhasil disalin.'),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _CopyableInfoTile(
            icon: Icons.account_balance_outlined,
            label: 'Rekening BCA Resmi KosKu',
            value: bankAccount,
            subtitle: 'a.n. Pengelola Griya Harmoni Sentosa',
            onCopy: () {
              Clipboard.setData(const ClipboardData(text: bankAccount));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nomor rekening kos berhasil disalin.'),
                ),
              );
            },
          ),
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: ResidentPalette.primaryBlue,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

class _CopyableInfoTile extends StatelessWidget {
  const _CopyableInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ResidentPalette.softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: ResidentPalette.primaryBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salin',
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 18,
              color: ResidentPalette.primaryBlue,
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
