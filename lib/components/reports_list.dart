import 'package:flutter/material.dart';

import '../models/report.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../utils/report_repository.dart';
import 'status_pill.dart';

class ReportsList extends StatefulWidget {
  const ReportsList({
    super.key,
    required this.tournamentId,
    required this.newCount,
    required this.onOpen,
  });

  final String tournamentId;
  final int newCount;
  final void Function(Report report) onOpen;

  @override
  State<ReportsList> createState() => _ReportsListState();
}

class _ReportsListState extends State<ReportsList> {
  final _repository = ReportRepository();
  static const _filters = <(String, String?)>[
    ('Todos', null),
    ('Novos', 'new'),
    ('Lançados', 'posted'),
  ];
  int _filter = 0;
  late Stream<List<Report>> _stream = _build();

  Stream<List<Report>> _build() =>
      _repository.watch(widget.tournamentId, status: _filters[_filter].$2);

  void _select(int index) => setState(() {
    _filter = index;
    _stream = _build();
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilterBar(
          labels: [
            for (final (index, filter) in _filters.indexed)
              index == 1 && widget.newCount > 0
                  ? '${filter.$1} (${widget.newCount})'
                  : filter.$1,
          ],
          selected: _filter,
          onSelect: _select,
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<Report>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _Empty('Não foi possível carregar os reports.');
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final reports = snapshot.data!;
            if (reports.isEmpty) return const _Empty('Nenhum report por aqui.');
            return Column(
              children: [
                for (final report in reports)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReportCard(
                      report: report,
                      onTap: () => widget.onOpen(report),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: LrbColors.border, width: 1.5),
    ),
    child: Row(
      children: [
        for (final (index, label) in labels.indexed)
          Expanded(
            child: Material(
              color: index == selected ? LrbColors.petrol : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => onSelect(index),
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LrbText.body(
                      13,
                      color:
                          index == selected ? LrbColors.white : LrbColors.text,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final created = report.createdAt;
    final meta = [
      'Juiz: ${report.judgeName}',
      if (created != null)
        '${formatDayMonth(created)} às ${formatClock(created)}',
    ].join(' · ');
    return Material(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: report.isPosted ? LrbColors.cardBorder : LrbColors.petrol,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('RODADA ${report.round}', style: LrbText.label()),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (report.deckCheck?.anyFlagged == true) ...[
                        const StatusPill.deckDiverged(),
                        const SizedBox(width: 6),
                      ],
                      report.isPosted
                          ? const StatusPill.posted()
                          : const StatusPill.isNew(),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                report.summary,
                style: LrbText.title(22, weight: FontWeight.w800, height: 1.05),
              ),
              const SizedBox(height: 6),
              Text(meta, style: LrbText.body(12, color: LrbColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: Text(text, style: LrbText.body(14, color: LrbColors.muted)),
    ),
  );
}
