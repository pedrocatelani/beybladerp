import 'package:flutter/material.dart';

import '../theme.dart';

class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key, this.prompt, this.actionLabel, this.onAction});

  final String? prompt;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      width: double.infinity,
      color: LrbColors.dark,
      padding: EdgeInsets.fromLTRB(28, 18, 28, 22 + inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (prompt != null) ...[
            Row(
              children: [
                Text(
                  '$prompt ',
                  style: LrbText.body(14, color: LrbColors.textOnDark),
                ),
                InkWell(
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      actionLabel ?? '',
                      style: LrbText.body(
                        14,
                        color: LrbColors.cyan,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LRB',
                style: LrbText.title(26, color: LrbColors.white, height: 1.1),
              ),
              Text(
                'APP INTERNO · TORNEIOS',
                style: LrbText.call(
                  9,
                  color: LrbColors.mutedOnDark,
                  weight: FontWeight.w400,
                  spacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
