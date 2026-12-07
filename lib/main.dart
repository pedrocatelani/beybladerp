import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'utils/user_repository.dart';

Future<String> _resolveInitialRoute() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return '/login';
  try {
    final email = user.email?.trim().toLowerCase() ?? '';
    if (email.isNotEmpty && !await UserRepository().exists(email)) {
      return '/complete-profile';
    }
  } catch (_) {}
  return '/tournaments';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('pt_BR');
  final initialRoute = await _resolveInitialRoute();
  runApp(LrbApp(initialRoute: initialRoute));
}
