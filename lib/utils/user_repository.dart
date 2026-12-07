import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _users = (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _users;

  Future<bool> exists(String email) async =>
      (await _users.doc(email).get()).exists;

  Future<AppUser?> get(String email) async {
    final doc = await _users.doc(email).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  Stream<AppUser?> watch(String email) => _users
      .doc(email)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);

  Future<void> create(String email, String name, String photo) =>
      _users.doc(email).set({
        'user': email,
        'name': name,
        'user_image': photo,
        'created_at': FieldValue.serverTimestamp(),
      });

  Future<void> updateName(String email, String name) =>
      _users.doc(email).update({'name': name});

  Future<void> updatePhoto(String email, String photo) =>
      _users.doc(email).update({'user_image': photo});

  Future<List<AppUser>> search(String text) async {
    final query = text.trim();
    if (query.isEmpty) return [];
    final found = <String, AppUser>{};

    if (query.contains('@')) {
      final user = await get(query.toLowerCase());
      if (user != null) found[user.email] = user;
    }

    final variants = {
      query,
      query.toLowerCase(),
      query[0].toUpperCase() + query.substring(1).toLowerCase(),
    };
    for (final prefix in variants) {
      final snapshot =
          await _users
              .orderBy('name')
              .startAt([prefix])
              .endAt(['$prefix'])
              .limit(20)
              .get();
      for (final doc in snapshot.docs) {
        found[doc.id] = AppUser.fromDoc(doc);
      }
    }

    final result =
        found.values.toList()..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    return result.take(20).toList();
  }
}
