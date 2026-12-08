import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/match_score.dart';
import '../utils/route_args.dart';
import 'lrb_button.dart';

class MatchTopBar extends StatelessWidget {
  const MatchTopBar({
    super.key,
    required this.round,
    required this.set,
    required this.onClose,
  });

  final int round;
  final int set;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: LrbColors.dark,
      padding: EdgeInsets.fromLTRB(6, top, 12, 0),
      height: 60 + top,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Sair da partida',
            onPressed: onClose,
            icon: const Icon(Icons.close, color: LrbColors.white),
          ),
          Expanded(
            child: Text(
              'RODADA $round · SET $set',
              textAlign: TextAlign.center,
              style: LrbText.label(
                color: LrbColors.white,
                size: 12,
              ).copyWith(letterSpacing: 2.2),
            ),
          ),
          SizedBox(
            width: 76,
            child: Text(
              'MD3 · 4 pts',
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.end,
              style: LrbText.body(11, color: LrbColors.mutedOnDark),
            ),
          ),
        ],
      ),
    );
  }
}

class ScoreBoard extends StatelessWidget {
  const ScoreBoard({
    super.key,
    required this.name1,
    required this.name2,
    required this.state,
  });

  final String name1;
  final String name2;
  final MatchState state;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _Side(
          name: name1,
          score: state.p1,
          setsWon: state.setsWonP1,
          background: LrbColors.petrol,
        ),
      ),
      Expanded(
        child: _Side(
          name: name2,
          score: state.p2,
          setsWon: state.setsWonP2,
          background: LrbColors.dark,
        ),
      ),
    ],
  );
}

class _Side extends StatelessWidget {
  const _Side({
    required this.name,
    required this.score,
    required this.setsWon,
    required this.background,
  });

  final String name;
  final int score;
  final int setsWon;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    color: background,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    child: Column(
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LrbText.title(
            22,
            color: LrbColors.white,
            weight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        Text('$score', style: LrbText.title(104, color: LrbColors.white)),
        const SizedBox(height: 4),
        Semantics(
          label: 'Sets vencidos: $setsWon',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < MatchState.setsToWinMatch; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < setsWon ? LrbColors.gold : Colors.transparent,
                    border: Border.all(color: LrbColors.gold, width: 2),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class FinishButtons extends StatelessWidget {
  const FinishButtons({
    super.key,
    required this.enabled,
    required this.name1,
    required this.name2,
    required this.onFinish,
  });

  final bool enabled;
  final String name1;
  final String name2;
  final void Function(int player, Finish finish) onFinish;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _FinishColumn(
            player: 1,
            name: name1,
            color: LrbColors.petrol,
            enabled: enabled,
            onFinish: onFinish,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _FinishColumn(
            player: 2,
            name: name2,
            color: LrbColors.dark,
            enabled: enabled,
            onFinish: onFinish,
          ),
        ),
      ],
    ),
  );
}

class _FinishColumn extends StatelessWidget {
  const _FinishColumn({
    required this.player,
    required this.name,
    required this.color,
    required this.enabled,
    required this.onFinish,
  });

  final int player;
  final String name;
  final Color color;
  final bool enabled;
  final void Function(int player, Finish finish) onFinish;

  @override
  Widget build(BuildContext context) {
    final reversed = player == 2;
    return Column(
      children: [
        for (final finish in Finish.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              button: true,
              label: '${finish.label} para $name',
              child: Opacity(
                opacity: enabled ? 1 : 0.4,
                child: Material(
                  color: LrbColors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: enabled ? () => onFinish(player, finish) : null,
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: color, width: 2),
                      ),
                      child: Row(
                        textDirection:
                            reversed ? TextDirection.rtl : TextDirection.ltr,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            finish.label,
                            style: LrbText.title(24, color: color, height: 1.1),
                          ),
                          Container(
                            constraints: const BoxConstraints(minWidth: 36),
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '+${finish.points}',
                              style: LrbText.body(
                                14,
                                color: LrbColors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class RecentFinishes extends StatelessWidget {
  const RecentFinishes({
    super.key,
    required this.state,
    required this.name1,
    required this.name2,
  });

  final MatchState state;
  final String name1;
  final String name2;

  @override
  Widget build(BuildContext context) {
    final history = state.events.reversed.toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FINISHES DA PARTIDA',
            style: LrbText.label().copyWith(letterSpacing: 1.8),
          ),
          const SizedBox(height: 8),
          Container(
            height: 132,
            decoration: BoxDecoration(
              color: LrbColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LrbColors.border),
            ),
            child:
                history.isEmpty
                    ? Center(
                      child: Text(
                        'Nenhum ponto ainda.',
                        style: LrbText.body(13, color: LrbColors.muted),
                      ),
                    )
                    : Scrollbar(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        itemCount: history.length,
                        itemExtent: 30,
                        itemBuilder:
                            (context, index) => _HistoryRow(
                              scored: history[index],
                              name:
                                  history[index].event.player == 1
                                      ? name1
                                      : name2,
                            ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.scored, required this.name});

  final ScoredEvent scored;
  final String name;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 30,
        child: Text(
          'S${scored.set}',
          style: LrbText.body(13, color: LrbColors.muted),
        ),
      ),
      Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scored.event.player == 1 ? LrbColors.petrol : LrbColors.dark,
        ),
      ),
      Expanded(
        child: Text(
          '$name · ${scored.event.finish.label} +${scored.event.finish.points}',
          overflow: TextOverflow.ellipsis,
          style: LrbText.body(13, weight: FontWeight.w600),
        ),
      ),
      Text(
        '${scored.p1}–${scored.p2}',
        style: LrbText.body(
          13,
          color: LrbColors.petrol,
          weight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class SetWinnerDialog extends StatelessWidget {
  const SetWinnerDialog({
    super.key,
    required this.winnerName,
    required this.set,
    required this.score,
  });

  final String winnerName;
  final int set;
  final SetScore score;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: const Text('Confirmar vencedor?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            winnerName,
            style: LrbText.title(
              32,
              color: LrbColors.petrol,
              weight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Set $set · ${score.p1}–${score.p2}',
            style: LrbText.body(14, color: LrbColors.muted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Corrigir'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: LrbColors.petrol),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
}

class MatchSummarySheet extends StatelessWidget {
  const MatchSummarySheet({super.key, required this.args, required this.state});

  final MatchArgs args;
  final MatchState state;

  @override
  Widget build(BuildContext context) {
    final winnerName =
        state.winner == 1 ? args.player1.name : args.player2.name;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FIM DE PARTIDA', style: LrbText.call(14, spacing: 0.3)),
            const SizedBox(height: 4),
            Text('vitória de $winnerName', style: LrbText.title(40, height: 1)),
            const SizedBox(height: 10),
            Text(
              '${args.player1.name} ${state.setsWonP1}–${state.setsWonP2} ${args.player2.name}',
              style: LrbText.title(
                26,
                color: LrbColors.text,
                weight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, set) in state.sets.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: LrbColors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: LrbColors.cardBorder),
                    ),
                    child: Text(
                      'Set ${index + 1} · ${set.p1}–${set.p2}',
                      style: LrbText.body(13, weight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Rodada ${args.round} · Juiz: ${args.judgeName}. O report vai só para os admins.',
              style: LrbText.body(13, color: LrbColors.muted),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Enviar report',
              onPressed: () => Navigator.pop(context, 'send'),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, 'undo'),
                child: const Text('Corrigir'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
