import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';

const Object _unset = Object();

/// Model data kamar kos pada koleksi `rooms`.
class RoomModel {
  const RoomModel({
    required this.id,
    required this.roomNumber,
    required this.roomType,
    this.floor,
    required this.monthlyPrice,
    required this.status,
    this.tenantUid,
    this.tenantName,
    this.inviteCode,
  });

  final String id;
  final String roomNumber;
  final String roomType; // contoh: 'Standard', 'Deluxe'
  final String? floor;
  final int monthlyPrice;
  final String status; // 'kosong', 'terisi', atau 'perbaikan'
  final String? tenantUid;
  final String? tenantName;
  final String? inviteCode;

  bool get isAvailable => status == RoomStatuses.kosong;
  bool get isOccupied => status == RoomStatuses.terisi;

  factory RoomModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawFloor = map['floor']?.toString().trim();
    final rawTenantUid = map['tenantUid']?.toString().trim();
    final rawTenantName = map['tenantName']?.toString().trim();
    final rawInviteCode = map['inviteCode']?.toString().trim();
    final rawStatus = map['status']?.toString().trim();
    final rawPrice = map['monthlyPrice'];

    int parsedPrice = 0;
    if (rawPrice is int) {
      parsedPrice = rawPrice;
    } else if (rawPrice is num) {
      parsedPrice = rawPrice.toInt();
    } else if (rawPrice != null) {
      parsedPrice = int.tryParse(rawPrice.toString()) ?? 0;
    }

    return RoomModel(
      id: (id ?? map['id']?.toString() ?? '').trim(),
      roomNumber: (map['roomNumber']?.toString() ?? '-').trim(),
      roomType: (map['roomType']?.toString() ?? 'Standard').trim(),
      floor: (rawFloor == null || rawFloor.isEmpty) ? null : rawFloor,
      monthlyPrice: parsedPrice,
      status: RoomStatuses.values.contains(rawStatus)
          ? rawStatus!
          : RoomStatuses.kosong,
      tenantUid:
          (rawTenantUid == null || rawTenantUid.isEmpty) ? null : rawTenantUid,
      tenantName: (rawTenantName == null || rawTenantName.isEmpty)
          ? null
          : rawTenantName,
      inviteCode: (rawInviteCode == null || rawInviteCode.isEmpty)
          ? null
          : rawInviteCode,
    );
  }

  factory RoomModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return RoomModel.fromMap(data, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'roomNumber': roomNumber,
      'roomType': roomType,
      'floor': floor,
      'monthlyPrice': monthlyPrice,
      'status': status,
      'tenantUid': tenantUid,
      'tenantName': tenantName,
      'inviteCode': inviteCode,
    };
  }

  RoomModel copyWith({
    String? id,
    String? roomNumber,
    String? roomType,
    Object? floor = _unset,
    int? monthlyPrice,
    String? status,
    Object? tenantUid = _unset,
    Object? tenantName = _unset,
    Object? inviteCode = _unset,
  }) {
    return RoomModel(
      id: id ?? this.id,
      roomNumber: roomNumber ?? this.roomNumber,
      roomType: roomType ?? this.roomType,
      floor: identical(floor, _unset) ? this.floor : floor as String?,
      monthlyPrice: monthlyPrice ?? this.monthlyPrice,
      status: status ?? this.status,
      tenantUid:
          identical(tenantUid, _unset) ? this.tenantUid : tenantUid as String?,
      tenantName: identical(tenantName, _unset)
          ? this.tenantName
          : tenantName as String?,
      inviteCode: identical(inviteCode, _unset)
          ? this.inviteCode
          : inviteCode as String?,
    );
  }
}
