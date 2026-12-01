part of '../resident_info_dialog.dart';

Future<void> showResidentAnnouncementsSheet(
  BuildContext context,
  List<AnnouncementModel> announcements, {
  String title = 'Papan Pengumuman Kos',
  String emptyMessage = 'Belum ada pengumuman dari pemilik kos.',
  IconData headerIcon = Icons.campaign_rounded,
  Future<void> Function(AnnouncementModel item)? onDeleteItem,
  Future<void> Function(List<AnnouncementModel> items)? onDeleteAll,
}) {
  final currentItems = List<AnnouncementModel>.from(announcements);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (sheetContext, animation, secondaryAnimation) {
      final maxHeight = MediaQuery.of(sheetContext).size.height * 0.72;

      return StatefulBuilder(
        builder: (stateContext, setSheetState) {
          return Align(
            alignment: Alignment.topCenter,
            child: Material(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              elevation: 8,
              child: SafeArea(
                bottom: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 520,
                    maxHeight: maxHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: ResidentPalette.amberBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: ResidentPalette.amberBorder,
                                ),
                              ),
                              child: Icon(
                                headerIcon,
                                color: ResidentPalette.amberIcon,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (onDeleteAll != null && currentItems.isNotEmpty)
                              TextButton.icon(
                                onPressed: () async {
                                  final toDelete =
                                      List<AnnouncementModel>.from(
                                    currentItems,
                                  );
                                  setSheetState(() => currentItems.clear());
                                  await onDeleteAll(toDelete);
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
                              onPressed: () => Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                      Flexible(
                        child: currentItems.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 32,
                                ),
                                child: Text(
                                  emptyMessage,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding:
                                    const EdgeInsets.fromLTRB(20, 14, 20, 14),
                                itemCount: currentItems.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, index) {
                                  final item = currentItems[index];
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    ResidentPalette.amberBadge,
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
                                                color:
                                                    ResidentPalette.amberBody,
                                              ),
                                            ),
                                            if (onDeleteItem != null) ...[
                                              const SizedBox(width: 6),
                                              InkWell(
                                                onTap: () async {
                                                  setSheetState(() {
                                                    currentItems.removeWhere(
                                                      (e) => e.id == item.id,
                                                    );
                                                  });
                                                  await onDeleteItem(item);
                                                },
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(2),
                                                  child: Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    size: 17,
                                                    color: Color(0xFFDC2626),
                                                  ),
                                                ),
                                              ),
                                            ],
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
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 10),
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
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
