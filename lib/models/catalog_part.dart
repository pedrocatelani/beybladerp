import 'package:cloud_firestore/cloud_firestore.dart';

enum CatalogSlot {
  bladeBx('blade_bx', 'Blades BX'),
  bladeUx('blade_ux', 'Blades UX'),
  bladeBxExpand('blade_bx_expand', 'Blades BX Expand'),
  bladeUxExpand('blade_ux_expand', 'Blades UX Expand'),
  bladeCollab('blade_collab', 'Blades Collabs'),
  lockChip('lock_chip', 'Lock Chip'),
  mainBlade('main_blade', 'Main Blades CX'),
  overBlade('over_blade', 'Over Blades CX'),
  metalBlade('metal_blade', 'Metal Blades CX'),
  assistBlade('assist_blade', 'Assist Blade'),
  ratchet('ratchet', 'Ratchets'),
  bit('bit', 'Bits'),
  ratchetBit('ratchet_bit', 'Ratchet Integrated Bit');

  const CatalogSlot(this.key, this.category);

  final String key;
  final String category;

  static CatalogSlot? fromKey(String? key) {
    for (final slot in values) {
      if (slot.key == key) return slot;
    }
    return null;
  }

  static CatalogSlot? fromCategory(String? category) {
    for (final slot in values) {
      if (slot.category == category) return slot;
    }
    return null;
  }
}

class CatalogPart {
  const CatalogPart({
    required this.id,
    required this.name,
    required this.slot,
    this.incompatibleWith = const [],
    this.blocksSlot,
  });

  final String id;
  final String name;
  final CatalogSlot slot;
  final List<String> incompatibleWith;
  final CatalogSlot? blocksSlot;

  static CatalogPart? fromMap(Map<dynamic, dynamic> map) {
    final id = map['id'];
    final name = map['name'];
    final slot = CatalogSlot.fromKey(map['slot'] as String?);
    if (id is! String || name is! String || slot == null) return null;
    return CatalogPart(
      id: id,
      name: name,
      slot: slot,
      incompatibleWith: [
        for (final other in (map['incompatible_with'] as List? ?? const []))
          other as String,
      ],
      blocksSlot: CatalogSlot.fromKey(map['blocks_category'] as String?),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'slot': slot.key,
    if (incompatibleWith.isNotEmpty) 'incompatible_with': incompatibleWith,
    if (blocksSlot != null) 'blocks_category': blocksSlot!.key,
  };
}

class PartCatalog {
  PartCatalog(this.parts, {this.updatedAt})
    : byId = {for (final part in parts) part.id: part};

  static final empty = PartCatalog(const []);

  final List<CatalogPart> parts;
  final DateTime? updatedAt;
  final Map<String, CatalogPart> byId;

  bool get isEmpty => parts.isEmpty;

  List<CatalogPart> inSlots(List<CatalogSlot> slots) =>
      parts.where((part) => slots.contains(part.slot)).toList();

  factory PartCatalog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final parts = <CatalogPart>[];
    for (final raw in (data['parts'] as List? ?? const [])) {
      final part = CatalogPart.fromMap(raw as Map);
      if (part != null) parts.add(part);
    }
    return PartCatalog(
      parts,
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }
}
