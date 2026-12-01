import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';

const Object _unset = Object();

/// Model data laporan keluhan fasilitas pada koleksi `complaints`.
class ComplaintModel {
  const ComplaintModel({
    required this.id,
    required this.roomId,
    required this.roomNumber,
    required this.tenantUid,
    this.tenantName,
    required this.category,
    required this.title,
    required this.description,
    required this.urgency,
    required this.status,
    this.photoUrl,
    required this.createdAt,
    this.resolvedAt,
  });

  final String id;
  final String roomId;
  final String roomNumber;
  final String tenantUid;
  final String? tenantName;
  final String category;
  final String title;
  final String description;
  final String urgency; // 'rendah', 'sedang', 'tinggi', atau 'darurat'
  final String status; // 'menunggu', 'diproses', atau 'selesai'
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  static DateTime _parseDateTime(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  factory ComplaintModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawTenantName = map['tenantName']?.toString().trim();
    final rawUrgency = map['urgency']?.toString().trim();
    final rawStatus = map['status']?.toString().trim();
    final rawPhotoUrl = map['photoUrl']?.toString().trim();

    return ComplaintModel(
      id: (id ?? map['id']?.toString() ?? '').trim(),
      roomId: (map['roomId']?.toString() ?? '').trim(),
      roomNumber: (map['roomNumber']?.toString() ?? '-').trim(),
      tenantUid: (map['tenantUid']?.toString() ?? '').trim(),
      tenantName: (rawTenantName == null || rawTenantName.isEmpty)
          ? null
          : rawTenantName,
      category: (map['category']?.toString() ?? 'Umum').trim(),
      title: (map['title']?.toString() ?? '').trim(),
      description: (map['description']?.toString() ?? '').trim(),
      urgency: ComplaintUrgencies.values.contains(rawUrgency)
          ? rawUrgency!
          : ComplaintUrgencies.sedang,
      status: ComplaintStatuses.values.contains(rawStatus)
          ? rawStatus!
          : ComplaintStatuses.menunggu,
      photoUrl:
          (rawPhotoUrl == null || rawPhotoUrl.isEmpty) ? null : rawPhotoUrl,
      createdAt: _parseDateTime(map['createdAt']),
      resolvedAt: _parseNullableDateTime(map['resolvedAt']),
    );
  }

  factory ComplaintModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ComplaintModel.fromMap(data, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'tenantUid': tenantUid,
      'tenantName': tenantName,
      'category': category,
      'title': title,
      'description': description,
      'urgency': urgency,
      'status': status,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  ComplaintModel copyWith({
    String? id,
    String? roomId,
    String? roomNumber,
    String? tenantUid,
    Object? tenantName = _unset,
    String? category,
    String? title,
    String? description,
    String? urgency,
    String? status,
    Object? photoUrl = _unset,
    DateTime? createdAt,
    Object? resolvedAt = _unset,
  }) {
    return ComplaintModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      roomNumber: roomNumber ?? this.roomNumber,
      tenantUid: tenantUid ?? this.tenantUid,
      tenantName: identical(tenantName, _unset)
          ? this.tenantName
          : tenantName as String?,
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      photoUrl:
          identical(photoUrl, _unset) ? this.photoUrl : photoUrl as String?,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: identical(resolvedAt, _unset)
          ? this.resolvedAt
          : resolvedAt as DateTime?,
    );
  }
}
