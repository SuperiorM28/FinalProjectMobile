part of '../owner_home_screen.dart';

extension _OwnerDashboardSections on _OwnerDashboardTab {
  // 2. Hero Card Info Kos & Tombol QR Code
  Widget _buildKosHeroCard(
    BuildContext context,
    WidgetRef ref, {
    required List<RoomModel> rooms,
    required int totalRooms,
    required int occupiedCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              // Icon Rumah / Gedung
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.home_work_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),

              // Info Kos
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentProperty.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kapasitas: $totalRooms Kamar • ${allProperties.indexOf(currentProperty) + 1} dari ${allProperties.length} Aktif',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // Badge Mode Pemilik
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0EDFE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 13,
                      color: Color(0xFF2563EB),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Mode Pemilik',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sub-Box Putih: Undang Cepat & Tombol QR
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 22,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Undang Cepat',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Scan QR atau bagikan kode',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: () => _showSelectRoomQRSheet(context, ref, rooms),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.qr_code_2_rounded, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Lihat QR & Pilih Kamar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Grid 2x2 Metric Cards
  Widget _buildMetricsGrid({
    required String displayIncomeStr,
    required String displayUnpaidStr,
    required int unpaidPenghuniCount,
    required double occupancyRatio,
    required int occupancyPercent,
    required int occupiedCount,
    required int totalRooms,
    required int activeTicketsCount,
    required int urgentTicketsCount,
  }) {
    return Column(
      children: [
        Row(
          children: [
            // Card 1: Pemasukan Bulan Ini
            Expanded(
              child: _MetricCard(
                icon: Icons.payments_outlined,
                iconColor: const Color(0xFF2563EB),
                iconBgColor: const Color(0xFFEFF6FF),
                badgeText: null,
                badgeBgColor: const Color(0xFFEFF6FF),
                badgeTextColor: const Color(0xFF2563EB),
                title: 'Pemasukan Bulan Ini',
                valueText: displayIncomeStr,
                onTap: () => onNavigateTab(2),
              ),
            ),
            const SizedBox(width: 12),

            // Card 2: Tunggakan Tertunda
            Expanded(
              child: _MetricCard(
                icon: Icons.receipt_long_outlined,
                iconColor: const Color(0xFFDC2626),
                iconBgColor: const Color(0xFFFEF2F2),
                badgeText: '$unpaidPenghuniCount Penghuni',
                badgeBgColor: const Color(0xFFFEE2E2),
                badgeTextColor: const Color(0xFFDC2626),
                title: 'Tunggakan Tertunda',
                valueText: displayUnpaidStr,
                valueColor: const Color(0xFFDC2626),
                onTap: () => onNavigateTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Card 3: Tingkat Okupansi
            Expanded(
              child: _MetricCard(
                icon: Icons.bed_outlined,
                iconColor: const Color(0xFF2563EB),
                iconBgColor: const Color(0xFFEFF6FF),
                badgeText: '$occupancyPercent%',
                badgeBgColor: const Color(0xFFEFF6FF),
                badgeTextColor: const Color(0xFF2563EB),
                title: 'Tingkat Okupansi',
                valueText: '$occupiedCount / $totalRooms Kamar',
                bottomWidget: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: occupancyRatio,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor:
                          const AlwaysStoppedAnimation(Color(0xFF2563EB)),
                    ),
                  ),
                ),
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 12),

            // Card 4: Keluhan Aktif
            Expanded(
              child: _MetricCard(
                icon: Icons.support_agent_outlined,
                iconColor: const Color(0xFF0D9488),
                iconBgColor: const Color(0xFFF0FDFA),
                badgeText: null,
                badgeBgColor: const Color(0xFFCCFBF1),
                badgeTextColor: const Color(0xFF0F766E),
                title: 'Keluhan Aktif',
                valueText: '$activeTicketsCount Tiket',
                subtitleText: '$urgentTicketsCount butuh penugasan',
                onTap: () => onNavigateTab(3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 4. Aksi Cepat
  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Aksi Cepat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            Text(
              'Pintasan Rutin',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Tambah Kamar
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_home_work_rounded,
                iconBgColor: const Color(0xFF2563EB),
                iconColor: Colors.white,
                title: 'Tambah Kamar',
                subtitle: 'Unit / Fasilitas',
                onTap: () => showOwnerAddOrEditRoomDialog(
                  context,
                  ref,
                  kosId: currentProperty.id,
                  kosName: currentProperty.name,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Kirim Broadcast
            Expanded(
              child: _QuickActionButton(
                icon: Icons.mark_email_unread_outlined,
                iconBgColor: const Color(0xFFDBEAFE),
                iconColor: const Color(0xFF2563EB),
                title: 'Kirim Broadc...',
                subtitle: 'Pemberitahuan',
                onTap: () => showOwnerCreateAnnouncementDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Tata Tertib Kos
            Expanded(
              child: _QuickActionButton(
                icon: Icons.gavel_rounded,
                iconBgColor: const Color(0xFFECFDF5),
                iconColor: const Color(0xFF0F766E),
                title: 'Tata Tertib',
                subtitle: 'Aturan Kos',
                onTap: () => showOwnerKosSettingsDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                  initialTab: 0,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Kontak & Darurat
            Expanded(
              child: _QuickActionButton(
                icon: Icons.contact_phone_outlined,
                iconBgColor: const Color(0xFFFEF2F2),
                iconColor: const Color(0xFFDC2626),
                title: 'Kontak Darurat',
                subtitle: 'Pemilik & Admin',
                onTap: () => showOwnerKosSettingsDialog(
                  context,
                  ref,
                  kosName: currentProperty.name,
                  initialTab: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
