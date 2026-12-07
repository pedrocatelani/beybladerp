import 'package:cloud_firestore/cloud_firestore.dart';

class Player {
  const Player({required this.id, required this.name, required this.userEmail});

  final String id;
  final String name;
  final String userEmail;

  bool get hasAccount => userEmail.isNotEmpty;

  factory Player.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Player(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      userEmail: (data['user_email'] as String?) ?? '',
    );
  }
}
