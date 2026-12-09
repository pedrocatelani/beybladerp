import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/player.dart';
import '../models/report.dart';
import 'match_score.dart';

class ReportRepository {
  ReportRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _reports(String tournamentId) =>
      _db.collection('tournaments').doc(tournamentId).collection('reports');

  Stream<List<Report>> watch(String tournamentId, {String? status}) {
    Query<Map<String, dynamic>> query = _reports(tournamentId);
    if (status != null) query = query.where('status', isEqualTo: status);
    return query
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Report.fromDoc).toList());
  }

  Stream<int> watchNewCount(String tournamentId) => _reports(tournamentId)
      .where('status', isEqualTo: 'new')
      .snapshots()
      .map((snapshot) => snapshot.size);

  Stream<Report?> watchOne(String tournamentId, String reportId) =>
      _reports(tournamentId)
          .doc(reportId)
          .snapshots()
          .map((doc) => doc.exists ? Report.fromDoc(doc) : null);

  Future<void> create({
    required String tournamentId,
    required int round,
    required Player player1,
    required Player player2,
    required String judgeEmail,
    required String judgeName,
    required MatchState state,
    ReportDeckCheck? deckCheck,
  }) => _reports(tournamentId).add({
    'round': round,
    'player1': {'player_id': player1.id, 'name': player1.name},
    'player2': {'player_id': player2.id, 'name': player2.name},
    'judge_email': judgeEmail,
    'judge_name': judgeName,
    'events': state.events.map((e) => e.toMap()).toList(),
    'sets': state.sets.map((s) => s.toMap()).toList(),
    'sets_won': {'p1': state.setsWonP1, 'p2': state.setsWonP2},
    'winner': state.winner,
    'status': 'new',
    if (deckCheck != null) 'deck_check': deckCheck.toMap(),
    'created_at': FieldValue.serverTimestamp(),
  });

  Future<void> markPosted(
    String tournamentId,
    String reportId,
    String adminEmail,
  ) => _reports(tournamentId).doc(reportId).update({
    'status': 'posted',
    'posted_by': adminEmail,
    'posted_at': FieldValue.serverTimestamp(),
  });

  Future<void> unmarkPosted(String tournamentId, String reportId) =>
      _reports(tournamentId).doc(reportId).update({
        'status': 'new',
        'posted_by': null,
        'posted_at': null,
      });
}
