import 'package:flutter/material.dart';

import '../models/player.dart';
import '../utils/deck_rules.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'player_avatar.dart';
import 'status_pill.dart';

class PlayersList extends StatelessWidget {
  const PlayersList({
    super.key,
    required this.players,
    required this.isAdmin,
    required this.onAdd,
    required this.onRemove,
    this.deckStatuses,
    this.onOpenDeck,
  });

  final List<Player> players;
  final bool isAdmin;
  final Map<String, DeckStatus>? deckStatuses;
  final void Function(Player player)? onOpenDeck;
  final VoidCallback onAdd;
  final Future<void> Function(Player player) onRemove;

  Future<bool> _confirm(BuildContext context, Player player) => confirmAction(
    context,
    title: 'Remover jogador?',
    message: '${player.name} sai da lista deste torneio.',
    confirmLabel: 'Remover',
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isAdmin) ...[
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onAdd,
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: LrbColors.petrol, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.person_add_alt_1_outlined,
                    size: 20,
                    color: LrbColors.petrol,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Adicionar jogadores',
                    style: LrbText.body(
                      14,
                      color: LrbColors.petrol,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (deckStatuses != null && players.isNotEmpty) ...[
          _DeckSummaryBar(statuses: deckStatuses!.values.toList()),
          const SizedBox(height: 8),
        ],
        if (players.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Nenhum jogador no torneio ainda.',
              style: LrbText.body(14, color: LrbColors.muted),
            ),
          ),
        for (final player in players)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PlayerRow(
              player: player,
              isAdmin: isAdmin,
              status: deckStatuses?[player.id],
              onOpenDeck: onOpenDeck == null ? null : () => onOpenDeck!(player),
              confirm: () => _confirm(context, player),
              onRemove: () => onRemove(player),
            ),
          ),
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    required this.isAdmin,
    required this.confirm,
    required this.onRemove,
    this.status,
    this.onOpenDeck,
  });

  final Player player;
  final bool isAdmin;
  final DeckStatus? status;
  final VoidCallback? onOpenDeck;
  final Future<bool> Function() confirm;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        children: [
          PlayerAvatar(name: player.name, userEmail: player.userEmail),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              player.name,
              overflow: TextOverflow.ellipsis,
              style: LrbText.body(15, weight: FontWeight.w600),
            ),
          ),
          if (status != null) ...[
            switch (status!) {
              DeckStatus.ok => const StatusPill.deckOk(),
              DeckStatus.missing => const StatusPill.noDeck(),
              DeckStatus.redo => const StatusPill.redoDeck(),
            },
            const SizedBox(width: 6),
          ],
          if (!player.hasAccount)
            Text('SEM CONTA', style: LrbText.body(11, color: LrbColors.muted)),
          if (isAdmin)
            PopupMenuButton<bool>(
              tooltip: 'Opções do jogador',
              icon: const Icon(
                Icons.more_vert,
                size: 20,
                color: LrbColors.muted,
              ),
              onSelected: (_) async {
                if (await confirm()) onRemove();
              },
              itemBuilder:
                  (_) => const [
                    PopupMenuItem(
                      value: true,
                      child: Text('Remover do torneio'),
                    ),
                  ],
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
    final row = Material(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpenDeck,
        child: content,
      ),
    );
    if (!isAdmin) return row;
    return Dismissible(
      key: ValueKey(player.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirm(),
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: LrbColors.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: LrbColors.white),
      ),
      child: row,
    );
  }
}

class _DeckSummaryBar extends StatelessWidget {
  const _DeckSummaryBar({required this.statuses});

  final List<DeckStatus> statuses;

  @override
  Widget build(BuildContext context) {
    int count(DeckStatus status) => statuses.where((s) => s == status).length;
    final redo = count(DeckStatus.redo);
    return Row(
      children: [
        _Counter(
          value: count(DeckStatus.ok) + redo,
          label: 'com deck',
          background: LrbColors.white,
          foreground: LrbColors.softText,
        ),
        const SizedBox(width: 8),
        _Counter(
          value: count(DeckStatus.missing),
          label: 'sem deck',
          background: LrbColors.white,
          foreground: LrbColors.softText,
        ),
        const SizedBox(width: 8),
        _Counter(
          value: redo,
          label: 'refazer',
          background: const Color(0xFFFFF6E3),
          foreground: const Color(0xFF6B4E10),
        ),
      ],
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.value,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final int value;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$value ',
              style: LrbText.body(
                15,
                color: foreground,
                weight: FontWeight.w700,
              ),
            ),
            TextSpan(text: label),
          ],
        ),
        style: LrbText.body(12, color: foreground),
      ),
    ),
  );
}
