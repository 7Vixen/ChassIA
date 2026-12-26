import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/theme_provider.dart';
import 'screens/root_gate.dart';
import 'widgets/paper_texture.dart';

/// Application ChassIA (thèmes clair/sombre, routes nommées).
class ChassIAApp extends StatelessWidget {
  const ChassIAApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = context.watch<ThemeProvider>().themeMode;

    return MaterialApp(
      title: 'ChassIA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // Fond papier grainé derrière toutes les routes : les Scaffold du
      // thème sont transparents et laissent voir la feuille de carnet.
      builder: (BuildContext context, Widget? child) {
        return PaperBackdrop(child: child ?? const SizedBox.shrink());
      },
      home: const RootGate(),
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
