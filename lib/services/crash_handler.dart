/// Capture des exceptions non interceptées (T-33).
///
/// Toute exception non interceptée est consignée dans un fichier local
/// `log_crash_AAAA-MM-JJ.txt` (SANS donnée sujet : diagnostique uniquement,
/// T-33) avant que l'activité ne redémarre. Ce fichier vit dans le dossier
/// REPEP de la journée et est récupéré avec les exports pour analyse.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/formats_fichiers.dart';
import '../domain/horodatage.dart';

abstract final class CrashHandler {
  static Directory? _dossier;

  /// À appeler une fois au démarrage, avec le dossier REPEP du jour.
  ///
  /// Leçon du 29/12/2026 : un handler qui « avale » les erreurs masque les
  /// bugs de rendu (une carte invisible sans aucun message). En DEBUG, on
  /// écrit le fichier de crash (T-33) PUIS on chaîne au gestionnaire Flutter
  /// par défaut pour que l'erreur reste VISIBLE (écran rouge). En RELEASE,
  /// on journalise et on laisse l'app continuer.
  static void initialiser(Directory dossier) {
    _dossier = dossier;
    final FlutterExceptionHandler? handlerPrecedent = FlutterError.onError;

    // Erreurs du framework Flutter (build, layout…).
    FlutterError.onError = (FlutterErrorDetails details) {
      _ecrire('${details.exceptionAsString()}\n${details.stack}');
      if (kDebugMode) {
        // Visibilité développeur : on délègue à l'ancien gestionnaire
        // (affichage de l'erreur), après avoir journalisé.
        (handlerPrecedent ?? FlutterError.dumpErrorToConsole)(details);
      } else {
        FlutterError.presentError(details);
      }
    };
    // Erreurs asynchrones non capturées (futures, streams).
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      _ecrire('$error\n$stack');
      // Debug : return false → le système affiche l'erreur. Release : true →
      // erreur traitée (journalisée), l'app continue (T-33).
      return !kDebugMode;
    };
  }

  /// Écrit dans le fichier de crash du jour (append, synchrone : on est dans
  /// un handler d'erreur, on ne peut pas attendre un Future).
  static void _ecrire(String contenu) {
    final Directory? dossier = _dossier;
    if (dossier == null) return;
    try {
      final String dateJour = Horodatage.dateDuJour(DateTime.now());
      final File fichier =
          File('${dossier.path}/${FormatsFichiers.nomFichierCrash(dateJour)}');
      fichier.writeAsStringSync(
        '--- ${Horodatage.isoSecondes(DateTime.now())} ---\n$contenu\n',
        mode: FileMode.append,
      );
    } catch (_) {
      // Dernier recours : si même le fichier de crash est inaccessible,
      // on ne peut rien faire de plus (pas de réseau, T-06).
    }
  }
}
