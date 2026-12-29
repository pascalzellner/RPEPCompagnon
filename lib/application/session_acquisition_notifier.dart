/// Notifier central de la session d'acquisition (T-16, module A du CDC-T).
///
/// Responsabilités en M0 :
/// - configurer la journée (code sujet + n° de série H10) et créer
///   l'arborescence locale du sujet (T-36/T-59) ;
/// - piloter le scan et la connexion du H10 (T-22) ;
/// - démarrer/arrêter l'acquisition R-R continu (T-25) et l'ECG fenêtré
///   (T-26, bouton REPOS de test en M0) ;
/// - écrire les flux dans les CSV crash-safe (T-30/T-31) via [FluxCsvWriter] ;
/// - journaliser les événements H10 (T-24) et les overflows (T-31) ;
/// - persister l'état de session (T-32) et permettre la REPRISE après
///   coupure dans les MÊMES fichiers en append (T-32/T-78).
///
/// Ce que ce notifier NE fait PAS (frontières figées) :
/// - aucun calcul statistique sur les flux (T-25 : tout est calculé a
///   posteriori ; seule la FC lissée des 5 derniers R-R est calculée pour
///   l'affichage temps réel et la future alerte SVA, T-29) ;
/// - aucune décision de washout ni captation SpO₂ (frontière PC, §7) ;
/// - la machine à états complète du guidage arrive en M1 (T-38 à T-43).
///
/// Persistance : l'état est sauvegardé à chaque transition et au maximum
/// toutes les 15 s pendant l'acquisition. Les chronos sont basés sur
/// l'horloge murale (T-40) : après reprise, les décomptes restent exacts.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ble/h10_source.dart';
import '../data/contrats_stockage.dart';
import '../data/flux_csv_writer.dart';
import '../domain/formats_fichiers.dart';
import '../domain/horodatage.dart';
import '../domain/karvonen.dart';
import '../domain/modeles.dart';
import '../domain/session_state.dart';
import '../services/service_android.dart';
import 'providers.dart';

/// État immutable exposé aux écrans (T-16).
class SessionAcquisitionState {
  final EtatH10 h10;
  final SessionState session;
  final List<H10Appareil> appareilsTrouves;

  /// Les 5 derniers intervalles R-R (pour la FC lissée, T-29).
  final List<int> derniersRR;
  final int? fcLissee;

  final bool enregistrementActif;
  final bool ecgActif;
  final DateTime? debutAcquisition;

  /// Durée figée de la dernière acquisition, en ms (0 si jamais démarrée).
  ///
  /// Bug corrigé le 29/12/2026 : après « Arrêter l'acquisition », le chrono
  /// continuait de tourner car l'UI le recalculait depuis `debutAcquisition`
  /// sans tenir compte de l'arrêt. Désormais l'UI fige la durée à l'arrêt.
  final int dureeArretMs;

  /// Derniers événements du journal, plus récent en premier (max 30).
  final List<String> journalRecent;

  final String? messageErreur;
  final bool repriseDisponible;

  const SessionAcquisitionState({
    this.h10 = const EtatH10(),
    this.session = const SessionState(),
    this.appareilsTrouves = const <H10Appareil>[],
    this.derniersRR = const <int>[],
    this.fcLissee,
    this.enregistrementActif = false,
    this.ecgActif = false,
    this.debutAcquisition,
    this.dureeArretMs = 0,
    this.journalRecent = const <String>[],
    this.messageErreur,
    this.repriseDisponible = false,
  });

  SessionAcquisitionState copyWith({
    EtatH10? h10,
    SessionState? session,
    List<H10Appareil>? appareilsTrouves,
    List<int>? derniersRR,
    int? fcLissee,
    bool? enregistrementActif,
    bool? ecgActif,
    DateTime? debutAcquisition,
    int? dureeArretMs,
    List<String>? journalRecent,
    String? messageErreur,
    bool? repriseDisponible,
  }) {
    return SessionAcquisitionState(
      h10: h10 ?? this.h10,
      session: session ?? this.session,
      appareilsTrouves: appareilsTrouves ?? this.appareilsTrouves,
      derniersRR: derniersRR ?? this.derniersRR,
      fcLissee: fcLissee ?? this.fcLissee,
      enregistrementActif: enregistrementActif ?? this.enregistrementActif,
      ecgActif: ecgActif ?? this.ecgActif,
      debutAcquisition: debutAcquisition ?? this.debutAcquisition,
      dureeArretMs: dureeArretMs ?? this.dureeArretMs,
      journalRecent: journalRecent ?? this.journalRecent,
      messageErreur: messageErreur ?? this.messageErreur,
      repriseDisponible: repriseDisponible ?? this.repriseDisponible,
    );
  }
}

