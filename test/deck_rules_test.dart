import 'dart:convert';
import 'dart:io';

import 'package:beybladerp/models/catalog_part.dart';
import 'package:beybladerp/models/deck.dart';
import 'package:beybladerp/models/report.dart';
import 'package:beybladerp/utils/catalog_repository.dart';
import 'package:beybladerp/utils/deck_rules.dart';
import 'package:beybladerp/utils/match_score.dart';
import 'package:flutter_test/flutter_test.dart';

DeckPart p(String name, [String? id]) => DeckPart(id: id, name: name);

Bey bx(String blade, String ratchet, String bit) => Bey(
  line: BeyLine.bx,
  parts: {
    DeckSlot.blade: p(blade),
    DeckSlot.ratchet: p(ratchet),
    DeckSlot.bit: p(bit),
  },
);

Bey cx({
  String lock = 'Dran',
  String main = 'Blast',
  String assist = 'Assault',
  String ratchet = '3-60',
  String bit = 'Flat',
}) => Bey(
  line: BeyLine.cx,
  parts: {
    DeckSlot.lockChip: p(lock),
    DeckSlot.mainBlade: p(main),
    DeckSlot.assistBlade: p(assist),
    DeckSlot.ratchet: p(ratchet),
    DeckSlot.bit: p(bit),
  },
);

Bey turbo(
  String name, {
  BeyLine line = BeyLine.bx,
  String blade = 'Wizard Rod',
}) =>
    Bey(line: line, parts: {DeckSlot.blade: p(blade)}).withIntegrated(p(name));

