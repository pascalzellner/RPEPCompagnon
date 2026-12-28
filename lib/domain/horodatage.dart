/// Horodatage de l'application (T-04, T-48, T-49, T-62, T-63).
///
/// Règles figées :
/// - fuseau **Europe/Paris forcé** dans l'affichage ET les exports, quelle
///   que soit la réglé de l'appareil (T-04) : le site est en France, un
///   fuseau mal réglé ne doit pas corrompre les horodatages ;
/// - format ISO `AAAA-MM-JJ HH:MM:SS` pour l'affichage et les canevas du kit,
///   étendu à la milliseconde `AAAA-MM-JJ HH:MM:SS.mmm` pour les flux
///   haute fréquence (R-R T-62, ECG T-63 — décision du promoteur :
///   « ECG le plus précis possible » pour le calcul EDR de la FR) ;
/// - les fichiers CSV portent l'heure BRUTE du smartphone : l'offset mesuré
///   le matin (T-49) est appliqué a posteriori par l'analyse, jamais à la volée.
///
/// Dépendance `timezone` (ajoutée au-delà de la liste T-18, justifiée ici) :
/// `intl` seul ne sait pas convertir entre fuseaux ; sans elle, impossible
/// de garantir Europe/Paris sur un appareil mal réglé.
library;

import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

abstract final class Horodatage {
  static bool _initialise = false;

  /// Initialise la base de fuseaux (à appeler une fois au démarrage, et dans
  /// les tests). Sans effet si déjà fait.
  static void initialiser() {
    if (_initialise) return;
    tzdata.initializeTimeZones();
    _initialise = true;
  }

  /// La localisation Europe/Paris (heure de Paris, avec changement d'heure
  /// été/hiver géré par la base tz).
  static tz.Location get paris {
    initialiser();
    return tz.getLocation('Europe/Paris');
  }

  /// Convertit un instant (DateTime, peu importe son fuseau d'origine) en
  /// DateTime « heure de Paris ».
  static DateTime versParis(DateTime instant) {
    initialiser();
    final tz.TZDateTime parisTime = tz.TZDateTime.from(
      instant.toUtc(),
      paris,
    );
    // On retourne un DateTime « naïf » dont les champs (année, mois, heure…)
    // sont ceux de Paris : c'est lui qu'on formate et qu'on exporte.
    return DateTime(
      parisTime.year,
      parisTime.month,
      parisTime.day,
      parisTime.hour,
      parisTime.minute,
      parisTime.second,
      parisTime.millisecond,
      parisTime.microsecond,
    );
  }

  /// Instant maintenant, converti en heure de Paris.
  static DateTime maintenantParis() => versParis(DateTime.now());

  /// Format canevas du kit : `AAAA-MM-JJ HH:MM:SS` (secondes).
  static String isoSecondes(DateTime instant) {
    final DateTime p = versParis(instant);
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(p);
  }

  /// Format flux haute fréquence : `AAAA-MM-JJ HH:MM:SS.mmm` (millisecondes,
  /// T-62/T-63).
  static String isoMillisecondes(DateTime instant) {
    final DateTime p = versParis(instant);
    final String base = DateFormat('yyyy-MM-dd HH:mm:ss').format(p);
    final String ms = p.millisecond.toString().padLeft(3, '0');
    return '$base.$ms';
  }

  /// Date du jour au format `AAAA-MM-JJ` (convention de nommage du kit §1).
  static String dateDuJour(DateTime instant) {
    final DateTime p = versParis(instant);
    return DateFormat('yyyy-MM-dd').format(p);
  }
}
