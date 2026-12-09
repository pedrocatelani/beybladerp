import 'package:flutter/material.dart';

import '../components/bottom_action_bar.dart';
import '../components/current_user_builder.dart';
import '../components/deck_summary.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/page_title.dart';
import '../components/player_picker_sheet.dart';
import '../components/player_avatar.dart';
import '../models/deck.dart';
import '../models/player.dart';
import '../models/report.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/deck_repository.dart';
import '../utils/route_args.dart';

class NewReportPage extends StatefulWidget {
  const NewReportPage({super.key, required this.args});

  final NewReportArgs args;

  @override
  State<NewReportPage> createState() => _NewReportPageState();
}

class _NewReportPageState extends State<NewReportPage> {
  final _decks = DeckRepository();
  final _checks = <int, _Check>{};
  Player? _player1;
  Player? _player2;
  late int? _round = widget.args.tournament.swissRounds == null ? 1 : null;

  Player? get _me {
    final email = AuthService().currentEmail;
    for (final player in widget.args.players) {
      if (player.userEmail == email) return player;
    }
    return null;
  }

  Future<void> _pick(int slot) async {
    final other = slot == 1 ? _player2 : _player1;
    final picked = await pickPlayer(
      context,
      title: 'jogador $slot',
      players: widget.args.players,
      excludedId: other?.id,
    );
    if (picked == null) return;
    setState(() => slot == 1 ? _player1 = picked : _player2 = picked);
    _loadDeck(slot, picked);
  }

  void _useMe(Player me) {
    setState(() {
      _player1 = me;
      if (_player2?.id == me.id) {
        _player2 = null;
        _checks.remove(2);
      }
    });
    _loadDeck(1, me);
  }

  Future<void> _loadDeck(int slot, Player player) async {
    if (!widget.args.tournament.deckCheck) return;
    final check = _Check(player);
    setState(() => _checks[slot] = check);
    try {
      final deck = await _decks.get(widget.args.tournament.id, player.id);
      check.beys =
          deck != null && deck.beys.length == Deck.beyCount ? deck.beys : null;
    } catch (_) {
      check.failed = true;
    }
    check.loading = false;
    if (mounted && _checks[slot] == check) setState(() {});
  }

  Future<void> _registerDeck(int slot) async {
    final player = slot == 1 ? _player1 : _player2;
    if (player == null) return;
    await Navigator.pushNamed(
      context,
      '/tournament/deck',
      arguments: DeckArgs(
        tournamentId: widget.args.tournament.id,
        tournamentName: widget.args.tournament.name,
        player: player,
      ),
    );
    if (mounted) _loadDeck(slot, player);
  }

