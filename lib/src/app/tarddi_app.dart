import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/admin/admin_panel_screen.dart';
import '../features/driver/driver_home_screen.dart';
import '../features/passenger/passenger_map_screen.dart';
import '../theme/app_theme.dart';
import 'app_role.dart';

class TarddiApp extends StatelessWidget {
  const TarddiApp({
    required this.role,
    super.key,
  });

  final AppRole role;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ترددي',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: switch (role) {
        AppRole.passenger => const PassengerMapScreen(),
        AppRole.driver => const DriverHomeScreen(),
        AppRole.admin => const AdminPanelScreen(),
      },
    );
  }
}
