import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/match_score.dart';

class Report {
  const Report({
    required this.id,
    required this.round,
    required this.player1,
    required this.player2,
    required this.judgeName,
    required this.isPosted,
    required this.postedBy,
    required this.postedAt,
    required this.createdAt,
    required this.state,
  });

  final String id;
  final int round;
  final String player1;
  final String player2;
  final String judgeName;
  final bool isPosted;
  final String? postedBy;
  final DateTime? postedAt;
  final DateTime? createdAt;
  final MatchState state;

  String get summary =>
      '$player1 ${state.setsWonP1}–${state.setsWonP2} $player2';

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final events = <MatchEvent>[];
    for (final raw in (data['events'] as List? ?? const [])) {
      final map = raw as Map;
      final finish = Finish.fromKey(map['finish'] as String?);
      if (finish != null) events.add(MatchEvent(map['player'] as int, finish));
    }
    return Report(
      id: doc.id,
      round: (data['round'] as num?)?.toInt() ?? 0,
      player1: ((data['player1'] as Map?)?['name'] as String?) ?? '',
      player2: ((data['player2'] as Map?)?['name'] as String?) ?? '',
      judgeName: (data['judge_name'] as String?) ?? '',
      isPosted: data['status'] == 'posted',
      postedBy: data['posted_by'] as String?,
      postedAt: (data['posted_at'] as Timestamp?)?.toDate(),
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      state: MatchState.fromEvents(events),
    );
  }
}
