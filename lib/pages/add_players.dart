import 'dart:async';

import 'package:flutter/material.dart';

import '../components/bottom_action_bar.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/status_pill.dart';
import '../components/user_avatar.dart';
import '../models/app_user.dart';
import '../models/player.dart';
import '../models/tournament.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';
import '../utils/route_args.dart';
import '../utils/tournament_repository.dart';
import '../utils/user_repository.dart';

class AddPlayersPage extends StatefulWidget {
  const AddPlayersPage({super.key, required this.tournament});

  final Tournament tournament;

  @override
  State<AddPlayersPage> createState() => _AddPlayersPageState();
}

class _AddPlayersPageState extends State<AddPlayersPage> {
  final _tournaments = TournamentRepository();
  final _users = UserRepository();
  final _search = TextEditingController();
  final _adding = <String>{};
  StreamSubscription<List<Player>>? _subscription;
  Timer? _debounce;
  List<Player> _players = const [];
  List<AppUser> _results = const [];
  bool _searching = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _subscription = _tournaments
        .watchPlayers(widget.tournament.id)
        .listen((players) => setState(() => _players = players));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final text = value.trim();
    setState(() => _query = text);
    if (text.isEmpty) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _runSearch(text),
    );
  }

  Future<void> _runSearch(String text) async {
    setState(() => _searching = true);
    try {
      final results = await _users.search(text);
      if (!mounted || text != _query) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
      showMessage(context, 'Não foi possível buscar contas.');
    }
  }

  Future<void> _add({
    required String key,
    required String name,
    required String email,
  }) async {
    if (!_adding.add(key)) return;
    setState(() {});
    try {
      final playerId = await _tournaments.addPlayer(
        widget.tournament.id,
        name: name,
        userEmail: email,
        addedBy: AuthService().currentEmail,
      );
      if (!mounted) return;
      if (email.isEmpty) {
        _search.clear();
        _onChanged('');
      }
      if (widget.tournament.deckCheck) {
        await Navigator.pushNamed(
          context,
          '/tournament/deck',
          arguments: DeckArgs(
            tournamentId: widget.tournament.id,
            tournamentName: widget.tournament.name,
            player: Player(id: playerId, name: name, userEmail: email),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Não foi possível adicionar o jogador.');
      }
    } finally {
      _adding.remove(key);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final inTournament = {for (final p in _players) p.userEmail};
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Transform.translate(
                        offset: const Offset(-10, 0),
                        child: const BackChevron(),
                      ),
                      const StatusPill.admin(),
                    ],
                  ),
                  Text(
                    widget.tournament.name.toUpperCase(),
                    style: LrbText.call(
                      11,
                      color: LrbColors.petrol,
                      weight: FontWeight.w500,
                      spacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('adicionar jogadores', style: LrbText.title(44)),
                  const SizedBox(height: 18),
                  Text('BUSCAR CONTA OU DIGITAR NOME', style: LrbText.label()),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _search,
                    onChanged: _onChanged,
                    style: LrbText.body(15),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: LrbColors.white,
                      prefixIcon: const Icon(
                        Icons.search,
                        color: LrbColors.muted,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      border: _border(LrbColors.border),
                      enabledBorder: _border(LrbColors.border),
                      focusedBorder: _border(LrbColors.petrol),
                    ),
                  ),
                  if (_query.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'CONTAS DO APP',
                      style: LrbText.label(
                        color: LrbColors.muted,
                      ).copyWith(letterSpacing: 1.8),
                    ),
                    const SizedBox(height: 8),
                    if (_searching)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_results.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Nenhuma conta encontrada.',
                          style: LrbText.body(13, color: LrbColors.muted),
                        ),
                      ),
                    for (final user in _results)
                      _UserRow(
                        user: user,
                        added: inTournament.contains(user.email),
                        busy: _adding.contains(user.email),
                        onAdd:
                            () => _add(
                              key: user.email,
                              name: user.name,
                              email: user.email,
                            ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      'SEM CONTA',
                      style: LrbText.label(
                        color: LrbColors.muted,
                      ).copyWith(letterSpacing: 1.8),
                    ),
                    const SizedBox(height: 8),
                    _NoAccountButton(
                      name: _query,
                      busy: _adding.contains('name:$_query'),
                      onTap:
                          () => _add(
                            key: 'name:$_query',
                            name: _query,
                            email: '',
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          BottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_players.length} jogadores no torneio',
                    style: LrbText.body(13, color: LrbColors.textOnDark),
                  ),
                ),
                AccentButton(
                  label: 'Concluir',
                  expanded: false,
                  height: 50,
                  fontSize: 20,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: 1.5),
  );
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.added,
    required this.busy,
    required this.onAdd,
  });

  final AppUser user;
  final bool added;
  final bool busy;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
    decoration: BoxDecoration(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        UserAvatar(name: user.name, photo: user.photo),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                overflow: TextOverflow.ellipsis,
                style: LrbText.body(15, weight: FontWeight.w600),
              ),
              Text(
                user.email,
                overflow: TextOverflow.ellipsis,
                style: LrbText.body(12, color: LrbColors.muted),
              ),
            ],
          ),
        ),
        if (added)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Icon(Icons.check, size: 18, color: LrbColors.petrol),
                const SizedBox(width: 6),
                Text(
                  'No torneio',
                  style: LrbText.body(
                    13,
                    color: LrbColors.petrol,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: busy ? null : onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: LrbColors.petrol,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: LrbText.body(13, weight: FontWeight.w700),
              ),
              child: const Text('Adicionar'),
            ),
          ),
      ],
    ),
  );
}

class _NoAccountButton extends StatelessWidget {
  const _NoAccountButton({
    required this.name,
    required this.busy,
    required this.onTap,
  });

  final String name;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: busy ? null : onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LrbColors.petrol, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_add_alt_1_outlined, color: LrbColors.petrol),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Adicionar "$name" como jogador sem conta',
                  style: LrbText.body(14, weight: FontWeight.w700),
                ),
                Text(
                  'Para quem não tem o app. Só o nome fica salvo.',
                  style: LrbText.body(12, color: LrbColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
