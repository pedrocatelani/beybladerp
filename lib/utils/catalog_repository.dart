import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../models/catalog_part.dart';
import 'deck_rules.dart';

const lbbPartsUrl = 'https://lbboficial.com/api/catalog/parts';
const _ignoredNames = {'BT-PRD-077602-01'};

List<CatalogPart> parseLbbCatalog(Object? json) {
  final data = json is Map ? json['data'] : null;
  if (data is! List) throw const FormatException('Catálogo inválido');
  final chosen = <String, Map<dynamic, dynamic>>{};
  final order = <String>[];
  for (final raw in data) {
    if (raw is! Map) continue;
    final slot = CatalogSlot.fromCategory(raw['category'] as String?);
    final name = (raw['name'] as String?)?.trim() ?? '';
    final id = raw['id'];
    if (slot == null || id is! String || name.isEmpty) continue;
    if (raw['published'] == false || _ignoredNames.contains(name)) continue;
    final key = '${slot.key}|${normalizePartName(name)}';
    final current = chosen[key];
    if (current == null) {
      order.add(key);
      chosen[key] = raw;
    } else if (!_hasLine(current) && _hasLine(raw)) {
      chosen[key] = raw;
    }
  }
  return [for (final key in order) _toPart(chosen[key]!, key.split('|').first)];
}

bool _hasLine(Map<dynamic, dynamic> raw) =>
    ((raw['line'] as String?) ?? '').trim().isNotEmpty;

CatalogPart _toPart(Map<dynamic, dynamic> raw, String slotKey) {
  final blocks = raw['blocksCategory'];
  return CatalogPart(
    id: raw['id'] as String,
    name: (raw['name'] as String).trim(),
    slot: CatalogSlot.fromKey(slotKey)!,
    incompatibleWith: [
      for (final other in (raw['incompatibleWith'] as List? ?? const []))
        if (other is String) other,
    ],
    blocksSlot: blocks is String ? CatalogSlot.fromCategory(blocks) : null,
  );
}

class CatalogRepository {
  CatalogRepository({FirebaseFirestore? firestore, http.Client? client})
    : _doc = (firestore ?? FirebaseFirestore.instance)
          .collection('catalog')
          .doc('beyblade_x'),
      _client = client;

  final DocumentReference<Map<String, dynamic>> _doc;
  final http.Client? _client;

  Future<PartCatalog> read() async {
    final snapshot = await _doc.get();
    if (!snapshot.exists) return PartCatalog.empty;
    return PartCatalog.fromDoc(snapshot);
  }

  Future<List<CatalogPart>> fetchFromLbb() async {
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(Uri.parse(lbbPartsUrl))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      return parseLbbCatalog(jsonDecode(utf8.decode(response.bodyBytes)));
    } finally {
      if (_client == null) client.close();
    }
  }

  Future<PartCatalog> refresh(String updatedBy) async {
    final parts = await fetchFromLbb();
    if (parts.isEmpty) throw const FormatException('Catálogo vazio');
    await _doc.set({
      'parts': parts.map((part) => part.toMap()).toList(),
      'source_url': lbbPartsUrl,
      'updated_at': FieldValue.serverTimestamp(),
      'updated_by': updatedBy,
    });
    return PartCatalog(parts, updatedAt: DateTime.now());
  }
}
