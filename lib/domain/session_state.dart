/// État de session persisté (T-30, T-32, T-78).
///
/// Pourquoi ce fichier : après une coupure totale (batterie vide, redémarrage,
/// crash), l'application doit proposer « Reprendre la journée » et restaurer
/// l'ÉTAT EXACT d'avant coupure (phase en cours, timings, compteurs — T-32).
///
/// Propriété clé testée (T-78) : l'état restauré après sérialisation /
/// désérialisation est IDENTIQUE bit à bit à l'état d'avant coupure, pour
/// toute phase. Le test compare les chaînes JSON encodées.
///
/// En M0, l'état couvre le contexte d'acquisition (sujet, jour, H10, fichiers
/// ouverts, compteurs de lignes, horodatages de début). La machine à états
/// complète des phases (T-38 à T-43) enrichira ce modèle en M1 sans changer
/// le principe de sérialisation.
library;

import 'dart:convert';

/// Phases connues en M0. La liste complète des 10 états du guidage arrive
/// en M1 (T-38) ; la sérialisation est déjà agnostique (chaîne libre
/// contrôlée par une liste blanche côté notifier).
enum PhaseSession {
  /// Aucune journée démarrée.
  init,
  /// Journée configurée, acquisition prête à démarrer.
  configuree,
  /// Acquisition R-R en cours (cœur du M0).
  acquisitionRR,
  /// Journée finalisée (exports faits, fichiers en lecture seule — M1).
  finalisee,
}

class SessionState {
  /// Code sujet (S01-S24 / P01-P04) ou null si pas encore configuré.
  final String? codeSujet;

  /// Date du jour ISO `AAAA-MM-JJ` (heure de Paris).
  final String? dateJour;

  /// Phase courante de la session.
  final PhaseSession phase;

  /// Numéro de série du H10 appairé (consigné dans h10_numero_serie).
  final String? h10NumeroSerie;

  /// Chemins des fichiers de flux ouverts pour la journée (append à la reprise).
  final String? cheminFichierRR;
  final String? cheminFichierECG;

  /// Instant de début d'acquisition (ISO millisecondes, heure de Paris).
  final String? debutAcquisitionIso;

  /// Compteurs de lignes écrites (repris à l'identique après coupure).
  final int lignesRR;
  final int lignesECG;

  /// Cumul des déconnexions H10 de la journée (agrégat evenements_h10, T-24).
  final int cumulDeconnexions;

  /// Durée cumulée des déconnexions en secondes (agrégat evenements_h10).
  final int deconnexionsDureeCumuleeS;

  /// true si une coupure/redémarrage a été détecté et journalisé (T-32).
  final bool coupureJournalisee;

  const SessionState({
    this.codeSujet,
    this.dateJour,
    this.phase = PhaseSession.init,
    this.h10NumeroSerie,
    this.cheminFichierRR,
    this.cheminFichierECG,
    this.debutAcquisitionIso,
    this.lignesRR = 0,
    this.lignesECG = 0,
    this.cumulDeconnexions = 0,
    this.deconnexionsDureeCumuleeS = 0,
    this.coupureJournalisee = false,
  });

  SessionState copyWith({
    String? codeSujet,
    String? dateJour,
    PhaseSession? phase,
    String? h10NumeroSerie,
    String? cheminFichierRR,
    String? cheminFichierECG,
    String? debutAcquisitionIso,
    int? lignesRR,
    int? lignesECG,
    int? cumulDeconnexions,
    int? deconnexionsDureeCumuleeS,
    bool? coupureJournalisee,
  }) {
    return SessionState(
      codeSujet: codeSujet ?? this.codeSujet,
      dateJour: dateJour ?? this.dateJour,
      phase: phase ?? this.phase,
      h10NumeroSerie: h10NumeroSerie ?? this.h10NumeroSerie,
      cheminFichierRR: cheminFichierRR ?? this.cheminFichierRR,
      cheminFichierECG: cheminFichierECG ?? this.cheminFichierECG,
      debutAcquisitionIso: debutAcquisitionIso ?? this.debutAcquisitionIso,
      lignesRR: lignesRR ?? this.lignesRR,
      lignesECG: lignesECG ?? this.lignesECG,
      cumulDeconnexions: cumulDeconnexions ?? this.cumulDeconnexions,
      deconnexionsDureeCumuleeS:
          deconnexionsDureeCumuleeS ?? this.deconnexionsDureeCumuleeS,
      coupureJournalisee: coupureJournalisee ?? this.coupureJournalisee,
    );
  }

  /// Sérialisation JSON déterministe : les clés sont émises dans un ordre
  /// FIXE (construction manuelle de la Map, pas de dépendance à l'ordre de
  /// déclaration), condition de la propriété « bit à bit » de T-78.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'codeSujet': codeSujet,
        'dateJour': dateJour,
        'phase': phase.name,
        'h10NumeroSerie': h10NumeroSerie,
        'cheminFichierRR': cheminFichierRR,
        'cheminFichierECG': cheminFichierECG,
        'debutAcquisitionIso': debutAcquisitionIso,
        'lignesRR': lignesRR,
        'lignesECG': lignesECG,
        'cumulDeconnexions': cumulDeconnexions,
        'deconnexionsDureeCumuleeS': deconnexionsDureeCumuleeS,
        'coupureJournalisee': coupureJournalisee,
      };

  factory SessionState.fromJson(Map<String, dynamic> json) {
    return SessionState(
      codeSujet: json['codeSujet'] as String?,
      dateJour: json['dateJour'] as String?,
      phase: PhaseSession.values.firstWhere(
        (p) => p.name == json['phase'],
        orElse: () => PhaseSession.init,
      ),
      h10NumeroSerie: json['h10NumeroSerie'] as String?,
      cheminFichierRR: json['cheminFichierRR'] as String?,
      cheminFichierECG: json['cheminFichierECG'] as String?,
      debutAcquisitionIso: json['debutAcquisitionIso'] as String?,
      lignesRR: (json['lignesRR'] as num?)?.toInt() ?? 0,
      lignesECG: (json['lignesECG'] as num?)?.toInt() ?? 0,
      cumulDeconnexions: (json['cumulDeconnexions'] as num?)?.toInt() ?? 0,
      deconnexionsDureeCumuleeS:
          (json['deconnexionsDureeCumuleeS'] as num?)?.toInt() ?? 0,
      coupureJournalisee: json['coupureJournalisee'] as bool? ?? false,
    );
  }

  /// Chaîne JSON canonique (encodage compact, clés dans l'ordre fixe).
  String toJsonString() => jsonEncode(toJson());

  factory SessionState.fromJsonString(String s) =>
      SessionState.fromJson(jsonDecode(s) as Map<String, dynamic>);

  /// Une session est « reprenable » si une journée a été configurée et n'est
  /// pas finalisée (T-32 : proposer « Reprendre la journée »).
  bool get estReprenable =>
      codeSujet != null && phase != PhaseSession.init && phase != PhaseSession.finalisee;
}
