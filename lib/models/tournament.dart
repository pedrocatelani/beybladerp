import 'package:cloud_firestore/cloud_firestore.dart';

enum TournamentPhase { today, upcoming, overdue, closed }

class Tournament {
  const Tournament({
    required this.id,
    required this.name,
    required this.date,
    required this.location,
    required this.lbbUrl,
    required this.swissRounds,
    required this.playerCount,
    required this.isOpen,
    this.deckCheck = false,
  });

  final String id;
  final String name;
  final DateTime date;
  final String location;
  final String lbbUrl;
  final int? swissRounds;
  final int playerCount;
  final bool isOpen;
  final bool deckCheck;

  factory Tournament.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Tournament(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      location: (data['location'] as String?) ?? '',
      lbbUrl: (data['lbb_url'] as String?) ?? '',
      swissRounds: (data['swiss_rounds'] as num?)?.toInt(),
      playerCount: (data['player_count'] as num?)?.toInt() ?? 0,
      isOpen: data['status'] != 'closed',
      deckCheck: data['deck_check'] == true,
    );
  }

  TournamentPhase phase([DateTime? now]) {
    if (!isOpen) return TournamentPhase.closed;
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return TournamentPhase.today;
    return day.isAfter(today)
        ? TournamentPhase.upcoming
        : TournamentPhase.overdue;
  }
}
