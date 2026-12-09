import '../models/catalog_part.dart';
import '../models/deck.dart';
import '../models/report.dart';

enum DeckIssueKind { duplicate, incompatible }

class DeckIssue {
  const DeckIssue({
    required this.kind,
    required this.bey,
    required this.slot,
    required this.partName,
    this.otherBey,
    this.otherSlot,
    this.otherName,
  });

  final DeckIssueKind kind;
  final int bey;
  final DeckSlot slot;
  final String partName;
  final int? otherBey;
  final DeckSlot? otherSlot;
  final String? otherName;

  String get message =>
      kind == DeckIssueKind.duplicate
          ? '$partName já está no Bey ${otherBey! + 1}'
          : '$partName não combina com $otherName';
}

String normalizePartName(String name) =>
    name.replaceAll(RegExp(r'\s+'), '').toLowerCase();

List<CatalogSlot> catalogSlotsFor(BeyLine line, DeckSlot slot) =>
    switch (slot) {
      DeckSlot.blade => switch (line) {
        BeyLine.bx => const [CatalogSlot.bladeBx, CatalogSlot.bladeCollab],
        BeyLine.ux => const [CatalogSlot.bladeUx, CatalogSlot.bladeCollab],
        BeyLine.bxPlus => const [CatalogSlot.bladeBxExpand],
        BeyLine.uxPlus => const [CatalogSlot.bladeUxExpand],
        _ => const [],
      },
      DeckSlot.lockChip => const [CatalogSlot.lockChip],
      DeckSlot.mainBlade => const [CatalogSlot.mainBlade],
      DeckSlot.overBlade => const [CatalogSlot.overBlade],
      DeckSlot.metalBlade => const [CatalogSlot.metalBlade],
      DeckSlot.assistBlade => const [CatalogSlot.assistBlade],
      DeckSlot.ratchet => const [CatalogSlot.ratchet],
      DeckSlot.bit => const [CatalogSlot.bit],
    };

bool canUseIntegrated(BeyLine line) => line.hasRatchetAndBit;

List<DeckSlot> missingSlots(Bey bey) => [
  for (final slot in bey.line.slots)
    if (bey[slot] == null) slot,
];

List<(DeckSlot, DeckPart)> _partsInCatalogSlot(Bey bey, CatalogSlot slot) {
  DeckPart? at(DeckSlot s) => bey[s];
  List<(DeckSlot, DeckPart)> one(DeckSlot s) => [
    if (at(s) != null) (s, at(s)!),
  ];
  return switch (slot) {
    CatalogSlot.ratchetBit => bey.integrated ? one(DeckSlot.ratchet) : const [],
    CatalogSlot.ratchet => bey.integrated ? const [] : one(DeckSlot.ratchet),
    CatalogSlot.bit => bey.integrated ? const [] : one(DeckSlot.bit),
    CatalogSlot.lockChip => one(DeckSlot.lockChip),
    CatalogSlot.mainBlade => one(DeckSlot.mainBlade),
    CatalogSlot.overBlade => one(DeckSlot.overBlade),
    CatalogSlot.metalBlade => one(DeckSlot.metalBlade),
    CatalogSlot.assistBlade => one(DeckSlot.assistBlade),
    _ => one(DeckSlot.blade),
  };
}

List<DeckIssue> beyCompatibilityIssues(
  Bey bey,
  int beyIndex,
  PartCatalog catalog,
) {
  final entries = <(DeckSlot, DeckPart)>[];
  for (final slot in bey.line.slots) {
    final part = bey[slot];
    if (part == null) continue;
    if (bey.integrated && slot == DeckSlot.bit) continue;
    entries.add((slot, part));
  }
  final issues = <DeckIssue>[];
  final reported = <String>{};

  void add((DeckSlot, DeckPart) first, (DeckSlot, DeckPart) second) {
    final key = '${first.$1.key}|${second.$1.key}';
    final reverse = '${second.$1.key}|${first.$1.key}';
    if (reported.contains(key) || reported.contains(reverse)) return;
    reported.add(key);
    issues.add(
      DeckIssue(
        kind: DeckIssueKind.incompatible,
        bey: beyIndex,
        slot: second.$1,
        partName: second.$2.name,
        otherSlot: first.$1,
        otherName: first.$2.name,
      ),
    );
  }

  for (final a in entries) {
    final info = a.$2.id == null ? null : catalog.byId[a.$2.id];
    if (info == null) continue;
    for (final b in entries) {
      if (a.$1 == b.$1) continue;
      if (b.$2.id != null && info.incompatibleWith.contains(b.$2.id)) {
        add(a, b);
      }
    }
    final blocked = info.blocksSlot;
    if (blocked != null) {
      for (final b in _partsInCatalogSlot(bey, blocked)) {
        if (b.$1 != a.$1) add(a, b);
      }
    }
  }
  return issues;
}