void main() {
  final empty = PartCatalog.empty;

  late PartCatalog catalog;
  late List<CatalogPart> parsed;
  setUpAll(() {
    final json = jsonDecode(
      File('test/fixtures/lbb_parts_sample.json').readAsStringSync(),
    );
    parsed = parseLbbCatalog(json);
    catalog = PartCatalog(parsed);
  });

  CatalogPart find(String name) =>
      parsed.firstWhere((part) => part.name == name);

  group('filtro do catálogo', () {
    test('mantém só as categorias da geração X publicadas', () {
      final names = parsed.map((part) => part.name).toList();
      expect(names, contains('Dran Sword'));
      expect(names, contains('Turbo'));
      expect(names, isNot(contains('Peça Oculta')));
      expect(names, isNot(contains('BT-PRD-077602-01')));
      expect(
        parsed.where((part) => part.name == 'Operate'),
        hasLength(1),
        reason: 'o Operate de Drivers (Burst) fica de fora',
      );
      expect(find('Operate').slot, CatalogSlot.ratchetBit);
    });

    test('deduplica por categoria e nome normalizado, preferindo line', () {
      final flats = parsed.where(
        (part) =>
            part.slot == CatalogSlot.bit && part.name.toLowerCase() == 'flat',
      );
      expect(flats, hasLength(1));
      expect(flats.single.id, 'dup1');
    });

    test('collabs entram como blade próprio e regras são traduzidas', () {
      expect(
        parsed.where((part) => part.slot == CatalogSlot.bladeCollab),
        isNotEmpty,
      );
      expect(find('Gravity').incompatibleWith, [find('Eclipse').id]);
      expect(find('Hells Nether').blocksSlot, CatalogSlot.ratchet);
      expect(find('Cutter Shinobi').blocksSlot, CatalogSlot.ratchetBit);
      expect(find('Eclipse').slot, CatalogSlot.mainBlade);
    });

    test('serializa e lê de volta', () {
      final restored = CatalogPart.fromMap(find('Gravity').toMap())!;
      expect(restored.slot, CatalogSlot.assistBlade);
      expect(restored.incompatibleWith, find('Gravity').incompatibleWith);
    });

    test('rejeita resposta sem data', () {
      expect(() => parseLbbCatalog({'x': 1}), throwsFormatException);
    });
  });

  group('completude por tipo', () {
    test('cada tipo pede suas peças', () {
      expect(BeyLine.bx.slots, hasLength(3));
      expect(BeyLine.uxPlus.slots, [DeckSlot.blade, DeckSlot.bit]);
      expect(BeyLine.cx.slots, hasLength(5));
      expect(BeyLine.cxPlus.slots, hasLength(6));
      expect(bx('Dran Sword', '3-60', 'Flat').isComplete, isTrue);
      expect(const Bey(line: BeyLine.bx).isComplete, isFalse);
      expect(
        Bey(
          line: BeyLine.uxPlus,
          parts: {
            DeckSlot.blade: p('Cutter Shinobi'),
            DeckSlot.bit: p('Gear Flat'),
          },
        ).isComplete,
        isTrue,
      );
      expect(
        missingSlots(
          Bey(
            line: BeyLine.cx,
            parts: cx().parts..remove(DeckSlot.assistBlade),
          ),
        ),
        [DeckSlot.assistBlade],
      );
    });

    test('Turbo completa ratchet e bit', () {
      expect(turbo('Turbo').isComplete, isTrue);
    });

    test('deck exige 3 beys completos e sem erros', () {
      final beys = [
        bx('Dran Sword', '3-60', 'Flat'),
        cx(ratchet: '4-80', bit: 'Ball'),
        turbo('Turbo', blade: 'Wizard Rod'),
      ];
      expect(isDeckValid(beys, empty), isTrue);
      expect(isDeckValid(beys.take(2).toList(), empty), isFalse);
      expect(
        isDeckValid([...beys.take(2), const Bey(line: BeyLine.bx)], empty),
        isFalse,
      );
    });
  });

  group('peças repetidas', () {
    test('mesma peça em dois beys', () {
      final issues = validateDeck([
        bx('Dran Sword', '3-60', 'Flat'),
        bx('Wizard Rod', '5-70', 'Ball'),
        bx('Hells Scythe', '3-60', 'Taper'),
      ], empty);
      expect(issues, hasLength(1));
      expect(issues.single.kind, DeckIssueKind.duplicate);
      expect(issues.single.bey, 2);
      expect(issues.single.slot, DeckSlot.ratchet);
      expect(issues.single.otherBey, 0);
      expect(issues.single.message, '3-60 já está no Bey 1');
    });

    test('ignora maiúsculas e espaços', () {
      final issues = validateDeck([
        bx('Dran Sword', '3-60', 'Flat'),
        bx('dransword', '5-70', 'Ball'),
        cx(ratchet: '4-80', bit: 'Gear Flat'),
      ], empty);
      expect(issues.map((i) => i.slot), [DeckSlot.blade]);
    });

    test('Lock Chip também não repete', () {
      final issues = validateDeck([
        cx(lock: 'Dran'),
        cx(
          lock: ' DRAN ',
          main: 'Eclipse',
          assist: 'Heavy',
          ratchet: '4-80',
          bit: 'Ball',
        ),
        bx('Wizard Rod', '5-70', 'Taper'),
      ], empty);
      expect(issues.single.slot, DeckSlot.lockChip);
      expect(issues.single.bey, 1);
    });

    test('mesmo nome em papéis diferentes não conta', () {
      expect(
        validateDeck([
          bx('Dran Sword', '3-60', 'Flat'),
          bx('Wizard Rod', 'Flat', '3-60'),
          bx('Hells Scythe', '4-80', 'Taper'),
        ], empty),
        isEmpty,
      );
    });

    test('Turbo repetido conta como ratchet e bit, uma vez só', () {
      final issues = validateDeck([
        turbo('Turbo', blade: 'Dran Sword'),
        turbo('Turbo', blade: 'Wizard Rod'),
        bx('Hells Scythe', '4-80', 'Taper'),
      ], empty);
      expect(issues, hasLength(1));
      expect(issues.single.slot, DeckSlot.ratchet);
      expect(issues.single.bey, 1);
    });

    test('Turbo contra bit repetido', () {
      final issues = validateDeck([
        turbo('Turbo', blade: 'Dran Sword'),
        bx('Wizard Rod', '5-70', 'Turbo'),
        bx('Hells Scythe', '4-80', 'Taper'),
      ], empty);
      expect(issues.single.slot, DeckSlot.bit);
      expect(issues.single.bey, 1);
    });
  });

  group('compatibilidade', () {
    Bey gravityEclipse(PartCatalog c, {required bool eclipseFirst}) => Bey(
      line: BeyLine.cx,
      parts: {
        DeckSlot.lockChip: p('Dran', find('Dran').id),
        DeckSlot.mainBlade: p('Eclipse', find('Eclipse').id),
        DeckSlot.assistBlade: p('Gravity', find('Gravity').id),
        DeckSlot.ratchet: p('3-60'),
        DeckSlot.bit: p('Flat'),
      },
    );

    test('Gravity x Eclipse com regra só em Gravity', () {
      final issues = beyCompatibilityIssues(
        gravityEclipse(catalog, eclipseFirst: true),
        0,
        catalog,
      );
      expect(issues, hasLength(1));
      expect(issues.single.kind, DeckIssueKind.incompatible);
      expect(issues.single.message, contains('não combina com'));
    });

    test('regra só no outro sentido também vale', () {
      final reversed = PartCatalog([
        CatalogPart(id: 'a', name: 'Gravity', slot: CatalogSlot.assistBlade),
        const CatalogPart(
          id: 'e',
          name: 'Eclipse',
          slot: CatalogSlot.mainBlade,
          incompatibleWith: ['a'],
        ),
      ]);
      final bey = Bey(
        line: BeyLine.cx,
        parts: {
          DeckSlot.mainBlade: p('Eclipse', 'e'),
          DeckSlot.assistBlade: p('Gravity', 'a'),
        },
      );
      expect(beyCompatibilityIssues(bey, 0, reversed), hasLength(1));
    });

    test('peças incompatíveis em beys diferentes não geram erro', () {
      final deck = [
        cx(main: 'Eclipse'),
        cx(lock: 'Pegasus', assist: 'Gravity', ratchet: '4-80', bit: 'Ball'),
      ];
      final withIds = [
        deck[0].withPart(DeckSlot.mainBlade, p('Eclipse', find('Eclipse').id)),
        deck[1].withPart(
          DeckSlot.assistBlade,
          p('Gravity', find('Gravity').id),
        ),
      ];
      expect(validateDeck(withIds, catalog), isEmpty);
    });

    test('peça texto livre não tem regras', () {
      final bey = cx(main: 'Eclipse', assist: 'Gravity');
      expect(beyCompatibilityIssues(bey, 0, catalog), isEmpty);
    });

    test('blocks_category impede ratchet integrado', () {
      final rules = PartCatalog([
        const CatalogPart(
          id: 'v',
          name: 'Rampart Aegis',
          slot: CatalogSlot.bladeBx,
          blocksSlot: CatalogSlot.ratchetBit,
        ),
      ]);
      final blocked = turbo('Turbo', blade: 'Rampart Aegis')
          .withPart(DeckSlot.blade, p('Rampart Aegis', 'v'))
          .withIntegrated(p('Turbo'));
      expect(beyCompatibilityIssues(blocked, 0, rules), hasLength(1));
      final fine = bx(
        'x',
        '3-60',
        'Flat',
      ).withPart(DeckSlot.blade, p('Rampart Aegis', 'v'));
      expect(beyCompatibilityIssues(fine, 0, rules), isEmpty);
    });

    test('blocks_category de Ratchets impede ratchet comum', () {
      final rules = PartCatalog([
        const CatalogPart(
          id: 'h',
          name: 'Hells Nether',
          slot: CatalogSlot.bladeBx,
          blocksSlot: CatalogSlot.ratchet,
        ),
      ]);
      final bey = bx(
        'x',
        '3-60',
        'Flat',
      ).withPart(DeckSlot.blade, p('Hells Nether', 'h'));
      expect(beyCompatibilityIssues(bey, 0, rules), hasLength(1));
    });

    test(
      'Cutter Shinobi (UX+) com Turbo seria bloqueado se houvesse ratchet',
      () {
        final bey = Bey(
          line: BeyLine.bxPlus,
          parts: {
            DeckSlot.blade: p('Cutter Shinobi', find('Cutter Shinobi').id),
          },
        ).withIntegrated(p('Turbo', find('Turbo').id));
        expect(beyCompatibilityIssues(bey, 0, catalog), isNotEmpty);
      },
    );

    test('folha de escolha: usada em outro bey e incompatível', () {
      final beys = [
        bx('Dran Sword', '3-60', 'Flat'),
        Bey(
          line: BeyLine.cx,
          parts: {DeckSlot.mainBlade: p('Eclipse', find('Eclipse').id)},
        ),
        const Bey(line: BeyLine.bx),
      ];
      final used = partConflict(
        beys: beys,
        beyIndex: 2,
        slot: DeckSlot.ratchet,
        part: p('3-60'),
        catalog: catalog,
      );
      expect(used?.label, 'No Bey 1');
      final gravity = partConflict(
        beys: beys,
        beyIndex: 1,
        slot: DeckSlot.assistBlade,
        part: p('Gravity', find('Gravity').id),
        catalog: catalog,
      );
      expect(gravity?.label, 'Incompatível com Eclipse');
      expect(
        partConflict(
          beys: beys,
          beyIndex: 2,
          slot: DeckSlot.ratchet,
          part: p('3-80'),
          catalog: catalog,
        ),
        isNull,
      );
      expect(
        partConflict(
          beys: [turbo('Turbo'), ...beys.skip(1)],
          beyIndex: 2,
          slot: DeckSlot.ratchet,
          part: p('Turbo'),
          catalog: catalog,
          integrated: true,
        )?.label,
        'No Bey 1',
      );
    });
  });

  group('troca de tipo', () {
    test('mantém peças em comum, menos a Blade', () {
      final complete = cx();
      final next = complete.withLine(BeyLine.cxPlus);
      expect(next.line, BeyLine.cxPlus);
      expect(next[DeckSlot.lockChip]?.name, 'Dran');
      expect(next[DeckSlot.assistBlade]?.name, 'Assault');
      expect(next[DeckSlot.ratchet]?.name, '3-60');
      expect(next[DeckSlot.bit]?.name, 'Flat');
      expect(next[DeckSlot.overBlade], isNull);
      expect(next[DeckSlot.metalBlade], isNull);
      expect(next[DeckSlot.mainBlade], isNull);
      expect(next.isComplete, isFalse);
    });

    test('BX para UX perde a blade e mantém ratchet e bit', () {
      final next = bx('Dran Sword', '3-60', 'Flat').withLine(BeyLine.ux);
      expect(next[DeckSlot.blade], isNull);
      expect(next[DeckSlot.ratchet]?.name, '3-60');
      expect(next[DeckSlot.bit]?.name, 'Flat');
    });

    test('integrado sobrevive onde há ratchet e bit e some no UX+', () {
      final integrated = turbo('Turbo');
      expect(integrated.withLine(BeyLine.bxPlus).integrated, isTrue);
      final uxPlus = integrated.withLine(BeyLine.uxPlus);
      expect(uxPlus.integrated, isFalse);
      expect(uxPlus[DeckSlot.bit], isNull);
    });

    test('trocar o ratchet desfaz o integrado', () {
      final next = turbo('Turbo').withPart(DeckSlot.ratchet, p('3-60'));
      expect(next.integrated, isFalse);
      expect(next[DeckSlot.bit], isNull);
    });

    test('serializa e lê de volta', () {
      final bey = turbo('Turbo', line: BeyLine.cx);
      final restored = Bey.fromMap(bey.toMap());
      expect(restored.line, BeyLine.cx);
      expect(restored.integrated, isTrue);
      expect(restored[DeckSlot.bit]?.name, 'Turbo');
      expect(restored[DeckSlot.bit]?.id, isNull);
    });
  });

  group('status do deck', () {
    final deck = Deck(
      beys: Deck.blankBeys(),
      updatedAt: DateTime(2026, 12, 9, 10),
    );

    Report report(DateTime createdAt, {bool flagged = true}) => Report(
      id: 'r',
      round: 1,
      player1: 'A',
      player2: 'B',
      judgeName: 'J',
      isPosted: false,
      postedBy: null,
      postedAt: null,
      createdAt: createdAt,
      state: MatchState.fromEvents(const []),
      player1Id: 'a',
      player2Id: 'b',
      deckCheck: ReportDeckCheck(
        p1: PlayerDeckCheck(flagged: false, deck: const []),
        p2: PlayerDeckCheck(flagged: flagged, deck: const []),
      ),
    );

    test('sem deck', () {
      expect(deckStatusOf('b', null, const []), DeckStatus.missing);
    });

    test('ok sem divergência posterior', () {
      expect(deckStatusOf('b', deck, const []), DeckStatus.ok);
      expect(
        deckStatusOf('b', deck, [
          report(DateTime(2026, 12, 9, 11), flagged: false),
        ]),
        DeckStatus.ok,
      );
      expect(
        deckStatusOf('a', deck, [report(DateTime(2026, 12, 9, 11))]),
        DeckStatus.ok,
      );
    });

    test('refazer quando há divergência depois do deck', () {
      expect(
        deckStatusOf('b', deck, [report(DateTime(2026, 12, 9, 11))]),
        DeckStatus.redo,
      );
    });

    test('divergência anterior ao deck é limpa', () {
      expect(
        deckStatusOf('b', deck, [report(DateTime(2026, 12, 9, 9))]),
        DeckStatus.ok,
      );
    });
  });
}
