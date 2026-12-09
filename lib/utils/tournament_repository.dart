import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/player.dart';
import '../models/tournament.dart';

class TournamentRepository {
  TournamentRepository({FirebaseFirestore? firestore})
    : _tournaments = (firestore ?? FirebaseFirestore.instance).collection(
        'tournaments',
      );

  final CollectionReference<Map<String, dynamic>> _tournaments;

  Stream<List<Tournament>> watchAll() => _tournaments
      .orderBy('date')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Tournament.fromDoc).toList());

  Stream<Tournament?> watch(String id) => _tournaments
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? Tournament.fromDoc(doc) : null);

  Future<String> create({
    required String name,
    required DateTime date,
    required String location,
    required String lbbUrl,
    required int? swissRounds,
    required bool deckCheck,
    required String createdBy,
  }) async {
    final doc = await _tournaments.add({
      'name': name,
      'date': Timestamp.fromDate(date),
      'location': location,
      'lbb_url': lbbUrl,
      if (swissRounds != null) 'swiss_rounds': swissRounds,
      'deck_check': deckCheck,
      'player_count': 0,
      'status': 'open',
      'created_by': createdBy,
      'created_at': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> update(
    String id, {
    required String name,
    required DateTime date,
    required String location,
    required String lbbUrl,
    required int? swissRounds,
    required bool deckCheck,
  }) => _tournaments.doc(id).update({
    'name': name,
    'date': Timestamp.fromDate(date),
    'location': location,
    'lbb_url': lbbUrl,
    'swiss_rounds': swissRounds ?? FieldValue.delete(),
    'deck_check': deckCheck,
  });

  Future<void> delete(String id) async {
    const batchLimit = 450;
    final tournament = _tournaments.doc(id);
    final reports = await tournament.collection('reports').get();
    final players = await tournament.collection('players').get();
    final decks = await tournament.collection('decks').get();
    final refs = [
      ...reports.docs.map((doc) => doc.reference),
      ...decks.docs.map((doc) => doc.reference),
      ...players.docs.map((doc) => doc.reference),
    ];
    for (var i = 0; i < refs.length; i += batchLimit) {
      final batch = FirebaseFirestore.instance.batch();
      for (final ref in refs.skip(i).take(batchLimit)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
    await tournament.delete();
  }

  Future<void> close(String id, String adminEmail) =>
      _tournaments.doc(id).update({
        'status': 'closed',
        'closed_at': FieldValue.serverTimestamp(),
        'closed_by': adminEmail,
      });

  Future<void> reopen(String id) => _tournaments.doc(id).update({
    'status': 'open',
    'closed_at': null,
    'closed_by': null,
  });

  Stream<List<Player>> watchPlayers(String tournamentId) => _tournaments
      .doc(tournamentId)
      .collection('players')
      .snapshots()
      .map((snapshot) {
        final players =
            snapshot.docs.map(Player.fromDoc).toList()..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
        return players;
      });

  Future<String> addPlayer(
    String tournamentId, {
    required String name,
    required String userEmail,
    required String addedBy,
  }) async {
    final tournament = _tournaments.doc(tournamentId);
    final player = tournament.collection('players').doc();
    final batch =
        FirebaseFirestore.instance.batch()
          ..set(player, {
            'name': name,
            'user_email': userEmail,
            'added_by': addedBy,
            'added_at': FieldValue.serverTimestamp(),
          })
          ..update(tournament, {'player_count': FieldValue.increment(1)});
    await batch.commit();
    return player.id;
  }

  Future<void> removePlayer(String tournamentId, String playerId) {
    final tournament = _tournaments.doc(tournamentId);
    final batch =
        FirebaseFirestore.instance.batch()
          ..delete(tournament.collection('players').doc(playerId))
          ..delete(tournament.collection('decks').doc(playerId))
          ..update(tournament, {'player_count': FieldValue.increment(-1)});
    return batch.commit();
  }
}
