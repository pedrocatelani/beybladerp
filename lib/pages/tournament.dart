import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../components/bottom_action_bar.dart';
import '../components/current_user_builder.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/players_list.dart';
import '../components/reports_list.dart';
import '../components/status_pill.dart';
import '../models/app_user.dart';
import '../models/deck.dart';
import '../models/player.dart';
import '../models/report.dart';
import '../models/tournament.dart';
import '../theme.dart';
import '../utils/deck_repository.dart';
import '../utils/deck_rules.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/report_repository.dart';
import '../utils/route_args.dart';
import '../utils/tournament_repository.dart';

class TournamentPage extends StatefulWidget {
  const TournamentPage({super.key, required this.tournamentId});

  final String tournamentId;

  @override
  State<TournamentPage> createState() => _TournamentPageState();
}

class _TournamentPageState extends State<TournamentPage> {
  final _repository = TournamentRepository();
  final _reports = ReportRepository();
  final _decks = DeckRepository();
  late final Stream<Tournament?> _tournament = _repository.watch(
    widget.tournamentId,
  );
  late final Stream<List<Player>> _players = _repository.watchPlayers(
    widget.tournamentId,
  );
  late final Stream<int> _newCount = _reports.watchNewCount(
    widget.tournamentId,
  );
  late final Stream<Map<String, Deck>> _deckStream = _decks.watchAll(
    widget.tournamentId,
  );
  late final Stream<List<Report>> _allReports = _reports.watch(
    widget.tournamentId,
  );
  int _tab = 0;
  bool _busy = false;
  bool _deleting = false;

