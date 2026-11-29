import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_statuses.dart';

const Object _unset = Object();

/// Model data pengguna aplikasi KosKu (`pemilik` atau `penghuni`).
class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.roomId,
    this.roomNumber,
  });

  final String uid;
  final String name;
  final String email;
  final String? phone;
  final String role; // 'pemilik' atau 'penghuni'
  final String? roomId;
  final String? roomNumber;

  bool get isPemilik => role == UserRoles.pemilik;
  bool get isPenghuni => role == UserRoles.penghuni;
  bool get hasRoom => roomId != null && roomId!.trim().isNotEmpty;

  factory UserModel.fromMap(Map<String, dynamic> map, {String? uid}) {
    final rawPhone = map['phone']?.toString().trim();
    final rawRoomId = map['roomId']?.toString().trim();
    final rawRoomNumber = map['roomNumber']?.toString().trim();
    final rawRole = map['role']?.toString().trim();

    return UserModel(
      uid: (uid ?? map['uid']?.toString() ?? '').trim(),
      name: (map['name']?.toString() ?? 'Pengguna KosKu').trim(),
      email: (map['email']?.toString() ?? '').trim(),
      phone: (rawPhone == null || rawPhone.isEmpty) ? null : rawPhone,
      role: UserRoles.values.contains(rawRole)
          ? rawRole!
          : UserRoles.penghuni,
      roomId: (rawRoomId == null || rawRoomId.isEmpty) ? null : rawRoomId,
      roomNumber:
          (rawRoomNumber == null || rawRoomNumber.isEmpty) ? null : rawRoomNumber,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(data, uid: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'roomId': roomId,
      'roomNumber': roomNumber,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    Object? phone = _unset,
    String? role,
    Object? roomId = _unset,
    Object? roomNumber = _unset,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: identical(phone, _unset) ? this.phone : phone as String?,
      role: role ?? this.role,
      roomId: identical(roomId, _unset) ? this.roomId : roomId as String?,
      roomNumber: identical(roomNumber, _unset)
          ? this.roomNumber
          : roomNumber as String?,
    );
  }
}
