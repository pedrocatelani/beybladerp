enum Finish {
  xtreme('xtreme', 'Xtreme', 3),
  over('over', 'Over', 2),
  burst('burst', 'Burst', 2),
  spin('spin', 'Spin', 1);

  const Finish(this.key, this.label, this.points);

  final String key;
  final String label;
  final int points;

  static Finish? fromKey(String? key) {
    for (final finish in values) {
      if (finish.key == key) return finish;
    }
    return null;
  }
}

class MatchEvent {
  const MatchEvent(this.player, this.finish);

  final int player;
  final Finish finish;
}

class SetScore {
  const SetScore(this.p1, this.p2);

  final int p1;
  final int p2;

  int get winner => p1 > p2 ? 1 : 2;

  Map<String, int> toMap() => {'p1': p1, 'p2': p2};
}

class ScoredEvent {
  const ScoredEvent({
    required this.event,
    required this.set,
    required this.p1,
    required this.p2,
  });

  final MatchEvent event;
  final int set;
  final int p1;
  final int p2;

  Map<String, Object> toMap() => {
    'set': set,
    'player': event.player,
    'finish': event.finish.key,
    'points': event.finish.points,
  };
}

class MatchState {
  const MatchState._({
    required this.events,
    required this.sets,
    required this.currentSet,
    required this.p1,
    required this.p2,
    required this.setsWonP1,
    required this.setsWonP2,
    required this.winner,
  });

  static const pointsToWinSet = 4;
  static const setsToWinMatch = 2;

  final List<ScoredEvent> events;
  final List<SetScore> sets;
  final int currentSet;
  final int p1;
  final int p2;
  final int setsWonP1;
  final int setsWonP2;
  final int? winner;

  bool get isFinished => winner != null;

  List<ScoredEvent> eventsOfSet(int set) =>
      events.where((e) => e.set == set).toList();

  factory MatchState.fromEvents(List<MatchEvent> input) {
    var p1 = 0;
    var p2 = 0;
    var won1 = 0;
    var won2 = 0;
    var set = 1;
    int? winner;
    final sets = <SetScore>[];
    final scored = <ScoredEvent>[];

    for (final event in input) {
      if (winner != null) break;
      if (event.player == 1) {
        p1 += event.finish.points;
      } else {
        p2 += event.finish.points;
      }
      scored.add(ScoredEvent(event: event, set: set, p1: p1, p2: p2));

      if (p1 >= pointsToWinSet || p2 >= pointsToWinSet) {
        sets.add(SetScore(p1, p2));
        if (event.player == 1) {
          won1++;
        } else {
          won2++;
        }
        if (won1 == setsToWinMatch) {
          winner = 1;
        } else if (won2 == setsToWinMatch) {
          winner = 2;
        } else {
          set++;
          p1 = 0;
          p2 = 0;
        }
      }
    }

    return MatchState._(
      events: scored,
      sets: sets,
      currentSet: set,
      p1: p1,
      p2: p2,
      setsWonP1: won1,
      setsWonP2: won2,
      winner: winner,
    );
  }
}
