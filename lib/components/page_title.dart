import 'package:flutter/material.dart';

import '../theme.dart';
import 'diamond_divider.dart';

class PageTitle extends StatelessWidget {
  const PageTitle({
    super.key,
    required this.title,
    this.call,
    this.titleSize = 48,
    this.callSize = 16,
    this.centered = false,
    this.divider = true,
  });

  final String title;
  final String? call;
  final double titleSize;
  final double callSize;
  final bool centered;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (call != null)
          Text(call!, style: LrbText.call(callSize), textAlign: align),
        Text(title, style: LrbText.title(titleSize), textAlign: align),
        if (divider) ...[
          const SizedBox(height: 10),
          DiamondDivider(width: centered ? 180 : 150, centered: centered),
        ],
      ],
    );
  }
}
