import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/formatters.dart';
import '../utils/photo_service.dart';

class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photo = '',
    this.size = 36,
    this.ring = false,
    this.background = LrbColors.avatar,
    this.foreground = LrbColors.petrol,
  });

  final String name;
  final String photo;
  final double size;
  final bool ring;
  final Color background;
  final Color foreground;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = decodePhoto(widget.photo);
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) _bytes = decodePhoto(widget.photo);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final fontSize = widget.size * (widget.ring ? 0.42 : 0.36);
    final face = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.background,
        image:
            bytes == null
                ? null
                : DecorationImage(
                  image: MemoryImage(bytes),
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                ),
      ),
      alignment: Alignment.center,
      child:
          bytes == null
              ? Text(
                initials(widget.name),
                style:
                    widget.ring
                        ? LrbText.title(
                          fontSize,
                          color: widget.foreground,
                          height: 1,
                        )
                        : LrbText.body(
                          fontSize,
                          color: widget.foreground,
                          weight: FontWeight.w700,
                        ),
              )
              : null,
    );

    if (!widget.ring) {
      return SizedBox(width: widget.size, height: widget.size, child: face);
    }
    return Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: LrbColors.paper,
        border: Border.all(color: LrbColors.gold, width: 3),
      ),
      child: face,
    );
  }
}
