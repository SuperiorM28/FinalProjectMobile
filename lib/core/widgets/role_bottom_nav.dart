import 'package:flutter/material.dart';

import '../constants/app_statuses.dart';

/// Navigasi bawah Material 3 (`NavigationBar`) yang menyesuaikan tab berdasarkan peran:
/// - `pemilik`: Beranda, Kamar, Tagihan, Keluhan
/// - `penghuni`: Beranda, Tagihan, Keluhan
class RoleBottomNav extends StatelessWidget {
  const RoleBottomNav({
    super.key,
    required this.role,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.pendingBillsCount = 0,
    this.activeComplaintsCount = 0,
  });

  final String role;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final int pendingBillsCount;
  final int activeComplaintsCount;

  bool get _isOwner => role == UserRoles.pemilik;

  Widget _withBadge(Widget icon, int count) {
    if (count <= 0) return icon;
    return Badge.count(
      count: count,
      child: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _isOwner
        ? <NavigationDestination>[
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            const NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined),
              selectedIcon: Icon(Icons.meeting_room_rounded),
              label: 'Kamar',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.receipt_long_outlined),
                pendingBillsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.receipt_long_rounded),
                pendingBillsCount,
              ),
              label: 'Tagihan',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.support_agent_outlined),
                activeComplaintsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.support_agent_rounded),
                activeComplaintsCount,
              ),
              label: 'Keluhan',
            ),
          ]
        : <NavigationDestination>[
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.receipt_long_outlined),
                pendingBillsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.receipt_long_rounded),
                pendingBillsCount,
              ),
              label: 'Tagihan',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.support_agent_outlined),
                activeComplaintsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.support_agent_rounded),
                activeComplaintsCount,
              ),
              label: 'Keluhan',
            ),
          ];

    final safeIndex = currentIndex.clamp(0, destinations.length - 1);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.black.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: destinations,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFDBEAFE),
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
