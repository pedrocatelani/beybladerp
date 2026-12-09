import 'package:flutter/material.dart';

import '../components/bottom_action_bar.dart';
import '../components/current_user_builder.dart';
import '../components/deck_summary.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/status_pill.dart';
import '../models/player.dart';
import '../models/report.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/match_score.dart';
import '../utils/report_repository.dart';
import '../utils/route_args.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.args});

  final ReportArgs args;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _repository = ReportRepository();
  late final Stream<Report?> _stream = _repository.watchOne(
    widget.args.tournamentId,
    widget.args.reportId,
  );
  bool _busy = false;

  Future<void> _toggle(Report report, String adminEmail) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (report.isPosted) {
        await _repository.unmarkPosted(widget.args.tournamentId, report.id);
      } else {
        await _repository.markPosted(
          widget.args.tournamentId,
          report.id,
          adminEmail,
        );
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível atualizar o report.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _postedText(Report report, String myEmail) {
    final by =
        report.postedBy == myEmail ? 'você' : (report.postedBy ?? 'um admin');
    final at =
        report.postedAt == null ? '' : ' às ${formatClock(report.postedAt!)}';
    return 'Lançado na LBB por $by$at';
  }

  @override
  Widget build(BuildContext context) {
    return CurrentUserBuilder(
      builder:
          (context, user) => StreamBuilder<Report?>(
            stream: _stream,
            builder: (context, snapshot) {
              final report = snapshot.data;
              if (report == null) {
                final waiting = !snapshot.hasData && !snapshot.hasError;
                return Scaffold(
                  appBar: AppBar(
                    backgroundColor: LrbColors.petrol,
                    foregroundColor: LrbColors.white,
                  ),
                  body: Center(
                    child:
                        waiting
                            ? const CircularProgressIndicator()
                            : Text(
                              'Report não encontrado.',
                              style: LrbText.body(14, color: LrbColors.muted),
                            ),
                  ),
                );
              }
              final adminEmail = user?.isAdmin == true ? user!.email : null;
              return Scaffold(
                body: Column(
                  children: [
                    _Header(
                      report: report,
                      tournamentName: widget.args.tournamentName,
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        children: [
                          if (report.deckCheck != null)
                            _DeckCheckNotice(
                              report: report,
                              isAdmin: adminEmail != null,
                              onRedo:
                                  (player) => Navigator.pushNamed(
                                    context,
                                    '/tournament/deck',
                                    arguments: DeckArgs(
                                      tournamentId: widget.args.tournamentId,
                                      tournamentName:
                                          widget.args.tournamentName,
                                      player: player,
                                    ),
                                  ),
                            ),
                          for (final (index, set) in report.state.sets.indexed)
                            _SetCard(
                              report: report,
                              number: index + 1,
                              score: set,
                            ),
                        ],
                      ),
                    ),
                    if (adminEmail != null)
                      BottomActionBar(
                        child: Column(
                          children: [
                            if (report.isPosted) ...[
                              Text(
                                _postedText(report, adminEmail),
                                style: LrbText.body(
                                  12,
                                  color: LrbColors.mutedOnDark,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            report.isPosted
                                ? LrbButton(
                                  label: 'Desmarcar lançamento',
                                  onPressed: () => _toggle(report, adminEmail),
                                  loading: _busy,
                                  background: Colors.transparent,
                                  foreground: LrbColors.white,
                                  borderColor: const Color(0xFF5B6766),
                                  fontSize: 21,
                                  weight: FontWeight.w900,
                                )
                                : AccentButton(
                                  label: 'Marcar como lançado na LBB',
                                  fontSize: 21,
                                  loading: _busy,
                                  onPressed: () => _toggle(report, adminEmail),
                                ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.report, required this.tournamentName});

  final Report report;
  final String tournamentName;

  @override
  Widget build(BuildContext context) {
    final created = report.createdAt;
    final meta = [
      'Juiz: ${report.judgeName}',
      if (created != null)
        '${formatDayMonth(created)} às ${formatClock(created)}',
    ].join(' · ');
    return Container(
      width: double.infinity,
      color: LrbColors.petrol,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 8,
        20,
        18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Transform.translate(
                offset: const Offset(-10, 0),
                child: const BackChevron(color: LrbColors.white),
              ),
              report.isPosted
                  ? const StatusPill.posted()
                  : const StatusPill.isNew(),
            ],
          ),
          Text(
            '${tournamentName.toUpperCase()} · RODADA ${report.round}',
            style: LrbText.call(
              11,
              color: LrbColors.tealOnPetrol,
              weight: FontWeight.w500,
              spacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            report.summary,
            style: LrbText.title(34, color: LrbColors.white, height: 1),
          ),
          const SizedBox(height: 6),
          Text(meta, style: LrbText.body(13, color: const Color(0xFFC4DAD8))),
        ],
      ),
    );
  }
}

class _SetCard extends StatelessWidget {
  const _SetCard({
    required this.report,
    required this.number,
    required this.score,
  });

  final Report report;
  final int number;
  final SetScore score;

  @override
  Widget build(BuildContext context) {
    final winnerName = score.winner == 1 ? report.player1 : report.player2;
    final events = report.state.eventsOfSet(number);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: LrbColors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: LrbColors.divider)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SET $number',
                  style: LrbText.label().copyWith(letterSpacing: 1.8),
                ),
                Text(
                  '$winnerName ${score.p1}–${score.p2}',
                  style: LrbText.body(
                    13,
                    color: LrbColors.petrol,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          for (final (index, scored) in events.indexed)
            SizedBox(
              height: 30,
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    child: Text(
                      '${index + 1}',
                      style: LrbText.body(12, color: LrbColors.muted),
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 4, right: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          scored.event.player == 1
                              ? LrbColors.petrol
                              : LrbColors.dark,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text:
                                scored.event.player == 1
                                    ? report.player1
                                    : report.player2,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(
                            text:
                                ' · ${scored.event.finish.label} +${scored.event.finish.points}',
                          ),
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
                      style: LrbText.body(13),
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
              ),
            ),
        ],
      ),
    );
  }
}

class _DeckCheckNotice extends StatelessWidget {
  const _DeckCheckNotice({
    required this.report,
    required this.isAdmin,
    required this.onRedo,
  });

  final Report report;
  final bool isAdmin;
  final ValueChanged<Player> onRedo;

  @override
  Widget build(BuildContext context) {
    final check = report.deckCheck!;
    final entries = [
      (report.player1, report.player1Id, check.p1),
      (report.player2, report.player2Id, check.p2),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (name, id, data) in entries)
          if (data.flagged)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFBE9E7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LrbColors.error, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Deck divergente: $name. ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(
                          text:
                              'O juiz marcou que o deck usado é diferente do registrado.',
                        ),
                      ],
                    ),
                    style: LrbText.body(
                      13,
                      color: const Color(0xFF8C1D18),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'DECK REGISTRADO DE ${name.toUpperCase()}',
                    style: LrbText.label(color: LrbColors.muted, size: 10),
                  ),
                  const SizedBox(height: 8),
                  DeckSummary(beys: data.deck),
                  if (isAdmin && id.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    OutlineActionButton(
                      label: 'Refazer deck check de $name',
                      onPressed:
                          () =>
                              onRedo(Player(id: id, name: name, userEmail: '')),
                      color: LrbColors.error,
                      height: 44,
                    ),
                  ],
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '$name: deck conferido pelo juiz, sem divergência.',
                style: LrbText.body(13, color: LrbColors.muted),
              ),
            ),
      ],
    );
  }
}
