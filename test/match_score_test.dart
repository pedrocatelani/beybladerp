import 'package:beybladerp/utils/match_score.dart';
import 'package:flutter_test/flutter_test.dart';

MatchEvent e(int player, Finish finish) => MatchEvent(player, finish);

void main() {
  test('placar inicial', () {
    final state = MatchState.fromEvents([]);
    expect(state.currentSet, 1);
    expect(state.p1, 0);
    expect(state.p2, 0);
    expect(state.isFinished, isFalse);
    expect(state.winner, isNull);
  });

  test('pontos de cada finish', () {
    final state = MatchState.fromEvents([
      e(1, Finish.spin),
      e(2, Finish.burst),
      e(1, Finish.over),
    ]);
    expect(state.p1, 3);
    expect(state.p2, 2);
    expect(state.events.last.p1, 3);
  });

  test('vitoria por 2 a 0', () {
    final state = MatchState.fromEvents([
      e(1, Finish.xtreme),
      e(1, Finish.spin),
      e(2, Finish.over),
      e(1, Finish.xtreme),
      e(1, Finish.over),
    ]);
    expect(state.isFinished, isTrue);
    expect(state.winner, 1);
    expect(state.setsWonP1, 2);
    expect(state.setsWonP2, 0);
    expect(state.sets.length, 2);
    expect(state.sets[0].p1, 4);
  });

  test('vitoria por 2 a 1', () {
    final state = MatchState.fromEvents([
      e(1, Finish.xtreme),
      e(1, Finish.spin),
      e(2, Finish.xtreme),
      e(2, Finish.spin),
      e(1, Finish.over),
      e(2, Finish.xtreme),
      e(1, Finish.xtreme),
      e(1, Finish.spin),
    ]);
    expect(state.isFinished, isTrue);
    expect(state.winner, 1);
    expect(state.setsWonP1, 2);
    expect(state.setsWonP2, 1);
    expect(state.sets.length, 3);
  });

  test('placar do set pode passar de 4', () {
    final state = MatchState.fromEvents([
      e(1, Finish.xtreme),
      e(2, Finish.over),
      e(1, Finish.xtreme),
    ]);
    expect(state.sets.single.p1, 6);
    expect(state.sets.single.p2, 2);
    expect(state.currentSet, 2);
    expect(state.p1, 0);
    expect(state.setsWonP1, 1);
  });

  test('desfazer o ponto que fechou o set', () {
    final events = [e(1, Finish.xtreme), e(1, Finish.spin)];
    expect(MatchState.fromEvents(events).currentSet, 2);
    final undone = MatchState.fromEvents(events.sublist(0, 1));
    expect(undone.currentSet, 1);
    expect(undone.p1, 3);
    expect(undone.setsWonP1, 0);
  });

  test('desfazer o ponto que fechou o match', () {
    final events = [
      e(2, Finish.xtreme),
      e(2, Finish.spin),
      e(2, Finish.xtreme),
      e(2, Finish.spin),
    ];
    final finished = MatchState.fromEvents(events);
    expect(finished.isFinished, isTrue);
    expect(finished.winner, 2);

    final undone = MatchState.fromEvents(events.sublist(0, 3));
    expect(undone.isFinished, isFalse);
    expect(undone.currentSet, 2);
    expect(undone.p2, 3);
    expect(undone.setsWonP2, 1);
  });

  test('eventos depois do fim sao ignorados', () {
    final state = MatchState.fromEvents([
      e(1, Finish.xtreme),
      e(1, Finish.spin),
      e(1, Finish.xtreme),
      e(1, Finish.spin),
      e(2, Finish.xtreme),
    ]);
    expect(state.events.length, 4);
    expect(state.winner, 1);
    expect(state.setsWonP2, 0);
  });
}