List<DeckIssue> validateDeck(List<Bey> beys, PartCatalog catalog) {
  final issues = <DeckIssue>[];
  final seen = <String, int>{};
  final names = <String, String>{};
  for (final (index, bey) in beys.indexed) {
    for (final slot in bey.line.slots) {
      final part = bey[slot];
      if (part == null || part.name.trim().isEmpty) continue;
      final key = '${slot.key}|${normalizePartName(part.name)}';
      final first = seen[key];
      if (first == null) {
        seen[key] = index;
        names[key] = part.name;
      } else if (first != index) {
        if (bey.integrated && slot == DeckSlot.bit) {
          final ratchetKey =
              '${DeckSlot.ratchet.key}|${normalizePartName(part.name)}';
          if (seen[ratchetKey] != null && seen[ratchetKey] != index) continue;
        }
        issues.add(
          DeckIssue(
            kind: DeckIssueKind.duplicate,
            bey: index,
            slot: slot,
            partName: part.name,
            otherBey: first,
          ),
        );
      }
    }
    issues.addAll(beyCompatibilityIssues(bey, index, catalog));
  }
  return issues;
}

bool isDeckValid(List<Bey> beys, PartCatalog catalog) =>
    beys.length == Deck.beyCount &&
    beys.every((bey) => bey.isComplete) &&
    validateDeck(beys, catalog).isEmpty;

class PartConflict {
  const PartConflict.usedInBey(int bey)
    : usedInBey = bey,
      incompatibleWith = null;

  const PartConflict.incompatible(String name)
    : usedInBey = null,
      incompatibleWith = name;

  final int? usedInBey;
  final String? incompatibleWith;

  String get label =>
      usedInBey != null
          ? 'No Bey ${usedInBey! + 1}'
          : 'Incompatível com $incompatibleWith';
}

PartConflict? partConflict({
  required List<Bey> beys,
  required int beyIndex,
  required DeckSlot slot,
  required DeckPart part,
  required PartCatalog catalog,
  bool integrated = false,
}) {
  final roles = integrated ? [DeckSlot.ratchet, DeckSlot.bit] : [slot];
  final wanted = normalizePartName(part.name);
  for (final (index, other) in beys.indexed) {
    if (index == beyIndex) continue;
    for (final role in roles) {
      final existing = other[role];
      if (existing != null && normalizePartName(existing.name) == wanted) {
        return PartConflict.usedInBey(index);
      }
    }
  }
  final current = beys[beyIndex];
  final candidate =
      integrated ? current.withIntegrated(part) : current.withPart(slot, part);
  for (final issue in beyCompatibilityIssues(candidate, beyIndex, catalog)) {
    if (roles.contains(issue.slot) && issue.otherName != null) {
      return PartConflict.incompatible(issue.otherName!);
    }
    if (issue.otherSlot != null && roles.contains(issue.otherSlot)) {
      return PartConflict.incompatible(issue.partName);
    }
  }
  return null;
}

enum DeckStatus { ok, missing, redo }

DeckStatus deckStatusOf(String playerId, Deck? deck, List<Report> reports) {
  if (deck == null) return DeckStatus.missing;
  final updated = deck.updatedAt;
  if (updated == null) return DeckStatus.ok;
  for (final report in reports) {
    final created = report.createdAt;
    if (created != null &&
        created.isAfter(updated) &&
        report.flaggedPlayerIds.contains(playerId)) {
      return DeckStatus.redo;
    }
  }
  return DeckStatus.ok;
}
