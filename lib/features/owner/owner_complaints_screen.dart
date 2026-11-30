import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../models/complaint_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaints_provider.dart';

/// Layar manajemen keluhan fasilitas khusus peran `pemilik`.
class OwnerComplaintsScreen extends ConsumerStatefulWidget {
  const OwnerComplaintsScreen({
    super.key,
    this.owner,
    this.kosName = 'Kost Griya Harmoni',
    this.onNavigateTab,
    this.onEditProfile,
    this.onOpenKosSwitcher,
    this.onOpenNotifications,
  });

  final UserModel? owner;
  final String kosName;
  final ValueChanged<int>? onNavigateTab;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenKosSwitcher;
  final VoidCallback? onOpenNotifications;

  @override
  ConsumerState<OwnerComplaintsScreen> createState() =>
      _OwnerComplaintsScreenState();
}

class _OwnerComplaintsScreenState extends ConsumerState<OwnerComplaintsScreen> {
  int _selectedSegment = 0; // 0 = Perlu Tindakan, 1 = Selesai

  /// Data contoh awal saat Firestore belum memiliki keluhan agar tampilan langsung interaktif.
  final List<_ComplaintDisplayItem> _sampleComplaints = [
    _ComplaintDisplayItem(
      id: 'sample-102',
      roomNumber: '102',
      tenantName: 'Rina Safitri',
      title: 'AC Bocor & Menetes',
      categoryShort: 'Fasilitas',
      categoryDetail: 'Fasilitas Kamar',
      description:
          'Air AC menetes deras ke kasur sejak jam 2 malam, unit outdoor bunyi berdengung keras.',
      urgency: ComplaintUrgencies.darurat,
      status: ComplaintStatuses.menunggu,
      timeLabel: '45 menit lalu',
      hasPhoto: true,
      photoAsset: 'assets/images/kost_default.jpg',
    ),
    _ComplaintDisplayItem(
      id: 'sample-204',
      roomNumber: '204',
      tenantName: 'Budi Santoso',
      title: 'Lampu Kamar Mandi Mati',
      categoryShort: 'Kelistrikan',
      categoryDetail: 'Kelistrikan Kamar',
      description:
          'Lampu kamar mandi mati mendadak sejak sore, saklar agak longgar tidak mau menyala.',
      urgency: ComplaintUrgencies.sedang,
      status: ComplaintStatuses.menunggu,
      timeLabel: '2 jam lalu',
      hasPhoto: false,
    ),
    _ComplaintDisplayItem(
      id: 'sample-105',
      roomNumber: '105',
      tenantName: 'Aditya Pratama',
      title: 'Keran Wastafel Patah / Rembes',
      categoryShort: 'Sanitasi',
      categoryDetail: 'Saluran & Sanitasi',
      description:
          'Keran wastafel patah saat diputar dan air merembes membasahi lantai.',
      urgency: ComplaintUrgencies.darurat,
      status: ComplaintStatuses.menunggu,
      timeLabel: '4 jam lalu',
      hasPhoto: false,
    ),
    _ComplaintDisplayItem(
      id: 'sample-101',
      roomNumber: '101',
      tenantName: 'Dimas Aditya',
      title: 'Wi-Fi Kamar Tidak Stabil',
      categoryShort: 'Internet',
      categoryDetail: 'Jaringan & Wi-Fi',
      description:
          'Sinyal Wi-Fi lantai 1 sering putus-nyambung sejak kemarin malam.',
      urgency: ComplaintUrgencies.sedang,
      status: ComplaintStatuses.selesai,
      timeLabel: '1 hari lalu',
      hasPhoto: false,
    ),
    _ComplaintDisplayItem(
      id: 'sample-202',
      roomNumber: '202',
      tenantName: 'Salsa Nadira',
      title: 'Kunci Pintu Balkon Macet',
      categoryShort: 'Keamanan',
      categoryDetail: 'Pintu & Kunci',
      description:
          'Slot kunci pintu balkon susah dikunci dari dalam dan berbunyi keras.',
      urgency: ComplaintUrgencies.sedang,
      status: ComplaintStatuses.selesai,
      timeLabel: '2 hari lalu',
      hasPhoto: false,
    ),
  ];

  /// Tambahan hitungan riwayat selesai historis untuk mode contoh agar sesuai ringkasan (12).
  static const int _historicalResolvedOffset = 10;

  String _formatRelativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  List<_ComplaintDisplayItem> _mapFirestoreComplaints(
    List<ComplaintModel> items,
  ) {
    return items.map((c) {
      return _ComplaintDisplayItem(
        id: c.id,
        roomNumber: c.roomNumber,
        tenantName: c.tenantName ?? 'Penghuni',
        title: c.title,
        categoryShort: c.category,
        categoryDetail: c.category,
        description: c.description,
        urgency: c.urgency,
        status: c.status,
        timeLabel: _formatRelativeTime(c.createdAt),
        hasPhoto: false,
        rawComplaint: c,
      );
    }).toList();
  }

