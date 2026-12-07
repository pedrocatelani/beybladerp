import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  static const clearance = 100.0;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      width: double.infinity,
      color: LrbColors.dark,
      padding: EdgeInsets.fromLTRB(20, 14, 20, math.max(24, inset + 10)),
      child: child,
    );
  }
}
