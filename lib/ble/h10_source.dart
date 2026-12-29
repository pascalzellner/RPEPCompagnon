/// Contrat de la source de données H10 (T-17, T-79).
///
/// Pourquoi une interface : le CDC-T exige une **source BLE simulée**
/// injectable en provider Riverpod de test (T-79) pour rejouer des scénarios
/// (journée nominale, déconnexions en rafale, coupure batterie, pertes de
/// paquets) et vérifier les fichiers produits bit à bit, sans matériel.
///
/// Deux implémentations :
/// - [PolarH10Source] (lib/ble/polar_h10_source.dart) : matériel réel, via
///   flutter_blue_plus (scan) + plugin `polar` (flux) — choix n°1 acté ;
/// - SimulatedH10Source (lib/ble/simulated_h10_source.dart) : doublure
///   déterministe pour les tests.
///
/// Le notifier de session ne connaît que cette interface.
library;

import '../domain/modeles.dart';

abstract interface class H10Source {
  /// Événements de la chaîne (connexion, déconnexion, batterie, contact
  /// électrodes). Le notifier les journalise (T-24).
  Stream<EvenementH10> get evenements;

  /// Battements R-R horodatés (horloge smartphone, Europe/Paris, ms — T-62).
  Stream<BattementRR> get battements;

  /// Points ECG monodérivation en microvolts (T-63).
  Stream<PointECG> get pointsECG;

  /// Scan BLE à la recherche des H10 visibles (T-22). Retourne la liste des
  /// appareils détectés avec leur numéro de série.
  ///
  /// [onTrouve] est appelé À CHaque nouvelle détection, pour permettre un
  /// affichage en direct pendant le scan (retour utilisateur immédiat :
  /// un scan muet pendant 20 s fait croire à un échec).
  Future<List<H10Appareil>> scanner({
    Duration duree = const Duration(seconds: 8),
    void Function(H10Appareil)? onTrouve,
  });

  /// Connexion au H10 dont le numéro de série est [numeroSerie] (T-22).
  Future<void> connecter(String numeroSerie);

  /// Déconnexion volontaire (fin de journée uniquement).
  Future<void> deconnecter();

  /// Démarre le flux R-R continu (T-25).
  Future<void> demarrerFluxRR();

  /// Arrête le flux R-R.
  Future<void> arreterFluxRR();

  /// Démarre le flux ECG (~130 Hz, fenêtré — T-26).
  Future<void> demarrerFluxECG();

  /// Arrête le flux ECG.
  Future<void> arreterFluxECG();

  /// Libère les ressources (subscriptions, timers).
  void disposer();
}
