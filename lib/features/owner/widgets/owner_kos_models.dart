part of '../owner_home_screen.dart';

/// Konfigurasi tipe kamar & harga pada sebuah properti kos.
class KosRoomTypeConfig {
  const KosRoomTypeConfig({
    required this.name,
    required this.count,
    required this.price,
    this.roomNumbers = '',
  });

  final String name;
  final int count;
  final int price;
  final String roomNumbers;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'name': name,
        'count': count,
        'price': price,
        'roomNumbers': roomNumbers,
      };

  factory KosRoomTypeConfig.fromMap(Map<String, dynamic> map) {
    return KosRoomTypeConfig(
      name: (map['name']?.toString() ?? 'Standard').trim(),
      count: (map['count'] is num) ? (map['count'] as num).toInt() : 0,
      price: (map['price'] is num) ? (map['price'] as num).toInt() : 0,
      roomNumbers: (map['roomNumbers']?.toString() ?? '').trim(),
    );
  }
}

/// Model representasi data properti kos pemilik.
class KosPropertyItem {
  const KosPropertyItem({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.totalRooms,
    required this.occupiedRooms,
    required this.monthlyRevenueText,
    required this.status,
    required this.statusColorType,
    this.isVerified = true,
    this.bannerColor = const Color(0xFF2563EB),
    this.imageAsset,
    this.roomTypes = const [],
  });

  final String id;
  final String name;
  final String type; // 'Putra', 'Khusus Putri', 'Campur'
  final String address;
  final int totalRooms;
  final int occupiedRooms;
  final String monthlyRevenueText;
  final String status; // 'Aktif Digunakan', '100% Penuh'
  final String statusColorType; // 'active', 'full'
  final bool isVerified;
  final Color bannerColor;
  final String? imageAsset;
  final List<KosRoomTypeConfig> roomTypes;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type,
        'address': address,
        'totalRooms': totalRooms,
        'occupiedRooms': occupiedRooms,
        'monthlyRevenueText': monthlyRevenueText,
        'status': status,
        'statusColorType': statusColorType,
        'isVerified': isVerified,
        'bannerColor': bannerColor.toARGB32(),
        'imageAsset': imageAsset,
        'roomTypes': roomTypes.map((r) => r.toMap()).toList(),
      };

  factory KosPropertyItem.fromMap(Map<String, dynamic> map) {
    final rawTypes = map['roomTypes'];
    final parsedTypes = rawTypes is List
        ? rawTypes
            .whereType<Map>()
            .map((e) => KosRoomTypeConfig.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <KosRoomTypeConfig>[];
    final rawColor = map['bannerColor'];
    return KosPropertyItem(
      id: (map['id']?.toString() ?? 'kos-1').trim(),
      name: (map['name']?.toString() ?? 'Kos Saya').trim(),
      type: (map['type']?.toString() ?? 'Campur').trim(),
      address: (map['address']?.toString() ?? '-').trim(),
      totalRooms:
          (map['totalRooms'] is num) ? (map['totalRooms'] as num).toInt() : 0,
      occupiedRooms: (map['occupiedRooms'] is num)
          ? (map['occupiedRooms'] as num).toInt()
          : 0,
      monthlyRevenueText:
          (map['monthlyRevenueText']?.toString() ?? 'Rp 0').trim(),
      status: (map['status']?.toString() ?? 'Aktif Digunakan').trim(),
      statusColorType: (map['statusColorType']?.toString() ?? 'active').trim(),
      isVerified: map['isVerified'] is bool ? map['isVerified'] as bool : true,
      bannerColor:
          rawColor is int ? Color(rawColor) : const Color(0xFF2563EB),
      imageAsset: (map['imageAsset']?.toString().startsWith('data:image/') ?? false)
          ? map['imageAsset']?.toString()
          : null,
      roomTypes: parsedTypes,
    );
  }
}


class _OwnerNotificationItem {
  const _OwnerNotificationItem({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.badgeLabel,
    required this.isUrgent,
    required this.targetTab,
  });

  final String type; // 'pembayaran' atau 'keluhan'
  final String title;
  final String subtitle;
  final String timeLabel;
  final String badgeLabel;
  final bool isUrgent;
  final int targetTab;
}

class _QrRoomOption {
  const _QrRoomOption({
    required this.roomNumber,
    required this.floorLabel,
    required this.specLabel,
    required this.monthlyPrice,
    required this.inviteCode,
  });

  final String roomNumber;
  final String floorLabel;
  final String specLabel;
  final int monthlyPrice;
  final String inviteCode;
}

class _RoomDisplayItem {
  const _RoomDisplayItem({
    required this.roomNumber,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final String roomNumber;
  final String title;
  final String subtitle;
  final String status;
}

/// Custom painter untuk menggambar QR code undangan kamar asli yang dapat dipindai
class _MockQrCodePainter extends CustomPainter {
  _MockQrCodePainter({required this.data})
      : _qr = zxing.Encoder.encode(
          data,
          zxing.ErrorCorrectionLevel.h,
        );

  final String data;
  final zxing.QRCode _qr;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = _qr.matrix;
    if (matrix == null) return;

    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final cols = matrix.width;
    final rows = matrix.height;
    if (cols <= 0 || rows <= 0) return;

    const quietZone = 1;
    final totalCols = cols + quietZone * 2;
    final totalRows = rows + quietZone * 2;
    final cellW = size.width / totalCols;
    final cellH = size.height / totalRows;

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (matrix.get(x, y) == 1) {
          canvas.drawRect(
            Rect.fromLTWH(
              (x + quietZone) * cellW,
              (y + quietZone) * cellH,
              cellW + 0.35,
              cellH + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MockQrCodePainter oldDelegate) =>
      oldDelegate.data != data;
}
