/// Point d'entrée de REPEP Compagnon.
///
/// Initialisation au démarrage :
/// 1. base de fuseaux horaires (Europe/Paris forcé, T-04) ;
/// 2. dossier racine REPEP sur le stockage externe spécifique à l'app (T-59) ;
/// 3. base SQLite drift (état de session + journal H10, T-18/T-32) ;
/// 4. handler de crash (T-33) ;
/// 5. drapeau « boot détecté » du BootReceiver Android (T-32) ;
/// 6. injection des dépendances dans les providers Riverpod (T-16) :
///    c'est ICI que la source H10 réelle est branchée ; les tests injectent
///    la source simulée et les stores en mémoire (T-79).
///
/// Rappel strukturel (T-06) : aucune permission INTERNET dans le build
/// release — cette app ne peut pas appeler le réseau, par construction.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'application/providers.dart';
import 'ble/polar_h10_source.dart';
import 'data/app_database.dart';
import 'data/stockage_drift.dart';
import 'domain/horodatage.dart';
import 'services/crash_handler.dart';
import 'services/service_android.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Horodatage.initialiser();

  final Directory racine = await dossierRacineRepep();
  final AppDatabase base = await ouvrirBase(racine: racine);
  CrashHandler.initialiser(racine);

  // T-32 : l'appareil a-t-il redémarré depuis le dernier lancement ?
  final bool bootDetecte = await ServiceAndroid.bootDetecte();

  runApp(
    ProviderScope(
      overrides: <Override>[
        h10SourceProvider.overrideWithValue(PolarH10Source()),
        journalSinkProvider.overrideWithValue(DriftJournalSink(base)),
        sessionStoreProvider.overrideWithValue(DriftSessionStore(base)),
        racineRepepProvider.overrideWithValue(racine),
        bootDetecteProvider.overrideWithValue(bootDetecte),
      ],
      child: const RepepApp(),
    ),
  );
}
