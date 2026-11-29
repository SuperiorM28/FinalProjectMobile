import 'package:flutter/material.dart';

import 'app_statuses.dart';

/// Palet warna terpusat aplikasi KosKu (Material 3).
/// Memastikan warna status kamar, tagihan, dan keluhan konsisten di seluruh layar.
abstract final class AppColors {
  // Warna identitas utama (Teal Modern - bersih, terpercaya, nyaman dilihat)
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFFCCFBF1);
  static const Color primaryDark = Color(0xFF115E59);

  static const Color secondary = Color(0xFF334155);
  static const Color accent = Color(0xFF0284C7);

  // Permukaan & latar belakang
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  // Teks
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Warna semantik & status konsisten
  static const Color success = Color(0xFF15803D);
  static const Color successContainer = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFB45309);
  static const Color warningContainer = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerContainer = Color(0xFFFEE2E2);

  static const Color info = Color(0xFF0369A1);
  static const Color infoContainer = Color(0xFFE0F2FE);

  static const Color neutral = Color(0xFF475569);
  static const Color neutralContainer = Color(0xFFF1F5F9);

  /// Warna status kamar (`kosong`, `terisi`, `perbaikan`).
  static Color roomStatusColor(String status) {
    switch (status) {
      case RoomStatuses.kosong:
        return info;
      case RoomStatuses.terisi:
        return success;
      case RoomStatuses.perbaikan:
        return warning;
      default:
        return neutral;
    }
  }

  static Color roomStatusBackground(String status) {
    switch (status) {
      case RoomStatuses.kosong:
        return infoContainer;
      case RoomStatuses.terisi:
        return successContainer;
      case RoomStatuses.perbaikan:
        return warningContainer;
      default:
        return neutralContainer;
    }
  }

  /// Warna status tagihan (`belum_bayar`, `menunggu_verifikasi`, `lunas`).
  static Color billStatusColor(String status) {
    switch (status) {
      case BillStatuses.belumBayar:
        return danger;
      case BillStatuses.menungguVerifikasi:
        return warning;
      case BillStatuses.lunas:
        return success;
      default:
        return neutral;
    }
  }

  static Color billStatusBackground(String status) {
    switch (status) {
      case BillStatuses.belumBayar:
        return dangerContainer;
      case BillStatuses.menungguVerifikasi:
        return warningContainer;
      case BillStatuses.lunas:
        return successContainer;
      default:
        return neutralContainer;
    }
  }

  /// Warna status keluhan (`menunggu`, `diproses`, `selesai`).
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

  /// Warna tingkat urgensi keluhan (`rendah`, `sedang`, `tinggi`, `darurat`).
  static Color urgencyColor(String urgency) {
    switch (urgency) {
      case ComplaintUrgencies.rendah:
        return neutral;
      case ComplaintUrgencies.sedang:
        return info;
      case ComplaintUrgencies.tinggi:
        return warning;
      case ComplaintUrgencies.darurat:
        return danger;
      default:
        return neutral;
    }
  }
}
