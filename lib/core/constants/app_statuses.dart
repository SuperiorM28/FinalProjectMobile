library;

abstract final class UserRoles {
  static const String pemilik = 'pemilik';
  static const String penghuni = 'penghuni';

  static const List<String> values = <String>[pemilik, penghuni];

  static String label(String role) {
    switch (role) {
      case pemilik:
        return 'Pemilik Kos';
      case penghuni:
        return 'Penghuni';
      default:
        return 'Pengguna';
    }
  }
}

abstract final class RoomStatuses {
  static const String kosong = 'kosong';
  static const String terisi = 'terisi';
  static const String perbaikan = 'perbaikan';

  static const List<String> values = <String>[kosong, terisi, perbaikan];

  static String label(String status) {
    switch (status) {
      case kosong:
        return 'Kosong';
      case terisi:
        return 'Terisi';
      case perbaikan:
        return 'Perbaikan';
      default:
        return status;
    }
  }
}

abstract final class BillStatuses {
  static const String belumBayar = 'belum_bayar';
  static const String menungguVerifikasi = 'menunggu_verifikasi';
  static const String lunas = 'lunas';

  static const List<String> values = <String>[
    belumBayar,
    menungguVerifikasi,
    lunas,
  ];

  static String label(String status) {
    switch (status) {
      case belumBayar:
        return 'Belum Bayar';
      case menungguVerifikasi:
        return 'Menunggu Verifikasi';
      case lunas:
        return 'Lunas';
      default:
        return status;
    }
  }
}

abstract final class ComplaintStatuses {
  static const String menunggu = 'menunggu';
  static const String diproses = 'diproses';
  static const String selesai = 'selesai';

  static const List<String> values = <String>[menunggu, diproses, selesai];

  static String label(String status) {
    switch (status) {
      case menunggu:
        return 'Menunggu';
      case diproses:
        return 'Diproses';
      case selesai:
        return 'Selesai';
      default:
        return status;
    }
  }
}

abstract final class ComplaintUrgencies {
  static const String rendah = 'rendah';
  static const String sedang = 'sedang';
  static const String tinggi = 'tinggi';
  static const String darurat = 'darurat';

  static const List<String> values = <String>[rendah, sedang, tinggi, darurat];

  static String label(String urgency) {
    switch (urgency) {
      case rendah:
        return 'Rendah';
      case sedang:
        return 'Sedang';
      case tinggi:
        return 'Tinggi';
      case darurat:
        return 'Darurat';
      default:
        return urgency;
    }
  }
}
