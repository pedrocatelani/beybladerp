import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/match_score.dart';
import 'deck.dart';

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
    this.player1Id = '',
    this.player2Id = '',
    this.deckCheck,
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
  final String player1Id;
  final String player2Id;
  final ReportDeckCheck? deckCheck;

  Set<String> get flaggedPlayerIds => {
    if (deckCheck?.p1.flagged == true) player1Id,
    if (deckCheck?.p2.flagged == true) player2Id,
  };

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
      player1Id: ((data['player1'] as Map?)?['player_id'] as String?) ?? '',
      player2Id: ((data['player2'] as Map?)?['player_id'] as String?) ?? '',
      deckCheck: ReportDeckCheck.fromMap(data['deck_check'] as Map?),
    );
  }
}

class PlayerDeckCheck {
  const PlayerDeckCheck({required this.flagged, required this.deck});

  final bool flagged;
  final List<Bey> deck;

  factory PlayerDeckCheck.fromMap(Map<dynamic, dynamic>? map) =>
      PlayerDeckCheck(
        flagged: map?['flagged'] == true,
        deck: Deck.beysFromList(map?['deck'] as List?),
      );

  Map<String, dynamic> toMap() => {
    'flagged': flagged,
    'deck': Deck.beysToList(deck),
  };
}

class ReportDeckCheck {
  const ReportDeckCheck({required this.p1, required this.p2});

  final PlayerDeckCheck p1;
  final PlayerDeckCheck p2;

  bool get anyFlagged => p1.flagged || p2.flagged;

  static ReportDeckCheck? fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return null;
    return ReportDeckCheck(
      p1: PlayerDeckCheck.fromMap(map['p1'] as Map?),
      p2: PlayerDeckCheck.fromMap(map['p2'] as Map?),
    );
  }

  Map<String, dynamic> toMap() => {'p1': p1.toMap(), 'p2': p2.toMap()};
}
