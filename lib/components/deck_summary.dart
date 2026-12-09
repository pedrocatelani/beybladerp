import 'package:flutter/material.dart';

import '../models/deck.dart';
import '../theme.dart';

String beyPartsText(Bey bey) {
  final names = <String>[];
  for (final slot in bey.line.slots) {
    if (bey.integrated && slot == DeckSlot.bit) continue;
    final part = bey[slot];
    names.add(part?.name ?? '—');
  }
  return names.join(' · ');
}

class DeckSummary extends StatelessWidget {
  const DeckSummary({super.key, required this.beys});

  final List<Bey> beys;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, bey) in beys.indexed)
        Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                padding: const EdgeInsets.symmetric(vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LrbColors.petrol,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  bey.line.label,
                  style: LrbText.body(
                    11,
                    color: LrbColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  beyPartsText(bey),
                  style: LrbText.body(13, height: 1.3),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
