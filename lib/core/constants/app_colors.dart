import 'package:flutter/material.dart';

import 'app_statuses.dart';

abstract final class AppColors {

  static const Color primary = Color(0xFF0F766E);
  static const Color secondary = Color(0xFF334155);

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);

  static const Color success = Color(0xFF15803D);
  static const Color successContainer = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFB45309);
  static const Color warningContainer = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFB91C1C);

  static const Color info = Color(0xFF0369A1);
  static const Color infoContainer = Color(0xFFE0F2FE);

  static const Color neutral = Color(0xFF475569);
  static const Color neutralContainer = Color(0xFFF1F5F9);

  static Color complaintStatusColor(String status) {
    switch (status) {
      case ComplaintStatuses.menunggu:
        return warning;
      case ComplaintStatuses.diproses:
        return info;
      case ComplaintStatuses.selesai:
        return success;
      default:
        return neutral;
    }
  }

  static Color complaintStatusBackground(String status) {
    switch (status) {
      case ComplaintStatuses.menunggu:
        return warningContainer;
      case ComplaintStatuses.diproses:
        return infoContainer;
      case ComplaintStatuses.selesai:
        return successContainer;
      default:
        return neutralContainer;
    }
  }
}
