part of '../owner_home_screen.dart';

extension _OwnerDashboardRoomSections on _OwnerDashboardTab {
  // 6. Status Kamar Terkini
  Widget _buildRecentRoomStatusSection(
    BuildContext context, {
    required List<RoomModel> rooms,
    required int occupiedCount,
    required int emptyCount,
    required int maintenanceCount,
  }) {
    // Siapkan daftar display (hanya dari data kamar nyata di Firestore)
    final displayRooms = <_RoomDisplayItem>[];
    for (final r in rooms.take(4)) {
      displayRooms.add(
        _RoomDisplayItem(
          roomNumber: r.roomNumber,
          title: r.isOccupied
              ? (r.tenantName ?? 'Terisi')
              : 'Siap Dihuni',
          subtitle: 'Tipe ${r.roomType}',
          status: r.status,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Status Kamar Terkini',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            InkWell(
              onTap: () => onNavigateTab(1),
              borderRadius: BorderRadius.circular(4),
              child: const Row(
                children: [
                  Text(
                    'Lihat Semua',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...displayRooms.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildRoomStatusCard(item),
          ),
        ),
      ],
    );
  }

  Widget _buildRoomStatusCard(_RoomDisplayItem item) {
    Color badgeBg;
    Color badgeText;
    String label;

    switch (item.status) {
      case RoomStatuses.terisi:
        badgeBg = const Color(0xFFDBEAFE);
        badgeText = const Color(0xFF1D4ED8);
        label = 'Terisi';
        break;
      case RoomStatuses.kosong:
        badgeBg = const Color(0xFFE0F2FE);
        badgeText = const Color(0xFF0369A1);
        label = 'Kosong';
        break;
      case RoomStatuses.perbaikan:
      default:
        badgeBg = const Color(0xFFEDE9FE);
        badgeText = const Color(0xFF6D28D9);
        label = 'Perbaikan';
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          // Box Nomor Kamar Biru Muda
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              item.roomNumber,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563EB),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Detail Penghuni / Kamar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Badge Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: badgeText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // POPUP 1: PROPERTI KOS SAYA (Gambar 1)
  // -------------------------------------------------------------
  void openSelectKosSheet(BuildContext parentContext) {
    showModalBottomSheet<void>(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetStateContext, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.88,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (draggableContext, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header Popup
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
                    child: Row(
                      children: [
                        const Text(
                          'Properti Kos Saya',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${allProperties.length} Kos Aktif',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          color: const Color(0xFF64748B),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                  ),

                  // Subtitle
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Kelola operasional dan beralih dashboard antar kos Anda dengan satu ketukan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Daftar Properti Kos
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: allProperties.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final property = allProperties[index];
                        final isActive = property.id == currentProperty.id;

                        return _buildPropertyItemCard(
                          sheetContext,
                          parentContext: parentContext,
                          property: property,
                          isActive: isActive,
                          onEdit: () async {
                            final updated =
                                await showModalBottomSheet<KosPropertyItem>(
                              context: sheetContext,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (editSheetContext) {
                                return _RegisterKosFormSheet(
                                  initialProperty: property,
                                  onSaved: (kos) =>
                                      Navigator.pop(editSheetContext, kos),
                                );
                              },
                            );
                            if (updated != null) {
                              onKosUpdated(updated);
                              setSheetState(() {});
                              if (parentContext.mounted) {
                                ScaffoldMessenger.of(parentContext)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Perubahan ${updated.name} berhasil disimpan.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          onDelete: () async {
                            final confirmed = await showDialog<bool>(
                              context: sheetContext,
                              builder: (confirmContext) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  'Hapus Properti Kos?',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                content: Text(
                                  'Apakah Anda yakin ingin menghapus "${property.name}" dari daftar properti Anda?',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmContext, false),
                                    child: const Text('Batal'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmContext, true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC2626),
                                    ),
                                    child: const Text('Hapus'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              onKosDeleted(property);
                              setSheetState(() {});
                              if (parentContext.mounted) {
                                ScaffoldMessenger.of(parentContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${property.name} berhasil dihapus.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
                  ),

                  // Tombol + Daftarkan Kos Baru & Footer Bantuan
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _showRegisterNewKosSheet(parentContext);
                          },
                          icon: const Icon(
                            Icons.domain_add_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text(
                            '+ Daftarkan Kos Baru',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D4ED8),
                            minimumSize: const Size(double.infinity, 46),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
              },
            );
          },
        );
      },
    );
  }

}
