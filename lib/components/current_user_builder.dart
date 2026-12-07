import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../utils/auth_service.dart';
import '../utils/user_repository.dart';

class CurrentUserBuilder extends StatefulWidget {
  const CurrentUserBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AppUser? user) builder;

  @override
  State<CurrentUserBuilder> createState() => _CurrentUserBuilderState();
}

class _CurrentUserBuilderState extends State<CurrentUserBuilder> {
  late final Stream<AppUser?> _stream = UserRepository().watch(
    AuthService().currentEmail,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    stream: _stream,
    builder: (context, snapshot) => widget.builder(context, snapshot.data),
  );
}
