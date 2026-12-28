/// Providers Riverpod de l'application (T-16).
///
/// Architecture à sens unique (CDC-T §2.1) : les écrans écoutent des états
/// via `ref.watch` et appellent des méthodes du notifier via `ref.read` ;
/// aucun écran ne modifie l'état directement.
///
/// Les dépendances (source H10, journal, store de session, dossier racine)
/// sont injectées en providers, REMPLAÇABLES par des doublures de test
/// (T-16/T-79) : c'est le point d'injection qui permet de tester toute la
/// logique sans Android.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ble/h10_source.dart';
import '../ble/polar_h10_source.dart';
import '../data/contrats_stockage.dart';
import 'session_acquisition_notifier.dart';

/// Source H10. Défaut : matériel réel (Polar). Surchargé dans les tests par
/// SimulatedH10Source, et dans main.dart par l'instance partagée.
final Provider<H10Source> h10SourceProvider = Provider<H10Source>(
  (ref) => PolarH10Source(),
);

/// Journal des événements H10. DOIT être surchargé (main.dart en production,
/// MemoJournalSink dans les tests) : pas de défaut silencieux.
final Provider<JournalSink> journalSinkProvider = Provider<JournalSink>(
  (ref) => throw UnimplementedError(
    'journalSinkProvider doit être surchargé (voir main.dart et les tests).',
  ),
);

/// Store de session. DOIT être surchargé (même raison).
final Provider<SessionStore> sessionStoreProvider = Provider<SessionStore>(
  (ref) => throw UnimplementedError(
    'sessionStoreProvider doit être surchargé (voir main.dart et les tests).',
  ),
);

/// Dossier racine REPEP de l'appareil (T-59). DOIT être surchargé.
final Provider<Directory> racineRepepProvider = Provider<Directory>(
  (ref) => throw UnimplementedError(
    'racineRepepProvider doit être surchargé (voir main.dart et les tests).',
  ),
);

/// Drapeau « appareil redémarré depuis le dernier lancement » (T-32),
/// lu au démarrage via le BootReceiver Android. Défaut false (tests).
final Provider<bool> bootDetecteProvider = Provider<bool>((ref) => false);

/// Thème clair / sombre / système (T-10 : les deux thèmes doivent exister ;
/// l'utilisateur peut forcer l'un ou l'autre depuis l'écran d'accueil).
final StateProvider<ThemeMode> themeModeProvider =
    StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// Notifier central de la session d'acquisition (M0).
///
/// En M1, ce notifier deviendra le `SessionNotifier` unique qui portera ausi
/// la machine à états complète du guidage (T-38 à T-43) : la structure est
/// déjà en place pour l'accueillir sans refonte.
final NotifierProvider<SessionAcquisitionNotifier, SessionAcquisitionState>
    sessionAcquisitionProvider =
    NotifierProvider<SessionAcquisitionNotifier, SessionAcquisitionState>(
  () => SessionAcquisitionNotifier(),
);
