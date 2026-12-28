/// Source H10 réelle : flutter_blue_plus (scan) + plugin `polar` (flux).
///
/// Choix techniques (T-17, T-22) :
/// - le **scan** est fait par flutter_blue_plus, filtré sur les noms
///   « Polar H10 » ; le numéro de série est extrait du nom advertisé
///   (« Polar H10 12345678 ») — c'est lui qui est comparé à la configuration
///   du sujet (sélection automatique par n° de série, T-22) ;
/// - la **connexion et les flux** passent par le plugin communautaire `polar`
///   (choix n°1 acté par le promoteur), qui encapsule le SDK officiel
///   polar-sdk-android. Clause de repli documentée (T-17) : si la recette M0
///   (T-27, coexistence R-R + ECG) révèle une limite, un wrapper maison
///   Kotlin sur polar-sdk-android remplacera cette classe SANS changer
///   l'interface [H10Source] ni le notifier.
///
/// Flux utilisés :
/// - R-R continu : `startHrStreaming` — chaque échantillon HR contient la FC
///   (hr), les intervalles R-R (rrsMs) et l'état de contact des électrodes
///   (contactStatus, utilisé pour T-23) ;
/// - ECG fenêtré : `startEcgStreaming` — échantillons en microvolts avec
///   horodatage relatif du capteur.
///
/// Horodatage (choix d'implémentation documenté, à valider en revue
/// d'architecture) : les fichiers CSV portent l'heure BRUTE du smartphone
/// (T-49). Les paquets SDK arrivent groupés ; on ancre le DERNIER échantillon
/// du paquet à l'instant de réception (horloge smartphone) et on rekonstitue
/// les précédents par les deltas relatifs fournis par le capteur. La précision
/// absolue dépend de la latence de livraison BLE (constante en pratique) ;
/// l'offset mesuré le matin et la chronologie servent à l'alignement
/// a posteriori (kit §3). Ce point est vérifié à la recette M0 en comparant
/// les horodatages R-R et ECG sur une même fenêtre.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:polar/polar.dart';

import '../domain/modeles.dart';
import 'h10_source.dart';

class PolarH10Source implements H10Source {
  PolarH10Source({Polar? polar}) : _polar = polar ?? Polar();

  final Polar _polar;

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

  String? _deviceId;
  StreamSubscription<PolarDeviceInfo>? _subConnecte;
  StreamSubscription<PolarDeviceDisconnectedEvent>? _subDeconnecte;
  StreamSubscription<PolarBatteryLevelEvent>? _subBatterie;
  StreamSubscription<PolarHrData>? _subRR;
  StreamSubscription<PolarEcgData>? _subECG;

  /// Superviseur de reconnexion (T-24) : backoff exponentiel 1, 2, 4, 8…
  /// plafonné à 15 s, SANS limite de tentatives pendant la journée.
  /// Le SDK Polar tente déjà sa propre reconnexion automatique ; ce
  /// superviseur la double et garantit la journalisation de chaque étape.
  Timer? _timerReconnexion;
  int _tentativeReconnexion = 0;
  DateTime? _derniereDeconnexion;
  bool? _dernierContact;

  // --- Scan (T-22) --------------------------------------------------------

  @override
  Future<List<H10Appareil>> scanner({
    Duration duree = const Duration(seconds: 10),
  }) async {
    final Map<String, H10Appareil> trouves = <String, H10Appareil>{};
    final StreamSubscription<List<ScanResult>> sub =
        FlutterBluePlus.scanResults.listen((List<ScanResult> resultats) {
      for (final ScanResult r in resultats) {
        final String nom = r.device.advName.isNotEmpty
            ? r.device.advName
            : r.device.platformName;
        // Le nom advertisé du H10 : « Polar H10 <numeroDeSerie> ».
        final RegExp re = RegExp(r'Polar H10\s+([0-9A-Za-z]+)');
        final Match? m = re.firstMatch(nom);
        if (m != null) {
          final String serie = m.group(1)!;
          trouves[serie] = H10Appareil(
            numeroSerie: serie,
            nomAdvertise: nom,
            rssi: r.rssi,
          );
        }
      }
    });

    await FlutterBluePlus.startScan(
      withKeywords: const <String>['Polar'],
      timeout: duree,
      // T-21 : neverForLocation — on ne demande pas la localisation fine sur
      // Android 12+ ; sur Android ≤ 11 la permission location est déclarée
      // dans le manifest (maxSdkVersion 30).
      androidUsesFineLocation: false,
    );
    await Future<void>.delayed(duree);
    await FlutterBluePlus.stopScan();
    await sub.cancel();
    return trouves.values.toList();
  }

  // --- Connexion / reconnexion (T-22, T-24) --------------------------------

  @override
  Future<void> connecter(String numeroSerie) async {
    _deviceId = numeroSerie;
    _ecouterEvenementsSdk();
    _tentativeReconnexion = 0;
    await _polar.connectToDevice(numeroSerie, requestPermissions: true);
  }

