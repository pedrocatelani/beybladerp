import 'package:flutter/material.dart';

import '../models/player.dart';
import '../theme.dart';
import 'player_avatar.dart';

Future<Player?> pickPlayer(
  BuildContext context, {
  required String title,
  required List<Player> players,
  String? excludedId,
}) => showModalBottomSheet<Player>(
  context: context,
  isScrollControlled: true,
  backgroundColor: LrbColors.paper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder:
      (context) => _PlayerPickerSheet(
        title: title,
        players: players.where((p) => p.id != excludedId).toList(),
      ),
);

class _PlayerPickerSheet extends StatefulWidget {
  const _PlayerPickerSheet({required this.title, required this.players});

  final String title;
  final List<Player> players;

  @override
  State<_PlayerPickerSheet> createState() => _PlayerPickerSheetState();
}

class _PlayerPickerSheetState extends State<_PlayerPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final players =
        widget.players
            .where((p) => p.name.toLowerCase().contains(query))
            .toList();
    final height = MediaQuery.of(context).size.height * 0.75;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: LrbText.title(30)),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                style: LrbText.body(15),
                decoration: InputDecoration(
                  hintText: 'Buscar jogador',
                  filled: true,
                  fillColor: LrbColors.white,
                  prefixIcon: const Icon(Icons.search, color: LrbColors.muted),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LrbColors.border,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child:
                    players.isEmpty
                        ? Center(
                          child: Text(
                            'Nenhum jogador encontrado.',
                            style: LrbText.body(14, color: LrbColors.muted),
                          ),
                        )
                        : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: players.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final player = players[index];
                            return Material(
                              color: LrbColors.white,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.pop(context, player),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      PlayerAvatar(
                                        name: player.name,
                                        userEmail: player.userEmail,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          player.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: LrbText.body(
                                            15,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
