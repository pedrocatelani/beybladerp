import 'package:flutter/material.dart';

import '../theme.dart';

class DiamondDivider extends StatelessWidget {
  const DiamondDivider({super.key, this.width = 150, this.centered = false});

  final double width;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Container(height: 1, color: LrbColors.gold));
    return SizedBox(
      width: width,
      child: Row(
        children: [
          line,
          const SizedBox(width: 8),
          Transform.rotate(
            angle: 0.785398,
            child: Container(width: 7, height: 7, color: LrbColors.gold),
          ),
          if (centered) ...[const SizedBox(width: 8), line],
        ],
      ),
    );
  }
}
