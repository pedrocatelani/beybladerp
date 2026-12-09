import 'package:flutter/material.dart';

import '../components/lrb_button.dart';
import '../components/match_widgets.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import '../utils/match_score.dart';
import '../utils/report_repository.dart';
import '../utils/route_args.dart';

class MatchPage extends StatefulWidget {
  const MatchPage({super.key, required this.args});

  final MatchArgs args;

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  final _repository = ReportRepository();
  final _events = <MatchEvent>[];
  bool _sending = false;

  MatchArgs get _args => widget.args;

  Future<void> _add(int player, Finish finish) async {
    final before = MatchState.fromEvents(_events).sets.length;
    setState(() => _events.add(MatchEvent(player, finish)));
    final state = MatchState.fromEvents(_events);
    if (state.isFinished) {
      await _showSummary();
    } else if (state.sets.length > before) {
      await _confirmSet(state);
    }
  }

  Future<void> _confirmSet(MatchState state) async {
    final score = state.sets.last;
    final winnerName =
        score.winner == 1 ? _args.player1.name : _args.player2.name;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => SetWinnerDialog(
            winnerName: winnerName,
            set: state.sets.length,
            score: score,
          ),
    );
    if (!mounted) return;
    if (confirmed != true) _undo();
  }

  void _undo() {
    if (_events.isEmpty || _sending) return;
    setState(_events.removeLast);
  }

  Future<void> _showSummary() async {
    final state = MatchState.fromEvents(_events);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: LrbColors.paper,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => MatchSummarySheet(args: _args, state: state),
    );
    if (!mounted) return;
    if (action == 'send') {
      await _send(state);
    } else if (action == 'undo') {
      _undo();
    }
  }

  Future<void> _send(MatchState state) async {
    if (_sending) return;
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _repository.create(
        tournamentId: _args.tournament.id,
        round: _args.round,
        player1: _args.player1,
        player2: _args.player2,
        judgeEmail: _args.judgeEmail,
        judgeName: _args.judgeName,
        state: state,
        deckCheck: _args.deckCheck,
      );
      navigator.popUntil(ModalRoute.withName('/tournament'));
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Report enviado para os admins.')),
        );
    } catch (_) {
      if (!mounted) return;
      showMessage(
        context,
        'Não foi possível enviar o report. Tente novamente.',
      );
      setState(() => _sending = false);
    }
  }

  Future<void> _leave() async {
    if (_sending) return;
    final discard =
        _events.isEmpty ||
        await confirmAction(
          context,
          title: 'Descartar partida?',
          message:
              'O placar desta partida será perdido e nenhum report será enviado.',
          confirmLabel: 'Descartar',
          cancelLabel: 'Continuar',
        );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = MatchState.fromEvents(_events);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: Column(
          children: [
            MatchTopBar(
              round: _args.round,
              set: state.currentSet,
              onClose: _leave,
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ScoreBoard(
                      name1: _args.player1.name,
                      name2: _args.player2.name,
                      state: state,
                    ),
                    FinishButtons(
                      enabled: !state.isFinished && !_sending,
                      name1: _args.player1.name,
                      name2: _args.player2.name,
                      onFinish: _add,
                    ),
                    RecentFinishes(
                      state: state,
                      name1: _args.player1.name,
                      name2: _args.player2.name,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                      child: Column(
                        children: [
                          if (state.isFinished) ...[
                            PrimaryButton(
                              label: 'Enviar report',
                              loading: _sending,
                              onPressed: () => _send(state),
                            ),
                            const SizedBox(height: 10),
                          ],
                          OutlineActionButton(
                            label: 'Desfazer último ponto',
                            icon: Icons.undo,
                            onPressed:
                                _events.isEmpty || _sending ? null : _undo,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
