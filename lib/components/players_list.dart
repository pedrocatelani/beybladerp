import 'package:flutter/material.dart';

import '../models/player.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'player_avatar.dart';

class PlayersList extends StatelessWidget {
  const PlayersList({
    super.key,
    required this.players,
    required this.isAdmin,
    required this.onAdd,
    required this.onRemove,
  });

  final List<Player> players;
  final bool isAdmin;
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
  });

  final Player player;
  final bool isAdmin;
  final Future<bool> Function() confirm;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: LrbColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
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
