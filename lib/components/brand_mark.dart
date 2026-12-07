import 'package:flutter/material.dart';

import '../theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 120, this.onDark = false})
    : badge = false;

  const BrandMark.badge({super.key, double size = 36})
    : height = size,
      onDark = true,
      badge = true;

  final double height;
  final bool onDark;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    if (badge) {
      return Container(
        width: height,
        height: height,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2C5D5A)),
          image: const DecorationImage(
            image: AssetImage('assets/lrb_logo.png'),
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return Image.asset(
      onDark ? 'assets/brand/logo_dark.png' : 'assets/brand/logo_light.png',
      height: height,
      semanticLabel: 'Logo da Liga Riopretense de Beyblade',
    );
  }
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.child,
    this.height,
    this.bottomPadding = 22,
  });

  final Widget child;
  final double? height;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      height: height == null ? null : height! + top,
      color: LrbColors.petrol,
      padding: EdgeInsets.fromLTRB(24, 22 + top, 24, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LIGA RIOPRETENSE DE BEYBLADE',
                style: LrbText.call(
                  9,
                  color: LrbColors.tealOnPetrol,
                  weight: FontWeight.w500,
                  spacing: 0.38,
                ),
              ),
              const BrandMark.badge(),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