  ReportDeckCheck? _deckCheck() {
    final first = _checks[1];
    final second = _checks[2];
    if (!widget.args.tournament.deckCheck ||
        first?.beys == null ||
        second?.beys == null) {
      return null;
    }
    return ReportDeckCheck(
      p1: PlayerDeckCheck(flagged: first!.flagged, deck: first.beys!),
      p2: PlayerDeckCheck(flagged: second!.flagged, deck: second.beys!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tournament = widget.args.tournament;
    final me = _me;
    final rounds = tournament.swissRounds;
    final checking = tournament.deckCheck;
    final first = _checks[1];
    final second = _checks[2];
    final blockers = [
      if (checking)
        for (final check in [first, second])
          if (check != null && check.blocks) check,
    ];
    final flagged = [
      for (final check in [first, second])
        if (check != null && check.flagged) check.player.name,
    ];
    final deckReady =
        !checking ||
        (first != null &&
            second != null &&
            !first.loading &&
            !second.loading &&
            blockers.isEmpty);
    final ready =
        _player1 != null && _player2 != null && _round != null && deckReady;

    return CurrentUserBuilder(
      builder:
          (context, user) => Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Transform.translate(
                            offset: const Offset(-10, 0),
                            child: const BackChevron(),
                          ),
                          Text(
                            tournament.name.toUpperCase(),
                            style: LrbText.call(
                              11,
                              color: LrbColors.petrol,
                              weight: FontWeight.w500,
                              spacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const PageTitle(title: 'report de match'),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('JOGADOR 1', style: LrbText.label()),
                              if (me != null)
                                SizedBox(
                                  height: 32,
                                  child: OutlinedButton(
                                    onPressed: () => _useMe(me),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: LrbColors.petrol,
                                      side: const BorderSide(
                                        color: LrbColors.petrol,
                                        width: 1.5,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      textStyle: LrbText.body(
                                        12,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    child: const Text('Sou eu'),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _PlayerSlot(
                            player: _player1,
                            label: 'Escolher jogador 1',
                            color: LrbColors.petrol,
                            onTap: () => _pick(1),
                          ),
                          if (checking && first != null)
                            _DeckCheckCard(
                              check: first,
                              isAdmin: user?.isAdmin == true,
                              onFlag:
                                  (value) =>
                                      setState(() => first.flagged = value),
                              onRegister: () => _registerDeck(1),
                              onRetry: () => _loadDeck(1, first.player),
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: LrbColors.gold),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'VS',
                                  style: LrbText.title(
                                    26,
                                    color: LrbColors.gold,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: LrbColors.gold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('JOGADOR 2', style: LrbText.label()),
                          const SizedBox(height: 10),
                          _PlayerSlot(
                            player: _player2,
                            label: 'Escolher jogador 2',
                            color: LrbColors.dark,
                            onTap: () => _pick(2),
                          ),
                          if (checking && second != null)
                            _DeckCheckCard(
                              check: second,
                              isAdmin: user?.isAdmin == true,
                              onFlag:
                                  (value) =>
                                      setState(() => second.flagged = value),
                              onRegister: () => _registerDeck(2),
                              onRetry: () => _loadDeck(2, second.player),
                            ),
                          const SizedBox(height: 20),
                          Text('RODADA DO SUÍÇO', style: LrbText.label()),
                          const SizedBox(height: 10),
                          if (rounds != null)
                            _RoundGrid(
                              count: rounds,
                              selected: _round,
                              onSelect:
                                  (value) => setState(() => _round = value),
                            )
                          else
                            _RoundStepper(
                              value: _round ?? 1,
                              onChanged:
                                  (value) => setState(() => _round = value),
                            ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: LrbColors.infoBox,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.gavel,
                                  size: 20,
                                  color: LrbColors.petrol,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        const TextSpan(text: 'Juiz: '),
                                        TextSpan(
                                          text: 'você (${user?.name ?? '...'})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const TextSpan(
                                          text:
                                              '. Quem inicia o report fica registrado como juiz.',
                                        ),
                                      ],
                                    ),
                                    style: LrbText.body(13, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                BottomActionBar(
                  child: Column(
                    children: [
                      for (final check in blockers)
                        _BarNote(
                          check.failed
                              ? 'Não foi possível carregar o deck de ${check.player.name}'
                              : '${check.player.name} sem deck registrado',
                          color: const Color(0xFFF2B8B5),
                        ),
                      if (flagged.isNotEmpty)
                        _BarNote(
                          'Deck divergente marcado: ${flagged.join(', ')}',
                          color: LrbColors.cyan,
                        ),
                      AccentButton(
                        label: 'Começar partida',
                        onPressed:
                            ready && user != null
                                ? () => Navigator.pushNamed(
                                  context,
                                  '/match',
                                  arguments: MatchArgs(
                                    tournament: tournament,
                                    round: _round!,
                                    player1: _player1!,
                                    player2: _player2!,
                                    judgeEmail: user.email,
                                    judgeName: user.name,
                                    deckCheck: _deckCheck(),
                                  ),
                                )
                                : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

class _PlayerSlot extends StatelessWidget {
  const _PlayerSlot({
    required this.player,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Player? player;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: Material(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LrbColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              if (player != null) ...[
                PlayerAvatar(
                  name: player!.name,
                  userEmail: player!.userEmail,
                  background: color,
                  foreground: LrbColors.white,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  player?.name ?? 'Toque para escolher',
                  overflow: TextOverflow.ellipsis,
                  style: LrbText.body(
                    16,
                    color: player == null ? LrbColors.muted : LrbColors.text,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.expand_more, color: LrbColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RoundGrid extends StatelessWidget {
  const _RoundGrid({
    required this.count,
    required this.selected,
    required this.onSelect,
  });

  final int count;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 5,
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    childAspectRatio: 1.1,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    children: [
      for (var n = 1; n <= count; n++)
        Semantics(
          selected: n == selected,
          button: true,
          child: Material(
            color: n == selected ? LrbColors.petrol : LrbColors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelect(n),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: n == selected ? LrbColors.petrol : LrbColors.border,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '$n',
                  style: LrbText.title(
                    24,
                    color: n == selected ? LrbColors.white : LrbColors.petrol,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _RoundStepper extends StatelessWidget {
  const _RoundStepper({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = value;
    return Row(
      children: [
        IconButton.outlined(
          tooltip: 'Diminuir rodada',
          onPressed: current > 1 ? () => onChanged(current - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        Container(
          width: 80,
          alignment: Alignment.center,
          child: Text('$current', style: LrbText.title(32)),
        ),
        IconButton.outlined(
          tooltip: 'Aumentar rodada',
          onPressed: current < 15 ? () => onChanged(current + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _Check {
  _Check(this.player);

  final Player player;
  bool loading = true;
  bool failed = false;
  bool flagged = false;
  List<Bey>? beys;

  bool get blocks => !loading && beys == null;
}

class _BarNote extends StatelessWidget {
  const _BarNote(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: LrbText.body(12, color: color)),
  );
}

class _DeckCheckCard extends StatelessWidget {
  const _DeckCheckCard({
    required this.check,
    required this.isAdmin,
    required this.onFlag,
    required this.onRegister,
    required this.onRetry,
  });

  final _Check check;
  final bool isAdmin;
  final ValueChanged<bool> onFlag;
  final VoidCallback onRegister;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final blocked = check.blocks;
    final Widget body;
    if (check.loading) {
      body = const Padding(
        padding: EdgeInsets.all(6),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    } else if (check.failed) {
      body = Row(
        children: [
          Expanded(
            child: Text(
              'Não foi possível carregar o deck.',
              style: LrbText.body(13, color: LrbColors.error),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
        ],
      );
    } else if (blocked) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            const TextSpan(
              children: [
                TextSpan(
                  text: 'Sem deck registrado. ',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text:
                      'A partida só começa depois que um admin registrar o deck.',
                ),
              ],
            ),
            style: LrbText.body(
              13,
              color: const Color(0xFF8C1D18),
              height: 1.4,
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 8),
            OutlineActionButton(
              label: 'Registrar deck',
              onPressed: onRegister,
              color: LrbColors.error,
              height: 44,
            ),
          ],
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DECK REGISTRADO',
            style: LrbText.label(color: LrbColors.muted, size: 10),
          ),
          const SizedBox(height: 8),
          DeckSummary(beys: check.beys!),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => onFlag(!check.flagged),
            child: Row(
              children: [
                Checkbox(
                  value: check.flagged,
                  onChanged: (value) => onFlag(value == true),
                ),
                Expanded(
                  child: Text(
                    'Deck diferente do registrado',
                    style: LrbText.body(14, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: blocked ? const Color(0xFFFBE9E7) : LrbColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              blocked
                  ? LrbColors.error
                  : check.flagged
                  ? LrbColors.gold
                  : LrbColors.cardBorder,
          width: 1.5,
        ),
      ),
      child: body,
    );
  }
}
