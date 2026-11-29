/// Nama koleksi resmi pada Cloud Firestore aplikasi KosKu.
/// Digunakan lintas branch agar penamaan koleksi selalu konsisten.
abstract final class FirestoreCollections {
  static const String users = 'users';
  static const String rooms = 'rooms';
  static const String bills = 'bills';
  static const String complaints = 'complaints';
  static const String announcements = 'announcements';
}