  void _ecouterEvenementsSdk() {
    _subConnecte ??= _polar.deviceConnected.listen((PolarDeviceInfo info) {
      _tentativeReconnexion = 0;
      _timerReconnexion?.cancel();
      if (_derniereDeconnexion != null) {
        final int duree =
            DateTime.now().difference(_derniereDeconnexion!).inSeconds;
        _evenementsCtrl.add(EvenementH10(
          DateTime.now(),
          TypeEvenementH10.reconnexion,
          'serie=${info.deviceId};duree=${duree}s',
        ));
        _derniereDeconnexion = null;
      } else {
        _evenementsCtrl.add(EvenementH10(
          DateTime.now(),
          TypeEvenementH10.connexion,
          'serie=${info.deviceId}',
        ));
      }
    });

    _subDeconnecte ??=
        _polar.deviceDisconnected.listen((PolarDeviceDisconnectedEvent e) {
      _derniereDeconnexion = DateTime.now();
      _evenementsCtrl.add(EvenementH10(
        _derniereDeconnexion!,
        TypeEvenementH10.deconnexion,
        'serie=${e.info.deviceId}',
      ));
      _programmerReconnexion();
    });

    _subBatterie ??= _polar.batteryLevel.listen((PolarBatteryLevelEvent e) {
      _evenementsCtrl.add(EvenementH10(
        DateTime.now(),
        TypeEvenementH10.batterie,
        'serie=${e.identifier};pile=${e.level}%',
      ));
    });
  }

  /// Backoff exponentiel plafonné à 15 s, tentatives illimitées (T-24).
  void _programmerReconnexion() {
    if (_deviceId == null) return;
    _timerReconnexion?.cancel();
    final int exposant = math.min(_tentativeReconnexion, 4); // 1,2,4,8,16→15 s
    final int delaiS = math.min(1 << exposant, 15);
    _tentativeReconnexion++;
    _timerReconnexion = Timer(Duration(seconds: delaiS), () {
      final String? id = _deviceId;
      if (id != null) {
        _polar.connectToDevice(id, requestPermissions: false);
      }
    });
  }

  @override
  Future<void> deconnecter() async {
    _timerReconnexion?.cancel();
    final String? id = _deviceId;
    if (id != null) {
      await _polar.disconnectFromDevice(id);
    }
    _deviceId = null;
  }

  // --- Flux R-R (T-25) ------------------------------------------------------

  @override
  Future<void> demarrerFluxRR() async {
    final String? id = _deviceId;
    if (id == null) {
      throw StateError('Aucun H10 connecté : appeler connecter() d\'abord.');
    }
    await _subRR?.cancel();
    _subRR = _polar.startHrStreaming(id).listen((PolarHrData data) {
      final DateTime reception = DateTime.now();
      for (final PolarHrSample sample in data.samples) {
        // Contact électrodes (T-23) : on n'émet un événement que sur
        // changement d'état pour ne pas inonder le journal.
        if (_dernierContact != sample.contactStatus) {
          _dernierContact = sample.contactStatus;
          _evenementsCtrl.add(EvenementH10(
            reception,
            TypeEvenementH10.contactElectrodes,
            'contact=${sample.contactStatus}',
          ));
        }
        // Reconstruction des horodatages des battements (voir en-tête de
        // fichier) : dernier battement ancré à la réception, précédents par
        // soustraction cumulative des intervalles.
        final List<int> rrs = sample.rrsMs;
        if (rrs.isEmpty) continue;
        final List<BattementRR> battements = <BattementRR>[];
        DateTime t = reception.subtract(Duration(milliseconds: rrs.last));
        for (int i = rrs.length - 1; i >= 0; i--) {
          battements.add(BattementRR(t, rrs[i]));
          if (i > 0) {
            t = t.subtract(Duration(milliseconds: rrs[i - 1]));
          }
        }
        for (final BattementRR b in battements) {
          _battementsCtrl.add(b);
        }
      }
    });
  }

  @override
  Future<void> arreterFluxRR() async {
    await _subRR?.cancel();
    _subRR = null;
  }

  // --- Flux ECG fenêtré (T-26) ----------------------------------------------

  @override
  Future<void> demarrerFluxECG() async {
    final String? id = _deviceId;
    if (id == null) {
      throw StateError('Aucun H10 connecté : appeler connecter() d\'abord.');
    }
    await _subECG?.cancel();
    _subECG = _polar.startEcgStreaming(id).listen((PolarEcgData data) {
      if (data.samples.isEmpty) return;
      final DateTime reception = DateTime.now();
      final PolarEcgSample dernier = data.samples.last;
      for (final PolarEcgSample s in data.samples) {
        // Ancrage du dernier échantillon à la réception ; les autres par le
        // delta relatif du capteur (précision µs conservée, voir en-tête).
        final Duration delta = dernier.timeStamp.difference(s.timeStamp);
        final DateTime ts = reception.subtract(delta);
        _ecgCtrl.add(PointECG(ts, s.voltage));
      }
    });
  }

  @override
  Future<void> arreterFluxECG() async {
    await _subECG?.cancel();
    _subECG = null;
  }

  @override
  void disposer() {
    _timerReconnexion?.cancel();
    _subConnecte?.cancel();
    _subDeconnecte?.cancel();
    _subBatterie?.cancel();
    _subRR?.cancel();
    _subECG?.cancel();
    _evenementsCtrl.close();
    _battementsCtrl.close();
    _ecgCtrl.close();
  }
}
