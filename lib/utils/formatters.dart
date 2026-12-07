import 'package:intl/intl.dart';

String formatDayMonth(DateTime date) => DateFormat('dd/MM').format(date);

String formatFullDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

String formatClock(DateTime date) => DateFormat('HH:mm').format(date);

String formatHour(DateTime date) =>
    date.minute == 0
        ? '${date.hour}h'
        : '${date.hour}h${date.minute.toString().padLeft(2, '0')}';

String formatDateTime(DateTime date) =>
    '${formatDayMonth(date)} · ${formatHour(date)}';

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  final last = parts.length > 1 ? parts.last[0] : '';
  return (first + last).toUpperCase();
}

String playersLabel(int count) => count == 1 ? '1 jogador' : '$count jogadores';

String stripScheme(String url) => url.replaceFirst(RegExp(r'^https?://'), '');
