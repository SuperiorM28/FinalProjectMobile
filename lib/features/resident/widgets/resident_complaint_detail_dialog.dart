part of '../resident_complaints_screen.dart';

/// Dialog detail laporan keluhan & foto bukti yang sudah dikirim penghuni kepada pemilik.
Future<void> showResidentComplaintDetailDialog(
  BuildContext context,
  ComplaintModel complaint,
  String ticketCode,
) {
  final isResolved = complaint.status == ComplaintStatuses.selesai;
  final isInProgress = complaint.status == ComplaintStatuses.diproses;
  final photoBytes = ImageProofHelper.decodeDataUri(complaint.photoUrl);
  final hasNetworkPhoto = photoBytes == null &&
      (complaint.photoUrl?.startsWith('http://') == true ||
          complaint.photoUrl?.startsWith('https://') == true);
  final cleanDescription = complaint.description
      .replaceAll(RegExp(r'\n?\[Bukti Foto:.*?\]'), '')
      .trim();

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.of(dialogContext).size.height * 0.85;
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 430, maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isResolved
                            ? const Color(0xFFCCFBF1)
                            : const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        isResolved
                            ? Icons.check_circle_rounded
                            : Icons.report_problem_outlined,
                        size: 20,
                        color: isResolved
                            ? const Color(0xFF0F766E)
                            : ResidentPalette.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Detail Laporan Keluhan',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '$ticketCode • Kamar ${complaint.roomNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: const Color(0xFF475569),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Status & Kategori Pill
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isResolved
                            ? const Color(0xFFCCFBF1)
                            : (isInProgress
                                ? const Color(0xFFE0F2FE)
                                : const Color(0xFFDBEAFE)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isResolved
                            ? '✓ Selesai'
                            : '● ${ComplaintStatuses.label(complaint.status)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isResolved
                              ? const Color(0xFF0F766E)
                              : (isInProgress
                                  ? const Color(0xFF0369A1)
                                  : ResidentPalette.primaryBlue),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        complaint.category,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Judul & Deskripsi
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        complaint.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (cleanDescription.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          cleanDescription,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                            height: 1.45,
                          ),
                        ),
                      ],
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Dilaporkan: ${DateFormatter.formatDateTime(complaint.createdAt)} WIB',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isResolved && complaint.resolvedAt != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 14,
                              color: Color(0xFF0F766E),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Diselesaikan: ${DateFormatter.formatDateTime(complaint.resolvedAt!)} WIB',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF0F766E),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                const Text(
                  'Foto Bukti Keluhan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                if (photoBytes != null || hasNetworkPhoto)
                  GestureDetector(
                    onTap: () {
                      showDialog<void>(
                        context: dialogContext,
                        barrierColor: Colors.black87,
                        builder: (zoomCtx) => Dialog(
                          backgroundColor: Colors.transparent,
                          insetPadding: const EdgeInsets.all(12),
                          child: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 4.0,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: photoBytes != null
                                      ? Image.memory(
                                          photoBytes,
                                          fit: BoxFit.contain,
                                        )
                                      : Image.network(
                                          complaint.photoUrl!,
                                          fit: BoxFit.contain,
                                        ),
                                ),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => Navigator.of(zoomCtx).pop(),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxHeight: 260),
                            color: const Color(0xFFF1F5F9),
                            child: photoBytes != null
                                ? Image.memory(photoBytes, fit: BoxFit.contain)
                                : Image.network(
                                    complaint.photoUrl!,
                                    fit: BoxFit.contain,
                                  ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Ketuk untuk perbesar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.image_not_supported_outlined,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tidak ada foto bukti yang dilampirkan pada keluhan ini.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),

                SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ResidentPalette.deepRoyalBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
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
}
