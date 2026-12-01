import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';

const Object _unset = Object();

class BillModel {
  const BillModel({
    required this.id,
    required this.roomId,
    required this.roomNumber,
    required this.tenantUid,
    this.tenantName,
    required this.month,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.paymentNote,
    this.billTitle,
    this.proofUrl,
    this.paidAt,
    this.isExtraBill = false,
  });

  final String id;
  final String roomId;
  final String roomNumber;
  final String tenantUid;
  final String? tenantName;
  final String month;
  final int amount;
  final DateTime dueDate;
  final String status;
  final String? paymentNote;
  final String? billTitle;
  final String? proofUrl;
  final DateTime? paidAt;
  final bool isExtraBill;

  bool get isAdditionalCharge {
    if (isExtraBill) return true;
    final title = billTitle?.trim() ?? '';
    if (title.isNotEmpty && !title.startsWith('Sewa bulanan otomatis')) {
      return true;
    }
    final note = paymentNote?.trim() ?? '';
    if (status == BillStatuses.belumBayar &&
        note.isNotEmpty &&
        !note.startsWith('Sewa bulanan otomatis')) {
      return true;
    }
    return false;
  }

  String get displayExtraTitle {
    final title = billTitle?.trim() ?? '';
    if (title.isNotEmpty && !title.startsWith('Sewa bulanan otomatis')) {
      return title;
    }
    final note = paymentNote?.trim() ?? '';
    if (status == BillStatuses.belumBayar && note.isNotEmpty) {
      return note;
    }
    return 'Tagihan';
  }

  String get displayBillTitle {
    final title = billTitle?.trim() ?? '';
    if (title.isNotEmpty && !title.startsWith('Sewa bulanan otomatis')) {
      return title;
    }
    final note = paymentNote?.trim() ?? '';
    if (status == BillStatuses.belumBayar &&
        note.isNotEmpty &&
        !note.startsWith('Sewa bulanan otomatis')) {
      return note;
    }
    if (isAdditionalCharge) {
      return 'Tagihan Tambahan';
    }
    return 'Sewa Bulanan';
  }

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

  factory BillModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawTenantName = map['tenantName']?.toString().trim();
    final rawPaymentNote = map['paymentNote']?.toString().trim();
    final rawBillTitle = map['billTitle']?.toString().trim();
    final rawProofUrl = map['proofUrl']?.toString().trim();
    final rawStatus = map['status']?.toString().trim();
    final rawAmount = map['amount'];

    int parsedAmount = 0;
    if (rawAmount is int) {
      parsedAmount = rawAmount;
    } else if (rawAmount is num) {
      parsedAmount = rawAmount.toInt();
    } else if (rawAmount != null) {
      parsedAmount = int.tryParse(rawAmount.toString()) ?? 0;
    }

    return BillModel(
      id: (id ?? map['id']?.toString() ?? '').trim(),
      roomId: (map['roomId']?.toString() ?? '').trim(),
      roomNumber: (map['roomNumber']?.toString() ?? '-').trim(),
      tenantUid: (map['tenantUid']?.toString() ?? '').trim(),
      tenantName: (rawTenantName == null || rawTenantName.isEmpty)
          ? null
          : rawTenantName,
      month: (map['month']?.toString() ?? '').trim(),
      amount: parsedAmount,
      dueDate: _parseDateTime(map['dueDate']),
      status: BillStatuses.values.contains(rawStatus)
          ? rawStatus!
          : BillStatuses.belumBayar,
      paymentNote: (rawPaymentNote == null || rawPaymentNote.isEmpty)
          ? null
          : rawPaymentNote,
      billTitle: (rawBillTitle == null || rawBillTitle.isEmpty)
          ? null
          : rawBillTitle,
      proofUrl:
          (rawProofUrl == null || rawProofUrl.isEmpty) ? null : rawProofUrl,
      paidAt: _parseNullableDateTime(map['paidAt']),
      isExtraBill: map['isExtraBill'] == true,
    );
  }

  factory BillModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return BillModel.fromMap(data, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'roomId': roomId,
      'roomNumber': roomNumber,
      'tenantUid': tenantUid,
      'tenantName': tenantName,
      'month': month,
      'amount': amount,
      'dueDate': Timestamp.fromDate(dueDate),
      'status': status,
      'paymentNote': paymentNote,
      'billTitle': billTitle,
      'proofUrl': proofUrl,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      'isExtraBill': isExtraBill,
    };
  }

  BillModel copyWith({
    String? id,
    String? roomId,
    String? roomNumber,
    String? tenantUid,
    Object? tenantName = _unset,
    String? month,
    int? amount,
    DateTime? dueDate,
    String? status,
    Object? paymentNote = _unset,
    Object? billTitle = _unset,
    Object? proofUrl = _unset,
    Object? paidAt = _unset,
    bool? isExtraBill,
  }) {
    return BillModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      roomNumber: roomNumber ?? this.roomNumber,
      tenantUid: tenantUid ?? this.tenantUid,
      tenantName: identical(tenantName, _unset)
          ? this.tenantName
          : tenantName as String?,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      paymentNote: identical(paymentNote, _unset)
          ? this.paymentNote
          : paymentNote as String?,
      billTitle: identical(billTitle, _unset)
          ? this.billTitle
          : billTitle as String?,
      proofUrl:
          identical(proofUrl, _unset) ? this.proofUrl : proofUrl as String?,
      paidAt: identical(paidAt, _unset) ? this.paidAt : paidAt as DateTime?,
      isExtraBill: isExtraBill ?? this.isExtraBill,
    );
  }
}
