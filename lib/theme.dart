import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LrbColors {
  static const paper = Color(0xFFECECE7);
  static const white = Color(0xFFFFFFFF);
  static const petrol = Color(0xFF0E3B3A);
  static const dark = Color(0xFF121716);
  static const cyan = Color(0xFF4FD1DC);
  static const gold = Color(0xFFB8954A);
  static const error = Color(0xFFB3261E);
  static const border = Color(0xFFC5CCCA);
  static const cardBorder = Color(0xFFD5DAD9);
  static const divider = Color(0xFFE6E9E8);
  static const text = Color(0xFF142322);
  static const muted = Color(0xFF4D5958);
  static const softText = Color(0xFF3E4A49);
  static const onCyan = Color(0xFF0B2524);
  static const avatar = Color(0xFFCFD6D4);
  static const mutedOnDark = Color(0xFFA7B0AF);
  static const textOnDark = Color(0xFFD9DEDD);
  static const tealOnPetrol = Color(0xFFA9C9C6);
  static const infoBox = Color(0xFFDDE6E4);
  static const closedCard = Color(0xFFF6F6F3);
  static const pillGrey = Color(0xFFE1E5E4);
}

class LrbText {
  static TextStyle title(
    double size, {
    Color color = LrbColors.petrol,
    FontWeight weight = FontWeight.w900,
    double height = 0.95,
  }) => GoogleFonts.sairaCondensed(
    fontStyle: FontStyle.italic,
    fontWeight: weight,
    fontSize: size,
    height: height,
    color: color,
  );

  static TextStyle call(
    double size, {
    Color color = LrbColors.text,
    FontWeight weight = FontWeight.w300,
    double spacing = 0.32,
  }) => GoogleFonts.montserrat(
    fontWeight: weight,
    fontSize: size,
    letterSpacing: size * spacing,
    color: color,
  );

  static TextStyle label({Color color = LrbColors.petrol, double size = 11}) =>
      call(size, color: color, weight: FontWeight.w600, spacing: 0.14);

  static TextStyle body(
    double size, {
    Color color = LrbColors.text,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

ThemeData lrbTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: LrbColors.petrol,
      primary: LrbColors.petrol,
      surface: LrbColors.paper,
      error: LrbColors.error,
    ),
    scaffoldBackgroundColor: LrbColors.paper,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(bodyColor: LrbColors.text, displayColor: LrbColors.text),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: LrbColors.dark,
      contentTextStyle: LrbText.body(14, color: LrbColors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: LrbColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: LrbText.title(28),
      contentTextStyle: LrbText.body(14, color: LrbColors.softText),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: LrbColors.petrol,
        minimumSize: const Size(64, 44),
        textStyle: LrbText.body(14, weight: FontWeight.w700),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? LrbColors.petrol : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: LrbColors.petrol,
    ),
  );
}
