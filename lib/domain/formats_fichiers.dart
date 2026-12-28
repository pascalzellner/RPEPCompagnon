/// Formats de fichiers et conventions de nommage (kit de gestion des données
/// §1-§4, exigences T-59 à T-66).
///
/// Règles figées :
/// - code sujet uniquement : `S01`-`S24` (étude) ou `P01`-`P04` (pilote),
///   jamais de nom ni de date de naissance (T-05, RGPD) ;
/// - date ISO `AAAA-MM-JJ` partout ;
/// - noms de fichiers EXACTEMENT ceux du kit, jamais de suffixe « final »,
///   « v2 », « corrigé » ;
/// - CSV : UTF-8 sans BOM, fins de ligne LF, séparateur virgule (T-61).
library;

abstract final class FormatsFichiers {
  /// Expression régulière du code sujet autorisé (T-05).
  static final RegExp regexCodeSujet = RegExp(r'^[SP][0-9]{2}$');

  /// Valide un code sujet (ex. « S07 », « P03 »).
  static bool codeSujetValide(String code) => regexCodeSujet.hasMatch(code);

  /// Valide une date ISO `AAAA-MM-JJ`.
  static bool dateValide(String date) =>
      RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(date);

  /// Nom du fichier de flux R-R : `Sxx_AAAA-MM-JJ_rr.csv` (T-62).
  static String nomFichierRR(String codeSujet, String dateJour) =>
      '${valider(codeSujet, dateJour)}_rr.csv';

  /// Nom du fichier ECG : `Sxx_AAAA-MM-JJ_ecg.csv` (T-63, si activé).
  static String nomFichierECG(String codeSujet, String dateJour) =>
      '${valider(codeSujet, dateJour)}_ecg.csv';

  /// Nom du fichier de marqueurs : `Sxx_AAAA-MM-JJ_marqueurs.csv` (T-64).
  static String nomFichierMarqueurs(String codeSujet, String dateJour) =>
      '${valider(codeSujet, dateJour)}_marqueurs.csv';

  /// Nom du fichier de chronologie : `Sxx_AAAA-MM-JJ_chronologie.csv` (T-54).
  static String nomFichierChronologie(String codeSujet, String dateJour) =>
      '${valider(codeSujet, dateJour)}_chronologie.csv';

  /// Nom du fichier de QC : `Sxx_AAAA-MM-JJ_qc_report.csv` (T-55).
  static String nomFichierQC(String codeSujet, String dateJour) =>
      '${valider(codeSujet, dateJour)}_qc_report.csv';

  /// Nom du journal de crash : `log_crash_AAAA-MM-JJ.txt` (T-33), SANS
  /// donnée sujet (diagnostique uniquement).
  static String nomFichierCrash(String dateJour) => 'log_crash_$dateJour.txt';

  /// Préfixe commun `Sxx_AAAA-MM-JJ`, après validation des deux composants.
  static String valider(String codeSujet, String dateJour) {
    if (!codeSujetValide(codeSujet)) {
      throw ArgumentError('Code sujet invalide : "$codeSujet" '
          '(attendu S01-S24 ou P01-P04).');
    }
    if (!dateValide(dateJour)) {
      throw ArgumentError('Date invalide : "$dateJour" (attendu AAAA-MM-JJ).');
    }
    return '${codeSujet}_$dateJour';
  }

  /// Ligne d'en-tête du fichier R-R (T-62) : `timestamp_iso,rr_ms`.
  static const String enteteRR = 'timestamp_iso,rr_ms';

  /// Ligne d'en-tête du fichier ECG (T-63) : `timestamp_iso,microvolts`.
  static const String enteteECG = 'timestamp_iso,microvolts';

  /// Ligne d'en-tête du fichier de marqueurs (T-64) :
  /// `timestamp_iso,marqueur,detail`.
  static const String enteteMarqueurs = 'timestamp_iso,marqueur,detail';

  /// Ligne d'en-tête de la chronologie (kit §4, T-51) :
  /// `horodatage,type_evenement,detail,commentaire`.
  static const String enteteChronologie =
      'horodatage,type_evenement,detail,commentaire';

  /// Formate une ligne R-R. Le timestamp est DÉJÀ formaté par
  /// [Horodatage.isoMillisecondes] ; on vérifie juste l'entier.
  static String ligneRR(String timestampIsoMs, int rrMs) {
    if (rrMs <= 0) {
      throw ArgumentError('Intervalle R-R invalide : $rrMs ms.');
    }
    return '$timestampIsoMs,$rrMs';
  }

  /// Formate une ligne ECG (microvolts relatifs, peuvent être négatifs).
  static String ligneECG(String timestampIsoMs, int microvolts) =>
      '$timestampIsoMs,$microvolts';

  /// Échappe un champ CSV texte (commentaires, détails) : les virgules,
  /// guillemets et retours à la ligne sont protégés par des guillemets.
  /// Les fins de ligne dans un commentaire sont remplacées par un espace
  /// pour préserver la structure « une ligne = un événement » du kit.
  static String champTexte(String? valeur) {
    if (valeur == null || valeur.isEmpty) return '';
    final String nettoyee = valeur
        .replaceAll('\r\n', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ');
    if (nettoyee.contains(',') ||
        nettoyee.contains('"') ||
        nettoyee.contains(';')) {
      return '"${nettoyee.replaceAll('"', '""')}"';
    }
    return nettoyee;
  }
}
