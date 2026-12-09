import 'package:flutter/material.dart';

import '../theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.fontSize = 11,
  });

  const StatusPill.today({super.key})
    : label = 'HOJE',
      background = LrbColors.petrol,
      foreground = LrbColors.white,
      fontSize = 11;

  const StatusPill.todayOnDark({super.key})
    : label = 'HOJE',
      background = LrbColors.cyan,
      foreground = LrbColors.onCyan,
      fontSize = 11;

  const StatusPill.admin({super.key})
    : label = 'ADMIN',
      background = LrbColors.petrol,
      foreground = LrbColors.white,
      fontSize = 11;

  const StatusPill.isNew({super.key})
    : label = 'NOVO',
      background = LrbColors.cyan,
      foreground = LrbColors.onCyan,
      fontSize = 10;

  const StatusPill.posted({super.key})
    : label = 'LANÇADO',
      background = LrbColors.pillGrey,
      foreground = LrbColors.softText,
      fontSize = 10;

  const StatusPill.closed({super.key})
    : label = 'ENCERRADO',
      background = LrbColors.pillGrey,
      foreground = LrbColors.softText,
      fontSize = 11;

  const StatusPill.deckCheck({super.key})
    : label = 'DECK CHECK',
      background = LrbColors.cyan,
      foreground = LrbColors.onCyan,
      fontSize = 10;

  const StatusPill.deckOk({super.key})
    : label = 'DECK OK',
      background = const Color(0xFFE3EEEC),
      foreground = LrbColors.petrol,
      fontSize = 10;

  const StatusPill.noDeck({super.key})
    : label = 'SEM DECK',
      background = LrbColors.pillGrey,
      foreground = LrbColors.softText,
      fontSize = 10;

  const StatusPill.redoDeck({super.key})
    : label = 'REFAZER',
      background = const Color(0xFFFFF6E3),
      foreground = const Color(0xFF6B4E10),
      fontSize = 10;

  const StatusPill.deckDiverged({super.key})
    : label = 'DECK DIVERGENTE',
      background = const Color(0xFFFBE9E7),
      foreground = const Color(0xFF8C1D18),
      fontSize = 10;

  final String label;
  final Color background;
  final Color foreground;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: LrbText.body(
        fontSize,
        color: foreground,
        weight: FontWeight.w700,
      ).copyWith(letterSpacing: fontSize * 0.07),
    ),
  );
}
