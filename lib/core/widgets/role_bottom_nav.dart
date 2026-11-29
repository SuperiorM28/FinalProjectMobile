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
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Beranda',
            ),
            const NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined),
              selectedIcon: Icon(Icons.meeting_room),
              label: 'Kamar',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.receipt_long_outlined),
                pendingBillsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.receipt_long),
                pendingBillsCount,
              ),
              label: 'Tagihan',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.report_problem_outlined),
                activeComplaintsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.report_problem),
                activeComplaintsCount,
              ),
              label: 'Keluhan',
            ),
          ]
        : <NavigationDestination>[
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.receipt_long_outlined),
                pendingBillsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.receipt_long),
                pendingBillsCount,
              ),
              label: 'Tagihan',
            ),
            NavigationDestination(
              icon: _withBadge(
                const Icon(Icons.build_circle_outlined),
                activeComplaintsCount,
              ),
              selectedIcon: _withBadge(
                const Icon(Icons.build_circle),
                activeComplaintsCount,
              ),
              label: 'Keluhan',
            ),
          ];

    final safeIndex = currentIndex.clamp(0, destinations.length - 1);

    return NavigationBar(
      selectedIndex: safeIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: destinations,
    );
  }
}
