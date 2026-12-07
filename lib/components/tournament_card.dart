import 'package:flutter/material.dart';

import '../models/tournament.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import 'status_pill.dart';

class TournamentCard extends StatelessWidget {
  const TournamentCard({
    super.key,
    required this.tournament,
    required this.onTap,
  });

  final Tournament tournament;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phase = tournament.phase();
    final today = phase == TournamentPhase.today;
    final closed = phase == TournamentPhase.closed;
    final meta = [
      formatDateTime(tournament.date),
      if (tournament.location.isNotEmpty) tournament.location,
      playersLabel(tournament.playerCount),
    ];

    return Material(
      color: closed ? LrbColors.closedCard : LrbColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: 18,
            vertical: today ? 16 : 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: today ? LrbColors.petrol : LrbColors.cardBorder,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (today) ...[
                const StatusPill.today(),
                const SizedBox(height: 10),
              ],
              Text(
                tournament.name,
                style: LrbText.title(
                  today ? 30 : 24,
                  weight: today ? FontWeight.w900 : FontWeight.w800,
                  color: closed ? LrbColors.softText : LrbColors.petrol,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 2,
                children: [
                  for (final item in meta)
                    Text(
                      item,
                      style: LrbText.body(
                        13,
                        color: closed ? LrbColors.muted : LrbColors.softText,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
