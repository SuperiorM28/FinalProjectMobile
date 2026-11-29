import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data pengumuman kos pada koleksi `announcements`.
class AnnouncementModel {
  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String category;
  final DateTime createdAt;

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return DateTime.now();
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AnnouncementModel(
      id: (id ?? map['id']?.toString() ?? '').trim(),
      title: (map['title']?.toString() ?? '').trim(),
      message: (map['message']?.toString() ?? '').trim(),
      category: (map['category']?.toString() ?? 'Informasi').trim(),
      createdAt: _parseDateTime(map['createdAt']),
    );
  }

  factory AnnouncementModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AnnouncementModel.fromMap(data, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'message': message,
      'category': category,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  AnnouncementModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    DateTime? createdAt,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
