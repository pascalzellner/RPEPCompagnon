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
  //
  // Leçon du 29/12/2026 (test sur HyperOS) : le filtre matériel `withKeywords`
  // et l'attente silencieuse de fin de scan donnaient un écran muet alors que
  // le H10 était bien détectable par d'autres apps. On scanne donc SANS filtre
  // matériel (filtrage « polar » fait en Dart sur le nom), on remonte chaque
  // détection immédiatement via [onTrouve], et on replie sur la recherche
  // native du SDK Polar si le scan fbp ne trouve rien.

  @override
  Future<List<H10Appareil>> scanner({
    Duration duree = const Duration(seconds: 8),
    void Function(H10Appareil)? onTrouve,
  }) async {
    final Map<String, H10Appareil> trouves = <String, H10Appareil>{};

    void ajouter(H10Appareil a) {
      if (trouves.containsKey(a.numeroSerie)) return;
      trouves[a.numeroSerie] = a;
      onTrouve?.call(a);
    }

    // Méthode 1 : flutter_blue_plus, sans filtre matériel.
    final StreamSubscription<List<ScanResult>> sub =
        FlutterBluePlus.scanResults.listen((List<ScanResult> resultats) {
      for (final ScanResult r in resultats) {
        final String nom = r.device.advName.isNotEmpty
            ? r.device.advName
            : r.device.platformName;
        if (!nom.toLowerCase().contains('polar')) continue;
        // Nom advertisé du H10 : « Polar H10 <numeroDeSerie> ». À défaut de
        // série lisible dans le nom, on utilise l'identifiant BLE (MAC) comme
        // identifiant de secours.
        final Match? m = RegExp(r'Polar H10\s*([0-9A-Za-z]+)', caseSensitive: false)
            .firstMatch(nom);
        final String serie = m != null ? m.group(1)! : r.device.remoteId.toString();
        ajouter(H10Appareil(
          numeroSerie: serie,
          nomAdvertise: nom,
          rssi: r.rssi,
        ));
      }
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: duree,
        // T-21 : neverForLocation — pas de localisation fine sur Android 12+.
        androidUsesFineLocation: false,
      );
      // Petite marge après le timeout pour laisser arriver les derniers
      // résultats avant l'arrêt.
      await Future<void>.delayed(duree + const Duration(milliseconds: 500));
      await FlutterBluePlus.stopScan();
    } finally {
      await sub.cancel();
    }

    // Méthode 2 (repli) : recherche native du SDK Polar, réputée fiable avec
    // le H10. Elle fournit directement le « device id » = n° de série.
    if (trouves.isEmpty) {
      final StreamSubscription<PolarDeviceInfo> subPolar =
          _polar.searchForDevice().listen((PolarDeviceInfo info) {
        ajouter(H10Appareil(
          numeroSerie: info.deviceId,
          nomAdvertise: info.name,
          rssi: info.rssi,
        ));
      });
      await Future<void>.delayed(duree);
      await subPolar.cancel();
    }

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
