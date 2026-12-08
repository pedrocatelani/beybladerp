import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/user_repository.dart';
import 'user_avatar.dart';

class PlayerAvatar extends StatefulWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    required this.userEmail,
    this.size = 36,
    this.background = LrbColors.avatar,
    this.foreground = LrbColors.petrol,
  });

  final String name;
  final String userEmail;
  final double size;
  final Color background;
  final Color foreground;

  static final Map<String, Future<String>> _cache = {};

  static Future<String> _photoOf(String email) => _cache.putIfAbsent(
    email,
    () => UserRepository()
        .get(email)
        .then((user) => user?.photo ?? '')
        .catchError((_) {
          _cache.remove(email);
          return '';
        }),
  );

  static void evict(String email) => _cache.remove(email);

  @override
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar> {
  Future<String>? _photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PlayerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userEmail != widget.userEmail) _load();
  }

  void _load() {
    _photo =
        widget.userEmail.isEmpty
            ? null
            : PlayerAvatar._photoOf(widget.userEmail);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _photo,
      builder:
          (context, snapshot) => UserAvatar(
            name: widget.name,
            photo: snapshot.data ?? '',
            size: widget.size,
            background: widget.background,
            foreground: widget.foreground,
          ),
    );
  }
}
