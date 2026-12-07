import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  const AppUser({
    required this.email,
    required this.name,
    required this.photo,
    required this.createdAt,
    required this.isAdmin,
  });

  final String email;
  final String name;
  final String photo;
  final DateTime? createdAt;
  final bool isAdmin;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      email: doc.id,
      name: (data['name'] as String?) ?? '',
      photo: (data['user_image'] as String?) ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      isAdmin: data['is_admin'] == true,
    );
  }
}
