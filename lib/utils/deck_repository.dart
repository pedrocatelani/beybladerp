import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/deck.dart';

class DeckRepository {
  DeckRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _decks(String tournamentId) =>
      _db.collection('tournaments').doc(tournamentId).collection('decks');

  Future<Deck?> get(String tournamentId, String playerId) async {
    final snapshot = await _decks(tournamentId).doc(playerId).get();
    return snapshot.exists ? Deck.fromDoc(snapshot) : null;
  }

  Stream<Map<String, Deck>> watchAll(String tournamentId) => _decks(
    tournamentId,
  ).snapshots().map(
    (snapshot) => {for (final doc in snapshot.docs) doc.id: Deck.fromDoc(doc)},
  );

  Future<void> save(
    String tournamentId,
    String playerId,
    List<Bey> beys,
    String updatedBy,
  ) => _decks(tournamentId).doc(playerId).set({
    'beys': Deck.beysToList(beys),
    'updated_by': updatedBy,
    'updated_at': FieldValue.serverTimestamp(),
  });
}
