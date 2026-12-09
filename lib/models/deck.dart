import 'package:cloud_firestore/cloud_firestore.dart';

enum DeckSlot {
  lockChip('lock_chip', 'Lock Chip'),
  blade('blade', 'Blade'),
  mainBlade('main_blade', 'Main Blade'),
  overBlade('over_blade', 'Over Blade'),
  metalBlade('metal_blade', 'Metal Blade'),
  assistBlade('assist_blade', 'Assist Blade'),
  ratchet('ratchet', 'Ratchet'),
  bit('bit', 'Bit');

  const DeckSlot(this.key, this.label);

  final String key;
  final String label;

  static DeckSlot? fromKey(String? key) {
    for (final slot in values) {
      if (slot.key == key) return slot;
    }
    return null;
  }
}

enum BeyLine {
  bx('BX', [DeckSlot.blade, DeckSlot.ratchet, DeckSlot.bit]),
  ux('UX', [DeckSlot.blade, DeckSlot.ratchet, DeckSlot.bit]),
  cx('CX', [
    DeckSlot.lockChip,
    DeckSlot.mainBlade,
    DeckSlot.assistBlade,
    DeckSlot.ratchet,
    DeckSlot.bit,
  ]),
  bxPlus('BX+', [DeckSlot.blade, DeckSlot.ratchet, DeckSlot.bit]),
  uxPlus('UX+', [DeckSlot.blade, DeckSlot.bit]),
  cxPlus('CX+', [
    DeckSlot.lockChip,
    DeckSlot.overBlade,
    DeckSlot.metalBlade,
    DeckSlot.assistBlade,
    DeckSlot.ratchet,
    DeckSlot.bit,
  ]);

  const BeyLine(this.label, this.slots);

  final String label;
  final List<DeckSlot> slots;

  bool get hasRatchetAndBit =>
      slots.contains(DeckSlot.ratchet) && slots.contains(DeckSlot.bit);

  static BeyLine? fromLabel(String? label) {
    for (final line in values) {
      if (line.label == label) return line;
    }
    return null;
  }
}

class DeckPart {
  const DeckPart({this.id, required this.name});

  final String? id;
  final String name;

  factory DeckPart.fromMap(Map<dynamic, dynamic> map) =>
      DeckPart(id: map['id'] as String?, name: (map['name'] as String?) ?? '');

  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

class Bey {
  const Bey({
    required this.line,
    this.parts = const {},
    this.integrated = false,
  });

  final BeyLine line;
  final Map<DeckSlot, DeckPart> parts;
  final bool integrated;

  DeckPart? operator [](DeckSlot slot) => parts[slot];

  bool get isComplete => line.slots.every(parts.containsKey);

  int get filled => line.slots.where(parts.containsKey).length;

  Bey withLine(BeyLine next) {
    final kept = {
      for (final entry in parts.entries)
        if (entry.key != DeckSlot.blade && next.slots.contains(entry.key))
          entry.key: entry.value,
    };
    final keepIntegrated = integrated && next.hasRatchetAndBit;
    if (integrated && !keepIntegrated) {
      kept.remove(DeckSlot.ratchet);
      kept.remove(DeckSlot.bit);
    }
    return Bey(line: next, parts: kept, integrated: keepIntegrated);
  }

  Bey withPart(DeckSlot slot, DeckPart part) {
    final next = Map<DeckSlot, DeckPart>.of(parts);
    if (integrated && (slot == DeckSlot.ratchet || slot == DeckSlot.bit)) {
      next.remove(DeckSlot.ratchet);
      next.remove(DeckSlot.bit);
    }
    next[slot] = part;
    return Bey(
      line: line,
      parts: next,
      integrated:
          integrated && slot != DeckSlot.ratchet && slot != DeckSlot.bit,
    );
  }

  Bey withIntegrated(DeckPart part) => Bey(
    line: line,
    parts: {...parts, DeckSlot.ratchet: part, DeckSlot.bit: part},
    integrated: true,
  );

  factory Bey.fromMap(Map<dynamic, dynamic> map) {
    final parts = <DeckSlot, DeckPart>{};
    final raw = (map['parts'] as Map?) ?? const {};
    for (final entry in raw.entries) {
      final slot = DeckSlot.fromKey(entry.key as String?);
      if (slot != null) parts[slot] = DeckPart.fromMap(entry.value as Map);
    }
    return Bey(
      line: BeyLine.fromLabel(map['line'] as String?) ?? BeyLine.bx,
      parts: parts,
      integrated: map['integrated'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
    'line': line.label,
    'parts': {
      for (final slot in line.slots)
        if (parts[slot] != null) slot.key: parts[slot]!.toMap(),
    },
    'integrated': integrated,
  };
}

class Deck {
  const Deck({required this.beys, this.updatedBy, this.updatedAt});

  static const beyCount = 3;

  final List<Bey> beys;
  final String? updatedBy;
  final DateTime? updatedAt;

  static List<Bey> blankBeys() => List.generate(
    beyCount,
    (_) => const Bey(line: BeyLine.bx),
    growable: false,
  );

  static List<Bey> beysFromList(List<dynamic>? raw) => [
    for (final item in (raw ?? const [])) Bey.fromMap(item as Map),
  ];

  static List<Map<String, dynamic>> beysToList(List<Bey> beys) => [
    for (final bey in beys) bey.toMap(),
  ];

  factory Deck.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Deck(
      beys: beysFromList(data['beys'] as List?),
      updatedBy: data['updated_by'] as String?,
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }
}
