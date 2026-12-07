import 'package:flutter/material.dart';

import '../theme.dart';

class LrbNavBar extends StatelessWidget {
  const LrbNavBar({super.key, required this.current});

  final int current;

  static const clearance = 104.0;
  static const _routes = ['/tournaments', '/profile'];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: LrbColors.dark,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Tab(
            icon: Icons.emoji_events_outlined,
            label: 'Torneios',
            active: current == 0,
            onTap: () => _go(context, 0),
          ),
          _Tab(
            icon: Icons.person_outline,
            label: 'Perfil',
            active: current == 1,
            onTap: () => _go(context, 1),
          ),
        ],
      ),
    );
  }

  void _go(BuildContext context, int index) {
    if (index == current) return;
    Navigator.pushReplacementNamed(context, _routes[index]);
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? LrbColors.cyan : LrbColors.mutedOnDark;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? LrbColors.petrol : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: LrbText.body(
                  11,
                  color: color,
                  weight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LrbNavScaffold extends StatelessWidget {
  const LrbNavScaffold({super.key, required this.current, required this.body});

  final int current;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewPadding.bottom;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            left: 16,
            right: 16,
            bottom: 18 + inset,
            child: LrbNavBar(current: current),
          ),
        ],
      ),
    );
  }
}

class BackChevron extends StatelessWidget {
  const BackChevron({super.key, this.color = LrbColors.petrol});

  final Color color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 44, height: 44),
    icon: Icon(Icons.chevron_left, size: 30, color: color),
    onPressed: () => Navigator.maybePop(context),
  );
}
