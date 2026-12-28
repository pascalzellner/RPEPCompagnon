/// Modèles du domaine REPEP Compagnon.
///
/// Couche DOMAINE (CDC-T §2.1) : classes pures, sans dépendance Flutter ni
/// Android, testables unitairement sur la VM (T-77). Les règles métier
/// (Karvonen, transitions, formats) vivent dans des fichiers dédiés.
library;

/// Type d'événement de la chaîne H10, journalisé dans `evenements_h10`
/// (T-24) et dans les métadonnées du sujet.
enum TypeEvenementH10 {
  connexion,
  deconnexion,
  reconnexion,
  batterie,
  contactElectrodes,
  bufferOverflow,
  coupure,
}

/// Un appareil H10 détecté au scan (T-22).
///
/// [numeroSerie] est l'identifiant Polar (« device id » imprimé sur le
/// capteur, ex. « 12345678 ») : c'est lui qui est consigné dans
/// `h10_numero_serie` du `00_metadata.csv` et qui pilote la sélection
/// automatique.
class H10Appareil {
  final String numeroSerie;
  final String nomAdvertise;
  final int rssi;

  const H10Appareil({
    required this.numeroSerie,
    required this.nomAdvertise,
    required this.rssi,
  });
}

/// Un battement R-R horodaté, prêt à être écrit dans `..._rr.csv` (T-62).
///
/// [horodatage] est l'instant du battement dans l'horloge du smartphone,
/// fuseau Europe/Paris forcé (T-04), résolution milliseconde.
class BattementRR {
  final DateTime horodatage;
  final int rrMs;

  const BattementRR(this.horodatage, this.rrMs);
}

/// Un point ECG monodérivation, prêt pour `..._ecg.csv` (T-63).
///
/// [microvolts] est la valeur brute du SDK Polar (aucun filtrage à la volée,
/// T-25 : les valeurs brutes, y compris suspectes, sont écrites).
class PointECG {
  final DateTime horodatage;
  final int microvolts;

  const PointECG(this.horodatage, this.microvolts);
}

/// Un événement de la chaîne H10 à journaliser (T-24, T-31, T-32).
class EvenementH10 {
  final DateTime horodatage;
  final TypeEvenementH10 type;
  final String detail;

  const EvenementH10(this.horodatage, this.type, this.detail);
}

/// État de connexion du H10, affiché sur l'écran d'état permanent (T-23).
enum EtatConnexionH10 {
  deconnecte,
  scanEnCours,
  connexionEnCours,
  connecte,
}

/// Instantané d'état du H10 pour l'UI (T-23) : connexion, pile, qualité de
/// contact des électrodes, débit R-R reçu (dernier battement < 5 s),
/// cumul des déconnexions du jour.
class EtatH10 {
  final EtatConnexionH10 connexion;
  final String? numeroSerie;
  final int? pilePourcent;
  final bool? contactElectrodes;
  final DateTime? dernierBattement;
  final int debitsRRParMinute;
  final int cumulDeconnexions;
  final int lignesEcritesRR;
  final int lignesEcritesECG;

  const EtatH10({
    this.connexion = EtatConnexionH10.deconnecte,
    this.numeroSerie,
    this.pilePourcent,
    this.contactElectrodes,
    this.dernierBattement,
    this.debitsRRParMinute = 0,
    this.cumulDeconnexions = 0,
    this.lignesEcritesRR = 0,
    this.lignesEcritesECG = 0,
  });

  /// « Qualité de contact » au sens T-23 : le contact électrode est bon si le
  /// capteur le déclare ET si un battement est arrivé il y a moins de 5 s.
  bool contactBon(DateTime maintenant) {
    if (contactElectrodes == false) return false;
    final DateTime? dernier = dernierBattement;
    if (dernier == null) return false;
    return maintenant.difference(dernier).inSeconds < 5;
  }

  EtatH10 copyWith({
    EtatConnexionH10? connexion,
    String? numeroSerie,
    int? pilePourcent,
    bool? contactElectrodes,
    DateTime? dernierBattement,
    int? debitsRRParMinute,
    int? cumulDeconnexions,
    int? lignesEcritesRR,
    int? lignesEcritesECG,
  }) {
    return EtatH10(
      connexion: connexion ?? this.connexion,
      numeroSerie: numeroSerie ?? this.numeroSerie,
      pilePourcent: pilePourcent ?? this.pilePourcent,
      contactElectrodes: contactElectrodes ?? this.contactElectrodes,
      dernierBattement: dernierBattement ?? this.dernierBattement,
      debitsRRParMinute: debitsRRParMinute ?? this.debitsRRParMinute,
      cumulDeconnexions: cumulDeconnexions ?? this.cumulDeconnexions,
      lignesEcritesRR: lignesEcritesRR ?? this.lignesEcritesRR,
      lignesEcritesECG: lignesEcritesECG ?? this.lignesEcritesECG,
    );
  }
}