  Future<void> _openLbb(Tournament tournament) async {
    final uri = Uri.tryParse(tournament.lbbUrl);
    var opened = false;
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!opened && mounted) {
      showMessage(context, 'Não foi possível abrir o link da LBB.');
    }
  }

  Future<void> _toggleStatus(Tournament tournament, String adminEmail) async {
    if (_busy) return;
    final closing = tournament.isOpen;
    if (closing) {
      final confirmed = await confirmAction(
        context,
        title: 'Encerrar torneio?',
        message:
            'Depois de encerrado, ninguém mais poderá enviar reports. Você pode reabrir depois.',
        confirmLabel: 'Encerrar',
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      if (closing) {
        await _repository.close(tournament.id, adminEmail);
      } else {
        await _repository.reopen(tournament.id);
      }
      if (mounted) {
        showMessage(
          context,
          closing ? 'Torneio encerrado.' : 'Torneio reaberto.',
        );
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Não foi possível atualizar o torneio.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Tournament tournament) async {
    if (_busy) return;
    final confirmed = await confirmAction(
      context,
      title: 'Excluir torneio?',
      message:
          '${tournament.name} será excluído junto com os jogadores, os decks e todos os reports. Essa ação não pode ser desfeita.',
      confirmLabel: 'Excluir',
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _deleting = true;
    });
    try {
      await _repository.delete(tournament.id);
      navigator.pushNamedAndRemoveUntil('/tournaments', (_) => false);
      messenger
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('Torneio excluído.')));
    } catch (_) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Não foi possível excluir o torneio.')),
        );
      if (mounted) {
        setState(() {
          _busy = false;
          _deleting = false;
        });
      }
    }
  }

  void _onAction(
    _TournamentAction action,
    Tournament tournament,
    String adminEmail,
  ) {
    switch (action) {
      case _TournamentAction.edit:
        Navigator.pushNamed(context, '/tournament/edit', arguments: tournament);
      case _TournamentAction.toggleStatus:
        _toggleStatus(tournament, adminEmail);
      case _TournamentAction.delete:
        _delete(tournament);
    }
  }

  Future<void> _removePlayer(Player player) async {
    try {
      await _repository.removePlayer(widget.tournamentId, player.id);
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível remover o jogador.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CurrentUserBuilder(
      builder:
          (context, user) => StreamBuilder<Tournament?>(
            stream: _tournament,
            builder: (context, snapshot) {
              final tournament = snapshot.data;
              if (tournament == null) {
                return Scaffold(
                  appBar: AppBar(
                    backgroundColor: LrbColors.petrol,
                    foregroundColor: LrbColors.white,
                  ),
                  body: Center(
                    child:
                        _deleting ||
                                snapshot.connectionState ==
                                    ConnectionState.waiting
                            ? const CircularProgressIndicator()
                            : Text(
                              'Torneio não encontrado.',
                              style: LrbText.body(14, color: LrbColors.muted),
                            ),
                  ),
                );
              }
              return _buildPage(tournament, user);
            },
          ),
    );
  }

  Widget _buildPlayers(
    Tournament tournament,
    List<Player> players,
    bool isAdmin, {
    Map<String, DeckStatus>? statuses,
  }) => PlayersList(
    players: players,
    isAdmin: isAdmin,
    deckStatuses: tournament.deckCheck && isAdmin ? statuses : null,
    onAdd:
        () => Navigator.pushNamed(
          context,
          '/tournament/players',
          arguments: tournament,
        ),
    onOpenDeck:
        tournament.deckCheck && isAdmin
            ? (player) => Navigator.pushNamed(
              context,
              '/tournament/deck',
              arguments: DeckArgs(
                tournamentId: tournament.id,
                tournamentName: tournament.name,
                player: player,
              ),
            )
            : null,
    onRemove: _removePlayer,
  );

  Widget _buildPage(Tournament tournament, AppUser? user) {
    final isAdmin = user?.isAdmin == true;
    final tab = isAdmin ? _tab : 0;

    return StreamBuilder<List<Player>>(
      stream: _players,
      builder: (context, snapshot) {
        final players = snapshot.data ?? const <Player>[];
        final canReport = tournament.isOpen && players.length >= 2;
        return Scaffold(
          body: Column(
            children: [
              _Header(
                tournament: tournament,
                isAdmin: isAdmin,
                onOpenLbb: () => _openLbb(tournament),
                onAction:
                    (action) =>
                        _onAction(action, tournament, user?.email ?? ''),
              ),
              _Tabs(
                tab: tab,
                playerCount:
                    snapshot.hasData ? players.length : tournament.playerCount,
                isAdmin: isAdmin,
                newCount: _newCount,
                onSelect: (value) => setState(() => _tab = value),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    if (tab == 0 && isAdmin && tournament.deckCheck)
                      StreamBuilder<Map<String, Deck>>(
                        stream: _deckStream,
                        builder:
                            (context, decks) => StreamBuilder<List<Report>>(
                              stream: _allReports,
                              builder:
                                  (context, reports) => _buildPlayers(
                                    tournament,
                                    players,
                                    isAdmin,
                                    statuses:
                                        decks.hasData && reports.hasData
                                            ? {
                                              for (final player in players)
                                                player.id: deckStatusOf(
                                                  player.id,
                                                  decks.data![player.id],
                                                  reports.data!,
                                                ),
                                            }
                                            : null,
                                  ),
                            ),
                      )
                    else if (tab == 0)
                      _buildPlayers(tournament, players, isAdmin)
                    else
                      StreamBuilder<int>(
                        stream: _newCount,
                        builder:
                            (context, snapshot) => ReportsList(
                              tournamentId: tournament.id,
                              newCount: snapshot.data ?? 0,
                              onOpen:
                                  (report) => Navigator.pushNamed(
                                    context,
                                    '/report',
                                    arguments: ReportArgs(
                                      tournamentId: tournament.id,
                                      tournamentName: tournament.name,
                                      reportId: report.id,
                                    ),
                                  ),
                            ),
                      ),
                  ],
                ),
              ),
              if (canReport)
                BottomActionBar(
                  child: AccentButton(
                    label: 'Iniciar report de match',
                    icon: Icons.sports_score,
                    onPressed:
                        () => Navigator.pushNamed(
                          context,
                          '/report/new',
                          arguments: NewReportArgs(tournament, players),
                        ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

enum _TournamentAction { edit, toggleStatus, delete }

class _Header extends StatelessWidget {
  const _Header({
    required this.tournament,
    required this.isAdmin,
    required this.onOpenLbb,
    required this.onAction,
  });

  final Tournament tournament;
  final bool isAdmin;
  final VoidCallback onOpenLbb;
  final ValueChanged<_TournamentAction> onAction;

  @override
  Widget build(BuildContext context) {
    final phase = tournament.phase();
    final details = [
      formatDateTime(tournament.date),
      if (tournament.location.isNotEmpty) tournament.location,
      if (tournament.swissRounds != null)
        'Suíço em ${tournament.swissRounds} rodadas',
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
            children: [
              Transform.translate(
                offset: const Offset(-10, 0),
                child: const BackChevron(color: LrbColors.white),
              ),
              const Spacer(),
              if (tournament.deckCheck) ...[
                const StatusPill.deckCheck(),
                const SizedBox(width: 6),
              ],
              if (phase == TournamentPhase.today)
                const StatusPill.todayOnDark(),
              if (phase == TournamentPhase.closed) const StatusPill.closed(),
              if (isAdmin)
                PopupMenuButton<_TournamentAction>(
                  tooltip: 'Opções do torneio',
                  iconColor: LrbColors.white,
                  onSelected: onAction,
                  itemBuilder:
                      (_) => [
                        const PopupMenuItem(
                          value: _TournamentAction.edit,
                          child: Text('Editar torneio'),
                        ),
                        PopupMenuItem(
                          value: _TournamentAction.toggleStatus,
                          child: Text(
                            tournament.isOpen
                                ? 'Encerrar torneio'
                                : 'Reabrir torneio',
                          ),
                        ),
                        PopupMenuItem(
                          value: _TournamentAction.delete,
                          child: Text(
                            'Excluir torneio',
                            style: TextStyle(color: LrbColors.error),
                          ),
                        ),
                      ],
                ),
            ],
          ),
          Text(
            tournament.name,
            style: LrbText.title(38, color: LrbColors.white),
          ),
          const SizedBox(height: 8),
          Text(
            details,
            style: LrbText.body(13, color: const Color(0xFFC4DAD8)),
          ),
          if (tournament.lbbUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            Material(
              color: const Color(0xFF164A48),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onOpenLbb,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2C6764)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chaves na LBB',
                              style: LrbText.body(
                                14,
                                color: LrbColors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              stripScheme(tournament.lbbUrl),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LrbText.body(
                                12,
                                color: LrbColors.tealOnPetrol,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new,
                        size: 20,
                        color: LrbColors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.tab,
    required this.playerCount,
    required this.isAdmin,
    required this.newCount,
    required this.onSelect,
  });

  final int tab;
  final int playerCount;
  final bool isAdmin;
  final Stream<int> newCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: LrbColors.white,
        border: Border(bottom: BorderSide(color: LrbColors.cardBorder)),
      ),
      child: Row(
        children: [
          _TabButton(
            selected: tab == 0,
            onTap: () => onSelect(0),
            child: Text('Jogadores ($playerCount)'),
          ),
          if (isAdmin)
            _TabButton(
              selected: tab == 1,
              onTap: () => onSelect(1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Reports'),
                  StreamBuilder<int>(
                    stream: newCount,
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(left: 8),
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LrbColors.petrol,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: LrbText.body(
                            11,
                            color: LrbColors.white,
                            weight: FontWeight.w700,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'ADMIN',
                    style: LrbText.body(10, color: LrbColors.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? LrbColors.petrol : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: DefaultTextStyle(
          style: LrbText.body(
            14,
            color: selected ? LrbColors.petrol : LrbColors.muted,
            weight: FontWeight.w700,
          ),
          child: child,
        ),
      ),
    ),
  );
}
