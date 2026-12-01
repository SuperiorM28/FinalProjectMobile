part of '../resident_home_screen.dart';


class _GreetingHeaderSection extends StatelessWidget {
  const _GreetingHeaderSection({
    required this.resident,
    required this.room,
    required this.kosName,
    required this.onTapJoinRoom,
  });

  final UserModel resident;
  final RoomModel? room;
  final String kosName;
  final VoidCallback onTapJoinRoom;

  @override
  Widget build(BuildContext context) {
    final String badgeText;
    if (resident.hasRoom) {
      final number = room?.roomNumber ?? resident.roomNumber ?? '-';
      badgeText = 'Kamar $number';
    } else {
      badgeText = 'Belum Ada Kamar • Gabung';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: resident.hasRoom ? null : onTapJoinRoom,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: resident.hasRoom
                        ? ResidentPalette.pillBlue
                        : ResidentPalette.amberBg,
                    borderRadius: BorderRadius.circular(20),
                    border: resident.hasRoom
                        ? null
                        : Border.all(color: ResidentPalette.amberBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        resident.hasRoom
                            ? Icons.apartment_rounded
                            : Icons.vpn_key_rounded,
                        size: 14,
                        color: resident.hasRoom
                            ? ResidentPalette.darkBlue
                            : ResidentPalette.amberTitle,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: resident.hasRoom
                                ? ResidentPalette.darkBlue
                                : ResidentPalette.amberTitle,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Halo, ${resident.name} 👋',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                kosName,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JoinRoomPromptBanner extends StatelessWidget {
  const _JoinRoomPromptBanner({required this.onJoinTap});

  final VoidCallback onJoinTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ResidentPalette.pillBlue, width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ResidentPalette.softBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              color: ResidentPalette.primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aktifkan Kamar Anda',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Masukkan kode undangan 6 digit dari pemilik kos.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ResidentPalette.primaryBlue,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: onJoinTap,
            child: const Text('Gabung'),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementHighlightBanner extends StatelessWidget {
  const _AnnouncementHighlightBanner({
    required this.latestAnnouncement,
    required this.totalCount,
    required this.onTap,
  });

  final AnnouncementModel? latestAnnouncement;
  final int totalCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = latestAnnouncement?.title ?? 'Informasi Lingkungan Kos';
    final message = latestAnnouncement?.message ??
        'Belum ada pengumuman darurat saat ini. Ketuk di sini untuk melihat papan pengumuman kos.';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFFEF9E7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ResidentPalette.amberBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ResidentPalette.amberIcon,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ResidentPalette.amberBadge,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '● PENGUMUMAN KOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        if (totalCount > 1) ...[
                          const Spacer(),
                          Text(
                            '+${totalCount - 1} lainnya',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: ResidentPalette.amberTitle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: ResidentPalette.amberTitle,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ResidentPalette.amberBody,
                        height: 1.42,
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
  }
}
