/// Application REPEP Compagnon (T-01, T-04, T-10).
///
/// - Android uniquement, portrait verrouillé (configuré dans le manifest,
///   T-03) ;
/// - interface en français uniquement (T-04) ;
/// - thèmes clair et sombre IFREMMONT (T-10), bascule possible depuis
///   l'accueil ;
/// - la page d'accueil est le point d'entrée ; le guidage complet de la
///   journée (machine à états, M1) s'y greffera.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'application/providers.dart';
import 'core/theme/ifremmont_theme.dart';
import 'ui/accueil_page.dart';

class RepepApp extends ConsumerWidget {
  const RepepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'REPEP Compagnon',
      debugShowCheckedModeBanner: false,
      theme: IfremmontTheme.clair(),
      darkTheme: IfremmontTheme.sombre(),
      themeMode: mode,
      home: const AccueilPage(),
    );
  }
}
