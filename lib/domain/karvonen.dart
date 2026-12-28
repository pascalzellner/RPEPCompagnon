/// Règles de calcul cardio du domaine (CDC-T §4.1 et §4.3).
///
/// Fonctions pures, testables sans Android (T-77). Aucune interprétation
/// clinique : l'alerte SVA est une consigne de pilotage d'effort (règle
/// d'arrêt du protocole), pas un dispositif médical (T-47).
library;

import 'dart:math' as math;

abstract final class Karvonen {
  /// Fraction du seuil d'alerte SVA fixée par le protocole : 75 % de la
  /// réserve de fréquence cardiaque (CDC fonctionnel §B.1, décision 28/12).
  static const double fractionSVA = 0.75;

  /// Seuil d'alerte SVA = FCrepos + 0,75 × (FCmax − FCrepos) (T-34).
  ///
  /// Le résultat est un double : l'affichage en bpm entier est fait par
  /// [seuilSVAArrondi]. Les valeurs de référence (FCrepos, FCmax) proviennent
  /// du dossier de pré-inclusion et ne sont ajustables qu'à la pré-inclusion.
  static double seuilSVA({
    required int fcRepos,
    required int fcMax,
    double fraction = fractionSVA,
  }) {
    if (fcRepos <= 0 || fcMax <= fcRepos) {
      throw ArgumentError(
        'Paramètres incohérents : fcRepos=$fcRepos, fcMax=$fcMax '
        '(il faut 0 < fcRepos < fcMax).',
      );
    }
    return fcRepos + fraction * (fcMax - fcRepos);
  }

  /// Seuil arrondi au bpm entier le plus proche, pour l'affichage.
  static int seuilSVAArrondi({required int fcRepos, required int fcMax}) {
    return seuilSVA(fcRepos: fcRepos, fcMax: fcMax).round();
  }

  /// FC instantanée dérivée des 5 derniers intervalles R-R (moyenne glissante,
  /// T-29). Retourne null si moins de 5 intervalles sont disponibles ou si un
  /// intervalle est invalide : dans ce cas l'UI affiche « — » et non une
  /// valeur périmée (T-29).
  ///
  /// Formule : FC = 60 000 / moyenne(rr_ms).
  static int? fCLissee5DerniersRR(List<int> rrMs) {
    if (rrMs.length < 5) return null;
    final List<int> derniers = rrMs.sublist(rrMs.length - 5);
    if (derniers.any((rr) => rr <= 0)) return null;
    final double moyenne = derniers.reduce((a, b) => a + b) / derniers.length;
    return (60000 / moyenne).round();
  }

  /// Dépassement du seuil caractérisant l'alerte SVA (T-44) : la FC lissée
  /// doit dépasser le seuil pendant PLUS de 10 s consécutives (anti-rebond).
  ///
  /// Cette fonction ne gère pas la temporisation elle-même : elle indique
  /// simplement si, à un instant donné, la FC est au-dessus du seuil.
  /// La temporisation de 10 s est portée par le notifier de session.
  static bool depasseSeuil(int? fcLissee, double seuil) {
    if (fcLissee == null) return false;
    return fcLissee > seuil;
  }

  /// Borne de sécurité basse Used pour détecter des intervalles aberrants
  /// dans le QC du soir (T-55) : un R-R hors [300 ; 2000] ms est un artefact.
  static bool rrArtefact(int rrMs, {int? precedent}) {
    if (rrMs < 300 || rrMs > 2000) return true;
    if (precedent != null && precedent > 0) {
      // Écart > 50 % avec l'intervalle précédent = incohérence (T-55).
      final double ecart = (rrMs - precedent).abs() / precedent;
      if (ecart > 0.5) return true;
    }
    return false;
  }

  /// Pourcentage d'artefacts sur une liste d'intervalles (QC du soir, T-55).
  /// Calculé a posteriori sur les données brutes ; l'app ne l'affiche qu'au
  /// QC du soir, jamais pendant l'enregistrement.
  static double pourcentArtefacts(List<int> rrMs) {
    if (rrMs.isEmpty) return 0;
    int artefacts = 0;
    for (int i = 0; i < rrMs.length; i++) {
      final int? precedent = i > 0 ? rrMs[i - 1] : null;
      if (rrArtefact(rrMs[i], precedent: precedent)) artefacts++;
    }
    return 100 * artefacts / rrMs.length;
  }

  /// utilitaire interne : min/max non utilisé ici mais conservé pour les
  /// extensions M1 (zones cardio 50-60 % FCmax).
  static int borne(int valeur, int min, int max) =>
      math.min(math.max(valeur, min), max);
}