  Future<void> _markAsResolved(_ComplaintDisplayItem item) async {
    if (item.rawComplaint != null) {
      final ok = await ref
          .read(complaintsControllerProvider.notifier)
          .updateComplaintStatus(
            complaintId: item.rawComplaint!.id,
            newStatus: ComplaintStatuses.selesai,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Keluhan Kamar ${item.roomNumber} ditandai selesai.'
                  : 'Gagal memperbarui status keluhan.',
            ),
          ),
        );
      }
      return;
    }

    setState(() {
      final index = _sampleComplaints.indexWhere((c) => c.id == item.id);
      if (index != -1) {
        _sampleComplaints[index] = _sampleComplaints[index].copyWith(
          status: ComplaintStatuses.selesai,
        );
      }
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Keluhan Kamar ${item.roomNumber} ditandai selesai.'),
        ),
      );
    }
  }

  void _showPhotoPreviewDialog(
    BuildContext context,
    _ComplaintDisplayItem item,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Foto Bukti • Kamar ${item.roomNumber}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.title} (${item.tenantName})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: const Color(0xFF64748B),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: item.photoAsset != null
                      ? Image.asset(
                          item.photoAsset!,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: const Color(0xFFF1F5F9),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_outlined,
                                size: 42,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Foto bukti keluhan belum tersedia',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final complaintsAsync = ref.watch(ownerComplaintsStreamProvider);
    final firestoreItems =
        complaintsAsync.asData?.value ?? const <ComplaintModel>[];

    final bool usingSample = firestoreItems.isEmpty;
    final List<_ComplaintDisplayItem> allItems = usingSample
        ? _sampleComplaints
        : _mapFirestoreComplaints(firestoreItems);

    final pendingItems =
        allItems.where((c) => c.status != ComplaintStatuses.selesai).toList();
    final resolvedItems =
        allItems.where((c) => c.status == ComplaintStatuses.selesai).toList();

    final pendingCount = pendingItems.length;
    final resolvedDisplayCount = usingSample
        ? resolvedItems.length + _historicalResolvedOffset
        : resolvedItems.length;

    final visibleItems = _selectedSegment == 0 ? pendingItems : resolvedItems;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header Atas (Seragam dengan Beranda, Kamar & Tagihan)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: _buildHeader(context),
            ),

            // 2. Konten Scrollable
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(ownerComplaintsStreamProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    // Kartu Ringkasan Pusat Keluhan
                    _buildSummaryCard(
                      pendingCount: pendingCount,
                      resolvedCount: resolvedDisplayCount,
                    ),
                    const SizedBox(height: 14),

                    // Segmented Tabs: Perlu Tindakan & Selesai
                    _buildSegmentTabs(
                      pendingCount: pendingCount,
                      resolvedCount: resolvedDisplayCount,
                    ),
                    const SizedBox(height: 14),

                    // Daftar Kartu Keluhan
                    if (visibleItems.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 38,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _selectedSegment == 0
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.inbox_outlined,
                              size: 42,
                              color: _selectedSegment == 0
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _selectedSegment == 0
                                  ? 'Semua keluhan sudah tertangani!'
                                  : 'Belum ada keluhan selesai',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _selectedSegment == 0
                                  ? 'Tidak ada tiket keluhan yang perlu tindakan saat ini.'
                                  : 'Tiket keluhan yang sudah Anda selesaikan akan muncul di sini.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...visibleItems.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildComplaintCard(context, item),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ownerName = widget.owner?.name ?? 'Pemilik';
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: widget.onOpenKosSwitcher,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.kosName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Pemilik',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      const Text(
                        'Keluhan Pemilik',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: widget.onOpenNotifications,
          tooltip: 'Notifikasi',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 23,
                color: Color(0xFF475569),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDC2626),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          offset: const Offset(0, 44),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (val) {
            if (val == 'edit_profile') {
              widget.onEditProfile?.call();
            } else if (val == 'logout') {
              ref.read(authControllerProvider.notifier).signOut();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ownerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  if ((widget.owner?.email ?? '').isNotEmpty)
                    Text(
                      widget.owner!.email,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            if (widget.onEditProfile != null)
              const PopupMenuItem(
                value: 'edit_profile',
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, size: 18, color: AppColors.danger),
                  SizedBox(width: 8),
                  Text(
                    'Keluar / Ganti Akun',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
          child: CircleAvatar(
            radius: 17,
            backgroundColor: const Color(0xFFDBEAFE),
            child: Text(
              ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'P',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF1D4ED8),
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required int pendingCount,
    required int resolvedCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF1D4ED8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Icon(
                    Icons.support_agent_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pusat Keluhan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Kelola & selesaikan tiket hunian',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: pendingCount > 0
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: pendingCount > 0
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF0F766E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      pendingCount > 0
                          ? '$pendingCount Butuh Penugasan'
                          : 'Semua Aman',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: pendingCount > 0
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9).withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$pendingCount',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFDC2626),
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Mendesak',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9).withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$resolvedCount',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F766E),
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Selesai',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentTabs({
    required int pendingCount,
    required int resolvedCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildSegmentButton(
            label: 'Perlu Tindakan',
            count: pendingCount,
            isSelected: _selectedSegment == 0,
            onTap: () => setState(() => _selectedSegment = 0),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSegmentButton(
            label: 'Selesai',
            count: resolvedCount,
            isSelected: _selectedSegment == 1,
            onTap: () => setState(() => _selectedSegment = 1),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentButton({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1D4ED8) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(14),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF1D4ED8).withValues(alpha: 0.24),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.22)
                    : const Color(0xFFDBEAFE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : const Color(0xFF1D4ED8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
                                    child: item.photoAsset != null
                                        ? Image.asset(
                                            item.photoAsset!,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            width: 44,
                                            height: 44,
                                            color: const Color(0xFFE2E8F0),
                                            child: const Icon(
                                              Icons.image_outlined,
                                              size: 20,
                                              color: Color(0xFF64748B),
                                            ),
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
      rawComplaint: rawComplaint,
    );
  }
}
