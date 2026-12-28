/// Pont Dart vers les services Android natifs (T-19, T-32).
///
/// Canal : `fr.ifremmont.repep/service` (implémenté dans
/// `android/app/src/main/kotlin/.../MainActivity.kt`).
///
/// Services exposés :
/// - démarrer / mettre à jour / arrêter le **service en avant-plan**
///   `connectedDevice` qui porte la session BLE et garantit l'enregistrement
///   écran éteint et en Doze (T-19, T-28) ;
/// - interroger le drapeau **boot détecté** posé par le `BootReceiver`
///   après un redémarrage involontaire de l'appareil (T-32).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class ServiceAndroid {
  static const MethodChannel _canal =
      MethodChannel('fr.ifremmont.repep/service');

  /// Démarre le service en avant-plan avec sa notification permanente.
  /// À appeler au démarrage de l'acquisition (et non au démarrage de l'app :
  /// hors enregistrement, pas de service inutile — batterie, T-68).
  static Future<void> demarrerService({
    String titre = 'REPEP Compagnon',
    String texte = 'Enregistrement en cours',
  }) async {
    if (kIsWeb) return;
    try {
      await _canal.invokeMethod('demarrerService', {
        'titre': titre,
        'texte': texte,
      });
    } on MissingPluginException {
      // Exécution hors Android (tests sur VM Dart) : pas de service natif,
      // on ignore silencieusement pour permettre les tests d'intégration.
    } on PlatformException catch (e) {
      debugPrint('ServiceAndroid.demarrerService : $e');
      rethrow;
    }
  }

  /// Met à jour le texte de la notification permanente (phase courante,
  /// état H10, batterie — enrichi en M1).
  static Future<void> majNotification({
    required String titre,
    required String texte,
  }) async {
    try {
      await _canal.invokeMethod('majNotification', {
        'titre': titre,
        'texte': texte,
      });
    } on MissingPluginException {
      // Tests sur VM : pas de service natif.
    } on PlatformException catch (e) {
      debugPrint('ServiceAndroid.majNotification : $e');
    }
  }

  /// Arrête le service (FIN_PARTICIPATION, ou fin de l'acquisition de test).
  /// Le service n'est JAMAIS arrêté volontairement en cours de journée (T-46).
  static Future<void> arreterService() async {
    try {
      await _canal.invokeMethod('arreterService');
    } on MissingPluginException {
      // Tests sur VM : pas de service natif.
    } on PlatformException catch (e) {
      debugPrint('ServiceAndroid.arreterService : $e');
    }
  }

  /// Renvoie true si l'appareil a redémarré depuis le dernier lancement
  /// (drapeau posé par BootReceiver), puis efface le drapeau (T-32).
  static Future<bool> bootDetecte() async {
    try {
      final bool? detecte = await _canal.invokeMethod<bool>('bootDetecte');
      return detecte ?? false;
    } on MissingPluginException {
      return false; // Tests sur VM : pas de BootReceiver.
    } on PlatformException {
      return false;
    }
  }
}
