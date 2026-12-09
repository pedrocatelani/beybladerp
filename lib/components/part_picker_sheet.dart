import 'package:flutter/material.dart';

import '../models/catalog_part.dart';
import '../models/deck.dart';
import '../theme.dart';
import '../utils/deck_rules.dart';

class PickedPart {
  const PickedPart(this.part, {this.integrated = false});

  final DeckPart part;
  final bool integrated;
}

Future<PickedPart?> pickPart(
  BuildContext context, {
  required List<Bey> beys,
  required int beyIndex,
  required DeckSlot slot,
  required PartCatalog catalog,
}) => showModalBottomSheet<PickedPart>(
  context: context,
  isScrollControlled: true,
  backgroundColor: LrbColors.paper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder:
      (context) => _PartPickerSheet(
        beys: beys,
        beyIndex: beyIndex,
        slot: slot,
        catalog: catalog,
      ),
);

class _PartPickerSheet extends StatefulWidget {
  const _PartPickerSheet({
    required this.beys,
    required this.beyIndex,
    required this.slot,
    required this.catalog,
  });

  final List<Bey> beys;
  final int beyIndex;
  final DeckSlot slot;
  final PartCatalog catalog;

  @override
  State<_PartPickerSheet> createState() => _PartPickerSheetState();
}

class _PartPickerSheetState extends State<_PartPickerSheet> {
  String _query = '';

  Bey get _bey => widget.beys[widget.beyIndex];

  List<_Row> _rows(List<CatalogSlot> slots, {required bool integrated}) {
    final query = normalizePartName(_query);
    final current = integrated ? _bey[DeckSlot.ratchet] : _bey[widget.slot];
    final currentIntegrated = _bey.integrated;
    return [
      for (final part in widget.catalog.inSlots(slots))
        if (normalizePartName(part.name).contains(query))
          _Row(
            part: DeckPart(id: part.id, name: part.name),
            integrated: integrated,
            selected:
                current != null &&
                currentIntegrated == integrated &&
                (current.id == part.id ||
                    normalizePartName(current.name) ==
                        normalizePartName(part.name)),
            conflict: partConflict(
              beys: widget.beys,
              beyIndex: widget.beyIndex,
              slot: widget.slot,
              part: DeckPart(id: part.id, name: part.name),
              catalog: widget.catalog,
              integrated: integrated,
            ),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final slot = widget.slot;
    final line = _bey.line;
    final plain = _rows(catalogSlotsFor(line, slot), integrated: false);
    final integrated =
        slot == DeckSlot.ratchet && canUseIntegrated(line)
            ? _rows(const [CatalogSlot.ratchetBit], integrated: true)
            : const <_Row>[];
    final text = _query.trim();
    final exact = [
      ...plain,
      ...integrated,
    ].any((row) => normalizePartName(row.part.name) == normalizePartName(text));
    final height = MediaQuery.of(context).size.height * 0.85;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BEY ${widget.beyIndex + 1} · ${line.label}',
                          style: LrbText.call(
                            11,
                            color: LrbColors.petrol,
                            weight: FontWeight.w500,
                            spacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'escolher ${slot.label.toLowerCase()}',
                          style: LrbText.title(30),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                style: LrbText.body(15),
                decoration: InputDecoration(
                  hintText: 'Buscar peça',
                  filled: true,
                  fillColor: LrbColors.white,
                  prefixIcon: const Icon(Icons.search, color: LrbColors.muted),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LrbColors.border,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    if (widget.catalog.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'O catálogo está vazio. Atualize o catálogo na tela do deck ou digite o nome da peça.',
                          style: LrbText.body(13, color: LrbColors.muted),
                        ),
                      ),
                    if (plain.isNotEmpty) ...[
                      _Section('${slot.label}s'.toUpperCase()),
                      for (final row in plain) _PartTile(row: row),
                    ],
                    if (integrated.isNotEmpty) ...[
                      const _Section('INTEGRADOS COM BIT'),
                      for (final row in integrated) _PartTile(row: row),
                    ],
                    if (text.isNotEmpty && !exact)
                      _FreeTextTile(text: text, slot: slot),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row {
  const _Row({
    required this.part,
    required this.integrated,
    required this.selected,
    required this.conflict,
  });

  final DeckPart part;
  final bool integrated;
  final bool selected;
  final PartConflict? conflict;
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
    child: Text(
      title,
      style: LrbText.label(color: LrbColors.muted).copyWith(letterSpacing: 1.8),
    ),
  );
}

class _PartTile extends StatelessWidget {
  const _PartTile({required this.row});

  final _Row row;

  @override
  Widget build(BuildContext context) {
    final disabled = row.conflict != null;
    final selected = row.selected && !disabled;
    final note =
        disabled
            ? row.conflict!.label
            : row.integrated
            ? 'Ocupa ratchet e bit'
            : selected
            ? 'Selecionado'
            : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color:
            selected
                ? LrbColors.petrol
                : disabled
                ? const Color(0xFFF1F2F1)
                : LrbColors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap:
              disabled
                  ? null
                  : () => Navigator.pop(
                    context,
                    PickedPart(row.part, integrated: row.integrated),
                  ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    row.part.name,
                    style: LrbText.body(
                      15,
                      weight: FontWeight.w600,
                      color:
                          selected
                              ? LrbColors.white
                              : disabled
                              ? const Color(0xFF7A8584)
                              : LrbColors.text,
                    ),
                  ),
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    style: LrbText.body(
                      12,
                      color:
                          selected
                              ? LrbColors.tealOnPetrol
                              : disabled
                              ? const Color(0xFF8C1D18)
                              : LrbColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FreeTextTile extends StatelessWidget {
  const _FreeTextTile({required this.text, required this.slot});

  final String text;
  final DeckSlot slot;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.pop(context, PickedPart(DeckPart(name: text))),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LrbColors.petrol, width: 1.5),
        ),
        child: Row(
          children: [
            const Icon(Icons.edit_outlined, color: LrbColors.petrol),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Não achou? Usar "$text" como texto livre',
                    style: LrbText.body(14, weight: FontWeight.w700),
                  ),
                  Text(
                    'Para peças lançadas depois da última atualização.',
                    style: LrbText.body(12, color: LrbColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
