import 'package:flutter/material.dart';

import '../components/bottom_action_bar.dart';
import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/page_title.dart';
import '../components/part_picker_sheet.dart';
import '../components/player_avatar.dart';
import '../components/status_pill.dart';
import '../models/catalog_part.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/catalog_repository.dart';
import '../utils/deck_repository.dart';
import '../utils/deck_rules.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/route_args.dart';

class DeckPage extends StatefulWidget {
  const DeckPage({super.key, required this.args});

  final DeckArgs args;

  @override
  State<DeckPage> createState() => _DeckPageState();
}

class _DeckPageState extends State<DeckPage> {
  final _decks = DeckRepository();
  final _catalogs = CatalogRepository();
  List<Bey> _beys = Deck.blankBeys();
  PartCatalog _catalog = PartCatalog.empty;
  bool _loading = true;
  bool _loadFailed = false;
  bool _refreshing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final deck = await _decks.get(
        widget.args.tournamentId,
        widget.args.player.id,
      );
      var catalog = PartCatalog.empty;
      try {
        catalog = await _catalogs.read();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        if (deck != null && deck.beys.length == Deck.beyCount) {
          _beys = deck.beys;
        }
        _catalog = catalog;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  void _update(int index, Bey bey) => setState(() {
    _beys = [
      for (final (i, current) in _beys.indexed) i == index ? bey : current,
    ];
  });

  Future<void> _pick(int index, DeckSlot slot) async {
    final picked = await pickPart(
      context,
      beys: _beys,
      beyIndex: index,
      slot: slot,
      catalog: _catalog,
    );
    if (picked == null) return;
    final bey = _beys[index];
    _update(
      index,
      picked.integrated
          ? bey.withIntegrated(picked.part)
          : bey.withPart(slot, picked.part),
    );
  }

  Future<void> _refreshCatalog() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final catalog = await _catalogs.refresh(AuthService().currentEmail);
      if (!mounted) return;
      setState(() => _catalog = catalog);
      showMessage(
        context,
        'Catálogo atualizado: ${catalog.parts.length} peças.',
      );
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Não foi possível atualizar o catálogo. O anterior continua valendo.',
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !isDeckValid(_beys, _catalog)) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _decks.save(
        widget.args.tournamentId,
        widget.args.player.id,
        _beys,
        AuthService().currentEmail,
      );
      navigator.pop(true);
      messenger
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('Deck salvo.')));
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Não foi possível salvar o deck.');
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.args.player;
    final issues = validateDeck(_beys, _catalog);
    final missing = _beys.fold<int>(
      0,
      (sum, b) => sum + missingSlots(b).length,
    );
    final valid = !_loading && missing == 0 && issues.isEmpty;
    final footer =
        issues.isNotEmpty
            ? 'Corrija os erros em vermelho para salvar'
            : missing > 0
            ? (missing == 1 ? 'Falta 1 peça' : 'Faltam $missing peças')
            : 'Deck válido · 3 beys sem peças repetidas';

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Transform.translate(
                        offset: const Offset(-10, 0),
                        child: const BackChevron(),
                      ),
                      const StatusPill.admin(),
                    ],
                  ),
                  Text(
                    'DECK CHECK · ${widget.args.tournamentName.toUpperCase()}',
                    style: LrbText.call(
                      11,
                      color: LrbColors.petrol,
                      weight: FontWeight.w500,
                      spacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const PageTitle(title: 'deck do jogador', titleSize: 44),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LrbColors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        PlayerAvatar(
                          name: player.name,
                          userEmail: player.userEmail,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                player.name,
                                overflow: TextOverflow.ellipsis,
                                style: LrbText.body(
                                  16,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '3 beys · nenhuma peça pode repetir',
                                style: LrbText.body(12, color: LrbColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_loadFailed)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            'Não foi possível carregar o deck.',
                            style: LrbText.body(14, color: LrbColors.muted),
                          ),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Tentar de novo'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    for (final (index, bey) in _beys.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _BeyCard(
                          index: index,
                          bey: bey,
                          issues: [
                            for (final issue in issues)
                              if (issue.bey == index) issue,
                          ],
                          onLine: (line) => _update(index, bey.withLine(line)),
                          onSlot: (slot) => _pick(index, slot),
                        ),
                      ),
                    _CatalogBar(
                      catalog: _catalog,
                      refreshing: _refreshing,
                      onRefresh: _refreshCatalog,
                    ),
                  ],
                ],
              ),
            ),
          ),
          BottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    footer,
                    style: LrbText.body(
                      13,
                      color:
                          issues.isNotEmpty
                              ? const Color(0xFFF2B8B5)
                              : LrbColors.mutedOnDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                AccentButton(
                  label: 'Salvar deck',
                  expanded: false,
                  height: 50,
                  fontSize: 20,
                  loading: _saving,
                  onPressed: valid ? _save : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BeyCard extends StatelessWidget {
  const _BeyCard({
    required this.index,
    required this.bey,
    required this.issues,
    required this.onLine,
    required this.onSlot,
  });

  final int index;
  final Bey bey;
  final List<DeckIssue> issues;
  final ValueChanged<BeyLine> onLine;
  final ValueChanged<DeckSlot> onSlot;

  bool _hasIssue(DeckSlot slot) => issues.any(
    (issue) =>
        issue.slot == slot ||
        issue.otherSlot == slot ||
        (bey.integrated &&
            slot == DeckSlot.ratchet &&
            (issue.slot == DeckSlot.bit || issue.otherSlot == DeckSlot.bit)),
  );

  @override
  Widget build(BuildContext context) {
    final slots = [
      for (final slot in bey.line.slots)
        if (!(bey.integrated && slot == DeckSlot.bit)) slot,
    ];
    final hasError = issues.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LrbColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasError ? LrbColors.error : LrbColors.white,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('BEY ${index + 1}', style: LrbText.label()),
              Text(
                bey.isComplete
                    ? 'completo'
                    : '${bey.filled} de ${bey.line.slots.length} peças',
                style: LrbText.body(12, color: LrbColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final line in BeyLine.values)
                _LineChip(
                  label: line.label,
                  selected: line == bey.line,
                  onTap: () => onLine(line),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < slots.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (var j = i; j < i + 2; j++) ...[
                    if (j > i) const SizedBox(width: 8),
                    Expanded(
                      child:
                          j < slots.length
                              ? _SlotTile(
                                label:
                                    bey.integrated &&
                                            slots[j] == DeckSlot.ratchet
                                        ? 'Ratchet + Bit'
                                        : slots[j].label,
                                value: bey[slots[j]]?.name,
                                error: _hasIssue(slots[j]),
                                onTap: () => onSlot(slots[j]),
                              )
                              : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          if (hasError)
            Text(
              issues.first.message,
              style: LrbText.body(
                13,
                color: LrbColors.error,
                weight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _LineChip extends StatelessWidget {
  const _LineChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? LrbColors.petrol : LrbColors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? LrbColors.petrol : LrbColors.border,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: LrbText.body(
              13,
              color: selected ? LrbColors.white : LrbColors.petrol,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.label,
    required this.value,
    required this.error,
    required this.onTap,
  });

  final String label;
  final String? value;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final filled = value != null;
    return Material(
      color:
          error
              ? const Color(0xFFFBE9E7)
              : filled
              ? const Color(0xFFF4F6F5)
              : LrbColors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color:
                  error
                      ? LrbColors.error
                      : filled
                      ? const Color(0xFFF4F6F5)
                      : const Color(0xFF7A8584),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label.toUpperCase(),
                style: LrbText.body(10, color: LrbColors.muted),
              ),
              Text(
                value ?? 'Escolher',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LrbText.body(
                  14,
                  weight: filled ? FontWeight.w600 : FontWeight.w500,
                  color:
                      error
                          ? const Color(0xFF8C1D18)
                          : filled
                          ? LrbColors.text
                          : LrbColors.petrol,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogBar extends StatelessWidget {
  const _CatalogBar({
    required this.catalog,
    required this.refreshing,
    required this.onRefresh,
  });

  final PartCatalog catalog;
  final bool refreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final updated = catalog.updatedAt;
    final text =
        catalog.isEmpty
            ? 'Catálogo da LBB ainda não carregado'
            : 'Peças do catálogo da LBB${updated == null ? '' : ' · atualizado em ${formatFullDate(updated)}'}';
    return Row(
      children: [
        Expanded(
          child: Text(text, style: LrbText.body(12, color: LrbColors.muted)),
        ),
        TextButton.icon(
          onPressed: refreshing ? null : onRefresh,
          icon:
              refreshing
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.sync, size: 18),
          label: const Text('Atualizar catálogo'),
        ),
      ],
    );
  }
}
