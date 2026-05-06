import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'src/app/app_role.dart';
import 'src/app/tarddi_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(TarddiApp(role: AppRole.fromEnvironment()));
}
