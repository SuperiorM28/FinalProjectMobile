part of '../owner_complaints_screen.dart';

extension _OwnerComplaintCardExt on _OwnerComplaintsScreenState {
  Widget _buildComplaintCard(
    BuildContext context,
    _ComplaintDisplayItem item,
  ) {
    final bool isResolved = item.status == ComplaintStatuses.selesai;
    final bool isUrgent = item.urgency == ComplaintUrgencies.darurat ||
        item.urgency == ComplaintUrgencies.tinggi;

    // Warna & ikon berdasarkan urgensi / kategori / status
    final Color iconBg;
    final Color iconColor;
    final IconData leadingIcon;
    final Color badgeBg;
    final Color badgeColor;
    final String badgeLabel;

    if (isResolved) {
      iconBg = const Color(0xFFCCFBF1);
      iconColor = const Color(0xFF0F766E);
      leadingIcon = Icons.check_circle_outline_rounded;
      badgeBg = const Color(0xFFD1FAE5);
      badgeColor = const Color(0xFF059669);
      badgeLabel = 'Selesai';
    } else if (isUrgent) {
      iconBg = const Color(0xFFFEE2E2);
      iconColor = const Color(0xFFDC2626);
      leadingIcon = _iconForCategory(item.categoryShort, isUrgent: true);
      badgeBg = const Color(0xFFFEE2E2);
      badgeColor = const Color(0xFFDC2626);
      badgeLabel = 'Darurat';
    } else {
      iconBg = const Color(0xFFFEF3C7);
      iconColor = const Color(0xFFD97706);
      leadingIcon = _iconForCategory(item.categoryShort, isUrgent: false);
      badgeBg = const Color(0xFFFEF3C7);
      badgeColor = const Color(0xFFD97706);
      badgeLabel = 'Perlu Tindakan';
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris Atas: Ikon + Kamar & Nama + Badge Status
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(leadingIcon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Kamar ${item.roomNumber}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          '•',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.tenantName,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.title} • ${item.categoryShort}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      badgeLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kotak Kutipan Deskripsi + Foto / Kategori + Waktu
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9).withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.format_quote_rounded,
                      size: 16,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '"${item.description}"',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: Color(0xFF334155),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (item.hasPhoto)
                      Expanded(
                        child: InkWell(
                          onTap: () => _showPhotoPreviewDialog(context, item),
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Builder(
                                      builder: (_) {
                                        final memoryBytes =
                                            ImageProofHelper.decodeDataUri(
                                          item.photoUrl,
                                        );
                                        if (memoryBytes != null) {
                                          return Image.memory(
                                            memoryBytes,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                          );
                                        }
                                        if (item.photoAsset != null) {
                                          return Image.asset(
                                            item.photoAsset!,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                          );
                                        }
                                        return Container(
                                          width: 44,
                                          height: 44,
                                          color: const Color(0xFFE2E8F0),
                                          child: const Icon(
                                            Icons.image_outlined,
                                            size: 20,
                                            color: Color(0xFF64748B),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.zoom_in_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 9),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Foto Terlampir',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    '1 Foto Bukti',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF1E293B),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _smallMetaIcon(item.categoryShort),
                              size: 14,
                              color: const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                item.categoryDetail,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF475569),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 13.5,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.timeLabel,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Baris Tombol Aksi Bawah
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isResolved)
                ElevatedButton.icon(
                  onPressed: () => _markAsResolved(item),
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Selesai',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 15,
                        color: Color(0xFF059669),
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Telah Diselesaikan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _iconForCategory(String category, {required bool isUrgent}) {
    final lower = category.toLowerCase();
    if (lower.contains('listrik')) return Icons.bolt_rounded;
    if (lower.contains('air') ||
        lower.contains('sanitasi') ||
        lower.contains('pipa')) {
      return Icons.plumbing_rounded;
    }
    if (lower.contains('wifi') || lower.contains('internet')) {
      return Icons.wifi_off_rounded;
    }
    return isUrgent
        ? Icons.warning_amber_rounded
        : Icons.build_circle_outlined;
  }

  IconData _smallMetaIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('listrik')) return Icons.electrical_services_rounded;
    if (lower.contains('air') ||
        lower.contains('sanitasi') ||
        lower.contains('pipa')) {
      return Icons.water_drop_outlined;
    }
    if (lower.contains('wifi') || lower.contains('internet')) {
      return Icons.wifi_rounded;
    }
    return Icons.handyman_outlined;
  }
}

class _ComplaintDisplayItem {
  const _ComplaintDisplayItem({
    required this.id,
    required this.roomNumber,
    required this.tenantName,
    required this.title,
    required this.categoryShort,
    required this.categoryDetail,
    required this.description,
    required this.urgency,
    required this.status,
    required this.timeLabel,
    required this.hasPhoto,
    this.photoAsset,
    this.photoUrl,
    this.rawComplaint,
  });

  final String id;
  final String roomNumber;
  final String tenantName;
  final String title;
  final String categoryShort;
  final String categoryDetail;
  final String description;
  final String urgency;
  final String status;
  final String timeLabel;
  final bool hasPhoto;
  final String? photoAsset;
  final String? photoUrl;
  final ComplaintModel? rawComplaint;

  _ComplaintDisplayItem copyWith({
    String? status,
  }) {
    return _ComplaintDisplayItem(
      id: id,
      roomNumber: roomNumber,
      tenantName: tenantName,
      title: title,
      categoryShort: categoryShort,
      categoryDetail: categoryDetail,
      description: description,
      urgency: urgency,
      status: status ?? this.status,
      timeLabel: timeLabel,
      hasPhoto: hasPhoto,
      photoAsset: photoAsset,
      photoUrl: photoUrl,
      rawComplaint: rawComplaint,
    );
  }
}
