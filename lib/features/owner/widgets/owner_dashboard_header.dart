part of '../owner_home_screen.dart';

extension _OwnerDashboardHeader on _OwnerDashboardTab {

  Widget _buildTopHeader(BuildContext context, WidgetRef ref) {
    return Row(
      children: [

        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.domain_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 10),

        Expanded(
          child: InkWell(
            onTap: () => openSelectKosSheet(context),
            borderRadius: BorderRadius.circular(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        currentProperty.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${allProperties.length} Kos',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.swap_horiz_rounded,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      'Ganti Kos',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        IconButton(
          onPressed: () => openNotificationsSheet(context, ref),
          tooltip: 'Notifikasi',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: Color(0xFF475569),
              ),
              if (ref.watch(ownerHasUnreadNotificationProvider))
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

        OwnerProfileMenuButton(
          owner: owner,
          onEditProfile: () => showOwnerEditProfileDialog(context, ref, owner),
        ),
      ],
    );
  }

  void openNotificationsSheet(BuildContext context, WidgetRef ref) {
    final sig = ref.read(ownerNotificationSignatureProvider);
    ref.read(ownerSeenNotificationProvider.notifier).markSeen(sig);
    final allRooms = ref.read(roomsStreamProvider).asData?.value ?? const [];
    final kosRoomIds = allRooms
        .where((r) => r.kosId == currentProperty.id)
        .map((r) => r.id)
        .toSet();
    final bills = (ref.read(ownerBillsStreamProvider).asData?.value ?? const [])
        .where((b) => kosRoomIds.contains(b.roomId))
        .toList();
    final complaints =
        (ref.read(ownerComplaintsStreamProvider).asData?.value ?? const [])
            .where((c) => kosRoomIds.contains(c.roomId))
            .toList();

    final dismissedIds = ref.read(ownerDismissedNotificationsProvider);
    final List<_OwnerNotificationItem> items = [];

    final pendingBills = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .toList();
    for (final b in pendingBills) {
      final notifId = 'b:${b.id}';
      if (dismissedIds.contains(notifId)) continue;
      items.add(
        _OwnerNotificationItem(
          id: notifId,
          type: 'pembayaran',
          title: 'Pembayaran Masuk • Kamar ${b.roomNumber}',
          subtitle:
              '${b.tenantName ?? 'Penghuni'} mengirim bukti bayar ${CurrencyFormatter.formatRupiah(b.amount)} (${b.displayBillTitle}).',
          timeLabel: 'Baru saja',
          badgeLabel: 'Perlu Verifikasi',
          isUrgent: false,
          targetTab: 2,
        ),
      );
    }

    final activeComplaints =
        complaints.where((c) => c.status != ComplaintStatuses.selesai).toList();
    for (final c in activeComplaints) {
      final notifId = 'c:${c.id}';
      if (dismissedIds.contains(notifId)) continue;
      final isDarurat = c.urgency == ComplaintUrgencies.darurat ||
          c.urgency == ComplaintUrgencies.tinggi;
      items.add(
        _OwnerNotificationItem(
          id: notifId,
          type: 'keluhan',
          title: 'Keluhan • Kamar ${c.roomNumber} (${c.tenantName ?? 'Penghuni'})',
          subtitle: '${c.title} — ${c.description}',
          timeLabel: 'Aktif',
          badgeLabel: isDarurat ? 'Darurat' : 'Keluhan',
          isUrgent: isDarurat,
          targetTab: 3,
        ),
      );
    }

    String selectedFilter = 'semua';

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifikasi',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (sheetContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (stateContext, setSheetState) {
            final filtered = selectedFilter == 'semua'
                ? items
                : items.where((i) => i.type == selectedFilter).toList();

            return Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.72,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                          child: Row(
                            children: [
                              const Text(
                                'Notifikasi',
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
                                  '${items.length} Baru',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (items.isNotEmpty)
                                TextButton.icon(
                                  onPressed: () {
                                    ref
                                        .read(
                                          ownerDismissedNotificationsProvider
                                              .notifier,
                                        )
                                        .dismissAll(items.map((e) => e.id));
                                    setSheetState(() => items.clear());
                                  },
                                  icon: const Icon(
                                    Icons.delete_sweep_outlined,
                                    size: 16,
                                    color: Color(0xFFDC2626),
                                  ),
                                  label: const Text(
                                    'Hapus Semua',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 20),
                                color: const Color(0xFF64748B),
                                onPressed: () => Navigator.pop(sheetContext),
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
                          child: Row(
                            children: [
                              ('semua', 'Semua'),
                              ('pembayaran', 'Pembayaran'),
                              ('keluhan', 'Keluhan'),
                            ].map((entry) {
                              final key = entry.$1;
                              final label = entry.$2;
                              final isSel = selectedFilter == key;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () =>
                                      setSheetState(() => selectedFilter = key),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSel
                                          ? const Color(0xFF1D4ED8)
                                          : const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSel
                                            ? Colors.white
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const Divider(height: 1, color: Color(0xFFE2E8F0)),

                        Flexible(
                          child: filtered.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Text(
                                    'Belum ada notifikasi pada kategori ini.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final notif = filtered[index];
                                    final isPayment =
                                        notif.type == 'pembayaran';

                                    return InkWell(
                                      onTap: () {
                                        Navigator.pop(sheetContext);
                                        onNavigateTab(notif.targetTab);
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: notif.isUrgent
                                                ? const Color(0xFFFECACA)
                                                : const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: isPayment
                                                    ? const Color(0xFFEFF6FF)
                                                    : (notif.isUrgent
                                                        ? const Color(
                                                            0xFFFEE2E2)
                                                        : const Color(
                                                            0xFFFFF7ED)),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                isPayment
                                                    ? Icons.payments_outlined
                                                    : Icons
                                                        .report_problem_outlined,
                                                size: 20,
                                                color: isPayment
                                                    ? const Color(0xFF2563EB)
                                                    : (notif.isUrgent
                                                        ? const Color(
                                                            0xFFDC2626)
                                                        : const Color(
                                                            0xFFEA580C)),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          notif.title,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Color(
                                                                0xFF1E293B),
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 7,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: isPayment
                                                              ? const Color(
                                                                  0xFFDBEAFE)
                                                              : (notif.isUrgent
                                                                  ? const Color(
                                                                      0xFFDC2626)
                                                                  : const Color(
                                                                      0xFFFFEDD5)),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        child: Text(
                                                          notif.badgeLabel,
                                                          style: TextStyle(
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: isPayment
                                                                ? const Color(
                                                                    0xFF1D4ED8)
                                                                : (notif.isUrgent
                                                                    ? Colors
                                                                        .white
                                                                    : const Color(
                                                                        0xFFEA580C)),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      InkWell(
                                                        onTap: () {
                                                          ref
                                                              .read(
                                                                ownerDismissedNotificationsProvider
                                                                    .notifier,
                                                              )
                                                              .dismiss(notif.id);
                                                          setSheetState(() {
                                                            items.removeWhere(
                                                              (e) =>
                                                                  e.id ==
                                                                  notif.id,
                                                            );
                                                          });
                                                        },
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                          6,
                                                        ),
                                                        child: const Padding(
                                                          padding:
                                                              EdgeInsets.all(2),
                                                          child: Icon(
                                                            Icons
                                                                .delete_outline_rounded,
                                                            size: 16,
                                                            color: Color(
                                                              0xFFDC2626,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    notif.subtitle,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF64748B),
                                                      height: 1.35,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        notif.timeLabel,
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color:
                                                              Color(0xFF94A3B8),
                                                        ),
                                                      ),
                                                      Text(
                                                        isPayment
                                                            ? 'Lihat Tagihan >'
                                                            : 'Lihat Keluhan >',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF2563EB),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),

                        Container(
                          margin: const EdgeInsets.only(top: 4, bottom: 10),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }
}
