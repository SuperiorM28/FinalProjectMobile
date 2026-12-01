part of '../resident_complaints_screen.dart';

class _StatusTabPill extends StatelessWidget {
  const _StatusTabPill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.inactiveBadgeBg,
    required this.inactiveBadgeFg,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final Color inactiveBadgeBg;
  final Color inactiveBadgeFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? ResidentPalette.deepRoyalBlue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? ResidentPalette.deepRoyalBlue
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF334155),
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.22)
                      : inactiveBadgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : inactiveBadgeFg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComplaintTicketCard extends StatelessWidget {
  const _ComplaintTicketCard({
    required this.complaint,
    required this.ticketCode,
    required this.onTap,
  });

  final ComplaintModel complaint;
  final String ticketCode;
  final VoidCallback onTap;

  ({IconData icon, List<Color> gradient}) _visualForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('air') || lower.contains('mandi')) {
      return (
        icon: Icons.water_drop_outlined,
        gradient: const [Color(0xFFDBEAFE), Color(0xFFBAE6FD)],
      );
    }
    if (lower.contains('listrik') || lower.contains('lampu')) {
      return (
        icon: Icons.lightbulb_outline_rounded,
        gradient: const [Color(0xFF1E293B), Color(0xFF334155)],
      );
    }
    if (lower.contains('wifi') || lower.contains('bersama')) {
      return (
        icon: Icons.wifi_rounded,
        gradient: const [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
      );
    }
    return (
      icon: Icons.ac_unit_rounded,
      gradient: const [Color(0xFFE2E8F0), Color(0xFFF1F5F9)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isResolved = complaint.status == ComplaintStatuses.selesai;
    final isInProgress = complaint.status == ComplaintStatuses.diproses;
    final photoBytes = ImageProofHelper.decodeDataUri(complaint.photoUrl);
    final hasPhotoAttachment =
        photoBytes != null || complaint.description.contains('[Bukti Foto:');
    final cleanDescription = complaint.description
        .replaceAll(RegExp(r'\n?\[Bukti Foto:.*?\]'), '')
        .trim();

    final visual = _visualForCategory(complaint.category);
    final isDarkThumb = visual.gradient.first == const Color(0xFF1E293B);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Baris Kode Tiket & Status Pill
          Row(
            children: [
              Text(
                ticketCode,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              if (isResolved) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '✓ Selesai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormatter.formatDate(
                    complaint.resolvedAt ?? complaint.createdAt,
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ] else ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isInProgress
                        ? const Color(0xFFE0F2FE)
                        : const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '● ${ComplaintStatuses.label(complaint.status)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isInProgress
                          ? const Color(0xFF0369A1)
                          : ResidentPalette.primaryBlue,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Konten Thumbnail Kategori + Judul & Deskripsi
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 78,
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: visual.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (photoBytes != null)
                      Image.memory(photoBytes, fit: BoxFit.cover)
                    else
                      Center(
                        child: isResolved
                            ? Container(
                                width: 34,
                                height: 34,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Color(0xFF0F766E),
                                  size: 20,
                                ),
                              )
                            : Icon(
                                visual.icon,
                                size: 32,
                                color: isDarkThumb
                                    ? const Color(0xFFFBBF24)
                                    : ResidentPalette.darkBlue,
                              ),
                      ),
                    if (hasPhotoAttachment)
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 10,
                              ),
                              SizedBox(width: 2),
                              Text(
                                '1',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      cleanDescription,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 9),
                    if (isResolved)
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 15,
                            color: Color(0xFF0F766E),
                          ),
                          SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Telah diselesaikan oleh Pengelola Kos',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${DateFormatter.formatDateTime(complaint.createdAt)} WIB',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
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
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                Icons.visibility_outlined,
                size: 14,
                color: ResidentPalette.primaryBlue,
              ),
              SizedBox(width: 5),
              Text(
                'Lihat detail & bukti',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ResidentPalette.primaryBlue,
                ),
              ),
              SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: ResidentPalette.primaryBlue,
              ),
            ],
          ),
        ],
          ),
        ),
      ),
    );
  }
}

