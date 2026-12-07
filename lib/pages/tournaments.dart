import 'package:flutter/material.dart';

import '../components/brand_mark.dart';
import '../components/current_user_builder.dart';
import '../components/lrb_nav_bar.dart';
import '../components/tournament_card.dart';
import '../models/tournament.dart';
import '../theme.dart';
import '../utils/tournament_repository.dart';

class TournamentsPage extends StatefulWidget {
  const TournamentsPage({super.key});

  @override
  State<TournamentsPage> createState() => _TournamentsPageState();
}

class _TournamentsPageState extends State<TournamentsPage> {
  final _repository = TournamentRepository();
  late final Stream<List<Tournament>> _stream = _repository.watchAll();

  @override
  Widget build(BuildContext context) {
    return LrbNavScaffold(
      current: 0,
      body: Column(
        children: [
          BrandHeader(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'torneios',
                  style: LrbText.title(46, color: LrbColors.white, height: 0.9),
                ),
                CurrentUserBuilder(
                  builder:
                      (context, user) =>
                          user?.isAdmin == true
                              ? _NewTournamentButton(
                                onTap:
                                    () => Navigator.pushNamed(
                                      context,
                                      '/tournament/new',
                                    ),
                              )
                              : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Tournament>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _Message(
                    'Não foi possível carregar os torneios.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final tournaments = snapshot.data!;
                if (tournaments.isEmpty) {
                  return const _Message('Nenhum torneio por aqui ainda.');
                }
                return _TournamentList(tournaments: tournaments);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TournamentList extends StatelessWidget {
  const _TournamentList({required this.tournaments});

  final List<Tournament> tournaments;

  @override
  Widget build(BuildContext context) {
    final byPhase = <TournamentPhase, List<Tournament>>{
      for (final phase in TournamentPhase.values) phase: [],
    };
    for (final tournament in tournaments) {
      byPhase[tournament.phase()]!.add(tournament);
    }
    final sections =
        <(String, List<Tournament>)>[
          ('ACONTECENDO', byPhase[TournamentPhase.today]!),
          ('PRÓXIMOS', byPhase[TournamentPhase.upcoming]!),
          ('ABERTOS', byPhase[TournamentPhase.overdue]!.reversed.toList()),
          ('ENCERRADOS', byPhase[TournamentPhase.closed]!.reversed.toList()),
        ].where((section) => section.$2.isNotEmpty).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, LrbNavBar.clearance),
      children: [
        for (final (index, section) in sections.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          Text(section.$1, style: LrbText.label().copyWith(letterSpacing: 1.8)),
          const SizedBox(height: 12),
          for (final tournament in section.$2) ...[
            TournamentCard(
              tournament: tournament,
              onTap:
                  () => Navigator.pushNamed(
                    context,
                    '/tournament',
                    arguments: tournament.id,
                  ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

class _NewTournamentButton extends StatelessWidget {
  const _NewTournamentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: LrbColors.cyan,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add, size: 20, color: LrbColors.onCyan),
            const SizedBox(width: 8),
            Text(
              'Novo torneio',
              style: LrbText.body(
                14,
                color: LrbColors.onCyan,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: LrbText.body(14, color: LrbColors.muted),
      ),
    ),
  );
}
