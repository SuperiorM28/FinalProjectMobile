import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';

const Object _unset = Object();

/// Model data kamar kos pada koleksi `rooms`.
class RoomModel {
  const RoomModel({
    required this.id,
    this.kosId,
    this.kosName,
    required this.roomNumber,
    required this.roomType,
    this.floor,
    required this.monthlyPrice,
    required this.status,
    this.tenantUid,
    this.tenantName,
    this.inviteCode,
    this.joinedAt,
  });

  final String id;
  final String? kosId;
  final String? kosName;
  final String roomNumber;
  final String roomType; // contoh: 'Standard', 'Deluxe'
  final String? floor;
  final int monthlyPrice;
  final String status; // 'kosong', 'terisi', atau 'perbaikan'
  final String? tenantUid;
  final String? tenantName;
  final String? inviteCode;
  final DateTime? joinedAt;

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  bool get isAvailable => status == RoomStatuses.kosong;
  bool get isOccupied => status == RoomStatuses.terisi;

  factory RoomModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawKosId = map['kosId']?.toString().trim();
    final rawKosName = map['kosName']?.toString().trim();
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
      kosId: (rawKosId == null || rawKosId.isEmpty) ? null : rawKosId,
      kosName: (rawKosName == null || rawKosName.isEmpty) ? null : rawKosName,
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
      joinedAt: _parseNullableDateTime(map['joinedAt']),
    );
  }

  factory RoomModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return RoomModel.fromMap(data, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'kosId': kosId,
      'kosName': kosName,
      'roomNumber': roomNumber,
      'roomType': roomType,
      'floor': floor,
      'monthlyPrice': monthlyPrice,
      'status': status,
      'tenantUid': tenantUid,
      'tenantName': tenantName,
      'inviteCode': inviteCode,
      'joinedAt': joinedAt != null ? Timestamp.fromDate(joinedAt!) : null,
    };
  }

  RoomModel copyWith({
    String? id,
    Object? kosId = _unset,
    Object? kosName = _unset,
    String? roomNumber,
    String? roomType,
    Object? floor = _unset,
    int? monthlyPrice,
    String? status,
    Object? tenantUid = _unset,
    Object? tenantName = _unset,
    Object? inviteCode = _unset,
    Object? joinedAt = _unset,
  }) {
    return RoomModel(
      id: id ?? this.id,
      kosId: identical(kosId, _unset) ? this.kosId : kosId as String?,
      kosName: identical(kosName, _unset) ? this.kosName : kosName as String?,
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
      joinedAt:
          identical(joinedAt, _unset) ? this.joinedAt : joinedAt as DateTime?,
    );
  }
}
