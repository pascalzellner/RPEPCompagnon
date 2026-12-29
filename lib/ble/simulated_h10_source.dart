/// Source H10 SIMULÉE (T-79) pour les tests d'intégration sur VM.
///
/// Rejoue des scénarios sans matériel : journée nominale, déconnexions en
/// rafale, coupure en milieu de séance, pertes de paquets. Le comportement
/// est DÉTERMINISTE (graine aléatoire fixe + horloge injectable) pour que les
/// fichiers produits soient comparables bit à bit à des fichiers de référence
/// (T-79/T-81).
///
/// Exemple de scenario piloté par le test :
///   final source = SimulatedH10Source(
///     horloge: () => tempsFictif,       // horloge contrôlée par le test
///     graine: 42,                        // RR reproductibles
///     periodeRR: const Duration(seconds: 1),
///   );
///   source.simulerDeconnexion();         // déconnexion en rafale
library;

import 'dart:async';
import 'dart:math' as math;

import '../domain/modeles.dart';
import 'h10_source.dart';

class SimulatedH10Source implements H10Source {
  SimulatedH10Source({
    DateTime Function()? horloge,
    int graine = 42,
    this.periodeRR = const Duration(seconds: 1),
    this.periodeECG = const Duration(milliseconds: 8),
    this.numeroSerie = 'SIM00001',
  })  : _horloge = horloge ?? DateTime.now,
        _random = math.Random(graine);

  /// Horloge injectable (DateTime.now en production de test « temps réel »,
  /// horloge fictive dans les tests déterministes).
  final DateTime Function() _horloge;
  final math.Random _random;

  /// Période entre deux battements simulés (1 s par défaut ≈ 60 bpm).
  final Duration periodeRR;

  /// Période entre deux points ECG simulés (8 ms ≈ 125 Hz, proche du 130 Hz
  /// réel ; ajustable pour accélérer les tests).
  final Duration periodeECG;

  final String numeroSerie;

  final StreamController<EvenementH10> _evenementsCtrl =
      StreamController<EvenementH10>.broadcast();
  final StreamController<BattementRR> _battementsCtrl =
      StreamController<BattementRR>.broadcast();
  final StreamController<PointECG> _ecgCtrl =
      StreamController<PointECG>.broadcast();

  @override
  Stream<EvenementH10> get evenements => _evenementsCtrl.stream;
  @override
  Stream<BattementRR> get battements => _battementsCtrl.stream;
  @override
  Stream<PointECG> get pointsECG => _ecgCtrl.stream;

  Timer? _timerRR;
  Timer? _timerECG;
  bool _connecte = false;
  int _indexECG = 0;

  @override
  Future<List<H10Appareil>> scanner({
    Duration duree = const Duration(seconds: 10),
    void Function(H10Appareil)? onTrouve,
  }) async {
    // Simule un scan de 200 ms quel que soit `duree` (tests rapides).
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final H10Appareil appareil = H10Appareil(
      numeroSerie: numeroSerie,
      nomAdvertise: 'Polar H10 $numeroSerie',
      rssi: -50,
    );
    onTrouve?.call(appareil);
    return <H10Appareil>[appareil];
  }

  @override
  Future<void> connecter(String pNumeroSerie) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _connecte = true;
    _evenementsCtrl.add(EvenementH10(
      _horloge(),
      TypeEvenementH10.connexion,
      'serie=$pNumeroSerie',
    ));
    _evenementsCtrl.add(EvenementH10(
      _horloge(),
      TypeEvenementH10.batterie,
      'serie=$pNumeroSerie;pile=95%',
    ));
  }

  @override
  Future<void> deconnecter() async {
    _connecte = false;
    arreterFluxRR();
    arreterFluxECG();
  }

  /// Déclenche une déconnexion simulée suivie d'une reconnexion automatique
  /// après [delaiReconnexion] (scénario « déconnexions en rafale », T-79).
  void simulerDeconnexion({
    Duration delaiReconnexion = const Duration(seconds: 2),
  }) {
    if (!_connecte) return;
    _connecte = false;
    _evenementsCtrl.add(EvenementH10(
      _horloge(),
      TypeEvenementH10.deconnexion,
      'serie=$numeroSerie',
    ));
    Timer(delaiReconnexion, () {
      _connecte = true;
      _evenementsCtrl.add(EvenementH10(
        _horloge(),
        TypeEvenementH10.reconnexion,
        'serie=$numeroSerie;duree=${delaiReconnexion.inSeconds}s',
      ));
    });
  }

  @override
  Future<void> demarrerFluxRR() async {
    _timerRR?.cancel();
    _timerRR = Timer.periodic(periodeRR, (_) {
      if (!_connecte) return; // perte de paquets pendant la déconnexion
      // RR autour de 850 ms ± 60 ms, deterministe via la graine.
      final int rr = 850 + (_random.nextInt(121) - 60);
      _battementsCtrl.add(BattementRR(_horloge(), rr));
    });
  }

  @override
  Future<void> arreterFluxRR() async {
    _timerRR?.cancel();
    _timerRR = null;
  }

  @override
  Future<void> demarrerFluxECG() async {
    _timerECG?.cancel();
    _timerECG = Timer.periodic(periodeECG, (_) {
      if (!_connecte) return;
      // Signal simulé : sinusoïde à 130 échantillons/période, amplitude
      // 500 µV, pour vérifier les formats et la segmentation a posteriori.
      final double phase = 2 * math.pi * (_indexECG % 130) / 130;
      final int microvolts = (500 * math.sin(phase)).round();
      _ecgCtrl.add(PointECG(_horloge(), microvolts));
      _indexECG++;
    });
  }

  @override
  Future<void> arreterFluxECG() async {
    _timerECG?.cancel();
    _timerECG = null;
  }

  @override
  void disposer() {
    _timerRR?.cancel();
    _timerECG?.cancel();
    _evenementsCtrl.close();
    _battementsCtrl.close();
    _ecgCtrl.close();
  }
}
