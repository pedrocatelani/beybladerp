import '../models/player.dart';
import '../models/tournament.dart';

class NewReportArgs {
  const NewReportArgs(this.tournament, this.players);

  final Tournament tournament;
  final List<Player> players;
}

class MatchArgs {
  const MatchArgs({
    required this.tournament,
    required this.round,
    required this.player1,
    required this.player2,
    required this.judgeEmail,
    required this.judgeName,
  });

  final Tournament tournament;
  final int round;
  final Player player1;
  final Player player2;
  final String judgeEmail;
  final String judgeName;
}

class ReportArgs {
  const ReportArgs({
    required this.tournamentId,
    required this.tournamentName,
    required this.reportId,
  });

  final String tournamentId;
  final String tournamentName;
  final String reportId;
}
