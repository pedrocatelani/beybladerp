import 'package:flutter/material.dart';

import '../theme.dart';

class LrbButton extends StatelessWidget {
  const LrbButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.loading = false,
    this.icon,
    this.borderColor,
    this.height = 54,
    this.fontSize = 22,
    this.expanded = true,
    this.weight = FontWeight.w800,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final bool loading;
  final IconData? icon;
  final Color? borderColor;
  final double height;
  final double fontSize;
  final bool expanded;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final content =
        loading
            ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
              ),
            )
            : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 22, color: foreground),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LrbText.title(
                      fontSize,
                      color: foreground,
                      weight: weight,
                      height: 1.1,
                    ).copyWith(letterSpacing: fontSize * 0.04),
                  ),
                ),
              ],
            );

    final button = Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onPressed : null,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 22),
            alignment: Alignment.center,
            decoration:
                borderColor == null
                    ? null
                    : BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor!, width: 1.5),
                    ),
            child: content,
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.fontWeight = FontWeight.w800,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) => LrbButton(
    label: label,
    onPressed: onPressed,
    loading: loading,
    weight: fontWeight,
    background: LrbColors.petrol,
    foreground: LrbColors.white,
  );
}

class AccentButton extends StatelessWidget {
  const AccentButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.expanded = true,
    this.height = 54,
    this.fontSize = 22,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool expanded;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => LrbButton(
    label: label,
    onPressed: onPressed,
    loading: loading,
    icon: icon,
    expanded: expanded,
    height: height,
    fontSize: fontSize,
    weight: FontWeight.w900,
    background: LrbColors.cyan,
    foreground: LrbColors.onCyan,
  );
}

class OutlineActionButton extends StatelessWidget {
  const OutlineActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = LrbColors.petrol,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: LrbText.body(15, weight: FontWeight.w700),
      ),
    ),
  );
}