class SessionAcquisitionNotifier
    extends Notifier<SessionAcquisitionState> {
  late final H10Source _source;
  late final JournalSink _journal;
  late final SessionStore _store;
  late final Directory _racine;

  FluxCsvWriter? _writerRR;
  FluxCsvWriter? _writerECG;

  StreamSubscription<BattementRR>? _subBattement;
  StreamSubscription<PointECG>? _subECG;
  StreamSubscription<EvenementH10>? _subEvenement;

  DateTime? _dernierePersistance;

  @override
  SessionAcquisitionState build() {
    _source = ref.watch(h10SourceProvider);
    _journal = ref.watch(journalSinkProvider);
    _store = ref.watch(sessionStoreProvider);
    _racine = ref.watch(racineRepepProvider);

    _subBattement = _source.battements.listen(_onBattement);
    _subECG = _source.pointsECG.listen(_onPointECG);
    _subEvenement = _source.evenements.listen(_onEvenement);

    ref.onDispose(() {
      _subBattement?.cancel();
      _subECG?.cancel();
      _subEvenement?.cancel();
      _writerRR?.fermer();
      _writerECG?.fermer();
    });

    // Au premier build, on vérifie si une session reprenable existe (T-32).
    Future.microtask(verifierRepriseDisponible);
    return const SessionAcquisitionState();
  }

  // --- Utilitaires internes ------------------------------------------------

  void _ajouterJournalUI(EvenementH10 e) {
    final String ligne =
        '${Horodatage.isoSecondes(e.horodatage)} ${e.type.name} ${e.detail}';
    final List<String> recent = <String>[ligne, ...state.journalRecent];
    if (recent.length > 30) recent.removeLast();
    state = state.copyWith(journalRecent: recent);
  }

  /// Callback des writers (overflow tampon, erreur disque) → journal (T-31).
  void _surEvenementEcriture(String type, String detail) {
    final TypeEvenementH10 typeEvenement = type == 'BUFFER_OVERFLOW'
        ? TypeEvenementH10.bufferOverflow
        : TypeEvenementH10.coupure;
    final EvenementH10 e = EvenementH10(DateTime.now(), typeEvenement,
        '[$type] $detail');
    _journal.ecrire(e);
    _ajouterJournalUI(e);
  }

  Future<void> _persister() async {
    await _store.sauvegarder(state.session);
    _dernierePersistance = DateTime.now();
  }

  /// Persistance throttlée pendant l'acquisition (15 s) : les compteurs de
  /// lignes sont recalculés au QC depuis les fichiers ; l'essentiel pour la
  /// reprise (T-32) est la phase, les chemins de fichiers et l'horodatage de
  /// début, sauvegardés à chaque transition.
  Future<void> _persisterSiDue() async {
    final DateTime? derniere = _dernierePersistance;
    if (derniere == null ||
        DateTime.now().difference(derniere).inSeconds >= 15) {
      await _persister();
    }
  }

  String _cheminDossierSujet(String codeSujet, String dateJour) =>
      '${_racine.path}/$dateJour/${codeSujet}_$dateJour';

  // --- Configuration de la journée (T-36, M0 simplifié) ---------------------

  /// Configure la journée : valide le code sujet, crée l'arborescence locale
  /// du sujet (miroir du kit, T-59) et initialise la session persistée.
  ///
  /// En M1, cette étape sera précédée de l'import de la randomisation et du
  /// verrouillage complet (T-34 à T-36) ; les dossiers 01_oxymetre et
  /// 02_capture_usb ne sont JAMAIS créés par l'app (frontière PC figée).
  Future<void> configurerJournee({
    required String codeSujet,
    required String h10NumeroSerie,
  }) async {
    if (!FormatsFichiers.codeSujetValide(codeSujet)) {
      state = state.copyWith(
          messageErreur: 'Code sujet invalide : $codeSujet (S01-S24, P01-P04).');
      return;
    }
    final String dateJour = Horodatage.dateDuJour(DateTime.now());
    final String dossierSujet = _cheminDossierSujet(codeSujet, dateJour);
    for (final String sousDossier in ['03_h10', '04_crf', '05_qc']) {
      await Directory('$dossierSujet/$sousDossier').create(recursive: true);
    }

    final SessionState session = SessionState(
      codeSujet: codeSujet,
      dateJour: dateJour,
      phase: PhaseSession.configuree,
      h10NumeroSerie: h10NumeroSerie,
      cheminFichierRR:
          '$dossierSujet/03_h10/${FormatsFichiers.nomFichierRR(codeSujet, dateJour)}',
      cheminFichierECG:
          '$dossierSujet/03_h10/${FormatsFichiers.nomFichierECG(codeSujet, dateJour)}',
    );
    state = state.copyWith(
      session: session,
      h10: state.h10.copyWith(numeroSerie: h10NumeroSerie),
      messageErreur: null,
    );
    await _persister();
  }

  // --- Scan / connexion (T-22, T-23) ----------------------------------------

  Future<void> scanner() async {
    state = state.copyWith(
      h10: state.h10.copyWith(connexion: EtatConnexionH10.scanEnCours),
      appareilsTrouves: <H10Appareil>[],
      messageErreur: null,
    );
    try {
      // Chaque détection met à jour l'état IMMÉDIATEMENT (affichage en direct
      // pendant le scan) : l'utilisateur voit le H10 apparaître au lieu
      // d'attendre silencieusement la fin du scan.
      final List<H10Appareil> appareils = await _source.scanner(
        onTrouve: (H10Appareil a) {
          state = state.copyWith(
            appareilsTrouves: <H10Appareil>[...state.appareilsTrouves, a],
          );
        },
      );
      state = state.copyWith(
        appareilsTrouves: appareils,
        h10: state.h10.copyWith(connexion: EtatConnexionH10.deconnecte),
        messageErreur: appareils.isEmpty
            ? 'Aucun H10 détecté. Vérifiez que la ceinture est portée (elle se réveille au contact) et non connectée à un autre appareil.'
            : null,
      );
    } catch (e) {
      state = state.copyWith(
        h10: state.h10.copyWith(connexion: EtatConnexionH10.deconnecte),
        messageErreur: 'Erreur de scan BLE : $e',
      );
    }
  }

  Future<void> connecter(String numeroSerie) async {
    state = state.copyWith(
      h10: state.h10.copyWith(connexion: EtatConnexionH10.connexionEnCours),
      messageErreur: null,
    );
    try {
      await _source.connecter(numeroSerie);
      state = state.copyWith(
        h10: state.h10.copyWith(
          connexion: EtatConnexionH10.connecte,
          numeroSerie: numeroSerie,
        ),
      );
    } catch (e) {
      state = state.copyWith(
        h10: state.h10.copyWith(connexion: EtatConnexionH10.deconnecte),
        messageErreur: 'Erreur de connexion H10 : $e',
      );
    }
  }

  // --- Acquisition (T-25, T-26, T-30) ----------------------------------------

  /// Démarre l'acquisition R-R continu : ouvre le writer CSV (append),
  /// démarre le service en avant-plan (T-19) et le flux H10.
  Future<void> demarrerAcquisition() async {
    final SessionState session = state.session;
    if (session.codeSujet == null || session.cheminFichierRR == null) {
      state = state.copyWith(
          messageErreur: 'Configurer la journée avant de démarrer.');
      return;
    }
    if (state.h10.connexion != EtatConnexionH10.connecte) {
      state = state.copyWith(messageErreur: 'Le H10 n\'est pas connecté.');
      return;
    }
    try {
      _writerRR ??= await FluxCsvWriter.ouvrir(
        fichier: File(session.cheminFichierRR!),
        entete: FormatsFichiers.enteteRR,
        surEvenement: _surEvenementEcriture,
      );
      await ServiceAndroid.demarrerService(
        texte: 'Acquisition R-R — sujet ${session.codeSujet}',
      );
      await _source.demarrerFluxRR();

      final DateTime debut = DateTime.now();
      final SessionState nouvelleSession = session.copyWith(
        phase: PhaseSession.acquisitionRR,
        debutAcquisitionIso: Horodatage.isoMillisecondes(debut),
      );
      state = state.copyWith(
        session: nouvelleSession,
        enregistrementActif: true,
        debutAcquisition: debut,
        dureeArretMs: 0, // nouveau départ : on réinitialise la durée figée
        messageErreur: null,
      );
      await _persister();
    } catch (e) {
      state = state.copyWith(messageErreur: 'Démarrage acquisition : $e');
    }
  }

  /// Arrête l'acquisition : flush + fermeture des writers (T-30), arrêt des
  /// flux et du service en avant-plan.
  Future<void> arreterAcquisition() async {
    await _source.arreterFluxRR();
    await _source.arreterFluxECG();
    await _writerRR?.fermer();
    await _writerECG?.fermer();
    _writerRR = null;
    _writerECG = null;
    await ServiceAndroid.arreterService();
    // On fige la durée écoulée AVANT de passer en état « arrêté » (correctif
    // du chrono qui continuait de tourner après l'arrêt, 29/12/2026).
    final DateTime? debut = state.debutAcquisition;
    final int dureeMs = debut != null
        ? DateTime.now().difference(debut).inMilliseconds
        : state.dureeArretMs;
    state = state.copyWith(
      session: state.session.copyWith(phase: PhaseSession.configuree),
      enregistrementActif: false,
      ecgActif: false,
      dureeArretMs: dureeMs,
    );
    await _persister();
  }

  /// Bouton REPOS de test (M0) : bascule l'ECG fenêtré (T-26).
  ///
  /// Le flush du writer R-R est déclenché à chaque transition (T-30 :
  /// « flush à chaque changement de phase »). Le fichier de marqueurs
  /// REPOS_DEBUT/FIN (T-64) sera ajouté en M1 avec la machine à états.
  Future<void> basculerECG() async {
    if (state.ecgActif) {
      await _source.arreterFluxECG();
      await _writerRR?.flush();
      await _writerECG?.fermer();
      _writerECG = null;
      state = state.copyWith(ecgActif: false);
    } else {
      final String? chemin = state.session.cheminFichierECG;
      if (chemin == null) {
        state = state.copyWith(messageErreur: 'Session non configurée.');
        return;
      }
      _writerECG ??= await FluxCsvWriter.ouvrir(
        fichier: File(chemin),
        entete: FormatsFichiers.enteteECG,
        surEvenement: _surEvenementEcriture,
      );
      await _writerRR?.flush();
      await _source.demarrerFluxECG();
      state = state.copyWith(ecgActif: true);
    }
    await _persister();
  }

  // --- Flux entrants ---------------------------------------------------------

  void _onBattement(BattementRR b) {
    final FluxCsvWriter? writer = _writerRR;
    if (writer == null) return;
    // Aucune valeur n'est filtrée : les intervalles bruts, y compris
    // suspects, sont écrits (T-25). Le formatage est celui de T-62.
    writer.ajouter(FormatsFichiers.ligneRR(
      Horodatage.isoMillisecondes(b.horodatage),
      b.rrMs,
    ));

    final List<int> derniers = <int>[...state.derniersRR, b.rrMs];
    if (derniers.length > 5) derniers.removeAt(0);
    final SessionState session = state.session.copyWith(
      lignesRR: writer.lignesFlushees + writer.lignesEnTampon,
    );
    state = state.copyWith(
      session: session,
      derniersRR: derniers,
      fcLissee: Karvonen.fCLissee5DerniersRR(derniers),
      h10: state.h10.copyWith(
        dernierBattement: b.horodatage,
        lignesEcritesRR: writer.lignesFlushees + writer.lignesEnTampon,
      ),
    );
    _persisterSiDue();
  }

  void _onPointECG(PointECG p) {
    final FluxCsvWriter? writer = _writerECG;
    if (writer == null) return;
    writer.ajouter(FormatsFichiers.ligneECG(
      Horodatage.isoMillisecondes(p.horodatage),
      p.microvolts,
    ));
    state = state.copyWith(
      session: state.session.copyWith(
        lignesECG: writer.lignesFlushees + writer.lignesEnTampon,
      ),
      h10: state.h10.copyWith(
        lignesEcritesECG: writer.lignesFlushees + writer.lignesEnTampon,
      ),
    );
  }

  void _onEvenement(EvenementH10 e) {
    _journal.ecrire(e);
    _ajouterJournalUI(e);

    EtatH10 h10 = state.h10;
    SessionState session = state.session;
    switch (e.type) {
      case TypeEvenementH10.connexion:
      case TypeEvenementH10.reconnexion:
        h10 = h10.copyWith(connexion: EtatConnexionH10.connecte);
      case TypeEvenementH10.deconnexion:
        h10 = h10.copyWith(
          connexion: EtatConnexionH10.deconnecte,
          cumulDeconnexions: h10.cumulDeconnexions + 1,
        );
        session = session.copyWith(
          cumulDeconnexions: session.cumulDeconnexions + 1,
        );
      case TypeEvenementH10.batterie:
        final RegExp re = RegExp(r'pile=([0-9]+)%');
        final Match? m = re.firstMatch(e.detail);
        if (m != null) {
          h10 = h10.copyWith(pilePourcent: int.parse(m.group(1)!));
        }
      case TypeEvenementH10.contactElectrodes:
        final RegExp re = RegExp(r'contact=(true|false)');
        final Match? m = re.firstMatch(e.detail);
        if (m != null) {
          h10 = h10.copyWith(contactElectrodes: m.group(1) == 'true');
        }
      case TypeEvenementH10.bufferOverflow:
      case TypeEvenementH10.coupure:
        break;
    }
    state = state.copyWith(h10: h10, session: session);
    _persisterSiDue();
  }

  // --- Reprise après coupure (T-32, T-78) -------------------------------------

  /// Vérifie si une session reprenable existe (appelé au démarrage).
  Future<void> verifierRepriseDisponible() async {
    final SessionState? session = await _store.lire();
    state = state.copyWith(
      repriseDisponible: session?.estReprenable ?? false,
    );
  }

  /// Restaure l'état exact d'avant coupure et rouvre les MÊMES fichiers en
  /// append (T-32). Si une coupure/redémarrage a été détecté par le
  /// BootReceiver, l'événement est journalisé (EVENEMENT_COUPURE).
  ///
  /// Retourne true si une reprise a été effectuée.
  Future<bool> reprendreSession({bool coupureDetectee = false}) async {
    final SessionState? session = await _store.lire();
    if (session == null || !session.estReprenable) return false;

    if (coupureDetectee) {
      final EvenementH10 e = EvenementH10(
        DateTime.now(),
        TypeEvenementH10.coupure,
        'redemarrage detecte ; reprise de la session ${session.codeSujet}',
      );
      await _journal.ecrire(e);
      _ajouterJournalUI(e);
    }

    // restauration bit à bit de l'état persisté (T-78)
    state = state.copyWith(
      session: session,
      repriseDisponible: false,
      h10: state.h10.copyWith(
        numeroSerie: session.h10NumeroSerie,
        cumulDeconnexions: session.cumulDeconnexions,
        lignesEcritesRR: session.lignesRR,
        lignesEcritesECG: session.lignesECG,
      ),
    );

    // Réouverture des fichiers dans lesquels l'acquisition continuera (append).
    if (session.cheminFichierRR != null) {
      _writerRR = await FluxCsvWriter.ouvrir(
        fichier: File(session.cheminFichierRR!),
        entete: FormatsFichiers.enteteRR,
        surEvenement: _surEvenementEcriture,
      );
    }
    if (session.phase == PhaseSession.acquisitionRR) {
      final DateTime? debut = session.debutAcquisitionIso != null
          ? DateTime.tryParse(session.debutAcquisitionIso!)
          : null;
      await ServiceAndroid.demarrerService(
        texte: 'Reprise acquisition — sujet ${session.codeSujet}',
      );
      if (session.h10NumeroSerie != null) {
        await connecter(session.h10NumeroSerie!);
        await _source.demarrerFluxRR();
      }
      state = state.copyWith(
        enregistrementActif: true,
        debutAcquisition: debut,
      );
    }
    await _persister();
    return true;
  }
}
