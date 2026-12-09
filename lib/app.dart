import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models/tournament.dart';
import 'pages/add_players.dart';
import 'pages/complete_profile.dart';
import 'pages/deck.dart';
import 'pages/login.dart';
import 'pages/match.dart';
import 'pages/new_report.dart';
import 'pages/new_tournament.dart';
import 'pages/profile.dart';
import 'pages/register.dart';
import 'pages/report.dart';
import 'pages/tournament.dart';
import 'pages/tournaments.dart';
import 'theme.dart';
import 'utils/route_args.dart';

class LrbApp extends StatelessWidget {
  const LrbApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BeybladeRP',
      debugShowCheckedModeBanner: false,
      theme: lrbTheme(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: initialRoute,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
  final args = settings.arguments;
  final Widget? page = switch (settings.name) {
    '/login' => const LoginPage(),
    '/register' => const RegisterPage(),
    '/complete-profile' => const CompleteProfilePage(),
    '/tournaments' => const TournamentsPage(),
    '/profile' => const ProfilePage(),
    '/tournament/new' => const NewTournamentPage(),
    '/tournament/edit' when args is Tournament => NewTournamentPage(
      tournament: args,
    ),
    '/tournament' when args is String => TournamentPage(tournamentId: args),
    '/tournament/players' when args is Tournament => AddPlayersPage(
      tournament: args,
    ),
    '/tournament/deck' when args is DeckArgs => DeckPage(args: args),
    '/report/new' when args is NewReportArgs => NewReportPage(args: args),
    '/match' when args is MatchArgs => MatchPage(args: args),
    '/report' when args is ReportArgs => ReportPage(args: args),
    _ => null,
  };
  if (page == null) return null;

  final instant =
      settings.name == '/tournaments' || settings.name == '/profile';
  if (!instant) {
    return MaterialPageRoute(settings: settings, builder: (_) => page);
  }
  return PageRouteBuilder(
    settings: settings,
    pageBuilder: (_, _, _) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}
