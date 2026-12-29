/// Test d'intégration « journée simulée » (T-79).
///
/// Rejoue des scénarios complets SANS matériel, via la source H10 simulée
/// injectée en provider (T-16/T-79) et des stores en mémoire :
/// 1. journée nominale avec ECG fenêtré et déconnexions en rafale :
///    vérifie les fichiers produits (noms, en-têtes, formats de lignes),
///    le journal des événements et la session persistée ;
/// 2. reprise après coupure (T-32) : un nouveau conteneur Riverpod (nouvelle
///    « vie » de l'app) reprend la session et continue dans les MÊMES
///    fichiers en append, sans dupliquer les titres.
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/application/providers.dart';
import 'package:repepcompagnon/application/session_acquisition_notifier.dart';
import 'package:repepcompagnon/ble/simulated_h10_source.dart';
import 'package:repepcompagnon/data/contrats_stockage.dart';
import 'package:repepcompagnon/domain/modeles.dart';
import 'package:repepcompagnon/domain/session_state.dart';

void main() {
  // Nécessaire pour les appels MethodChannel (ServiceAndroid) dans les tests :
  // sans binding initialisé, invokeMethod lève « Binding has not yet been
  // initialized ». Les plugins natifs sont absents sur VM → les appels sont
  // interceptés par les gardes MissingPluginException de ServiceAndroid.
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late MemoJournalSink journal;
  late MemoSessionStore store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('repep_integration');
    journal = MemoJournalSink();
    store = MemoSessionStore();
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  ProviderContainer conteneur(SimulatedH10Source source) {
    return ProviderContainer(overrides: <Override>[
      h10SourceProvider.overrideWithValue(source),
      journalSinkProvider.overrideWithValue(journal),
      sessionStoreProvider.overrideWithValue(store),
      racineRepepProvider.overrideWithValue(temp),
    ]);
  }

  /// Expression régulière d'une ligne de flux R-R (T-62) :
  /// `AAAA-MM-JJ HH:MM:SS.mmm,rr_ms`.
  final RegExp regexLigneRR =
      RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3},\d+$');

  /// Expression régulière d'une ligne ECG (T-63) : microvolts relatifs.
  final RegExp regexLigneECG =
      RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3},-?\d+$');

  test('journée nominale + ECG fenêtré + déconnexions en rafale (T-79)',
      () async {
    final SimulatedH10Source source = SimulatedH10Source(
      periodeRR: const Duration(milliseconds: 50),
      periodeECG: const Duration(milliseconds: 10),
    );
    final ProviderContainer container = conteneur(source);
    final SessionAcquisitionNotifier notifier =
        container.read(sessionAcquisitionProvider.notifier);

    await notifier.configurerJournee(
      codeSujet: 'P01',
      h10NumeroSerie: 'SIM00001',
    );
    await notifier.connecter('SIM00001');
    expect(
      container.read(sessionAcquisitionProvider).h10.connexion,
      EtatConnexionH10.connecte,
    );

    await notifier.demarrerAcquisition();
    expect(
      container.read(sessionAcquisitionProvider).enregistrementActif,
      isTrue,
    );

    await Future<void>.delayed(const Duration(milliseconds: 400));
    await notifier.basculerECG(); // fenêtre REPOS : ECG on
    expect(container.read(sessionAcquisitionProvider).ecgActif, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 300));

    // Déconnexions en rafale : les battements pendant la coupure sont perdus
    // (comportement réel), les événements sont journalisés.
    source.simulerDeconnexion(
        delaiReconnexion: const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 300));

    await notifier.basculerECG(); // fin de fenêtre REPOS
    await notifier.arreterAcquisition();
    container.dispose();
    source.disposer();

    // --- Fichiers produits -------------------------------------------------
    final SessionState? session = await store.lire();
    expect(session, isNotNull);
    expect(session!.codeSujet, 'P01');
    expect(session.lignesRR, greaterThan(0));

    final File fichierRR = File(session.cheminFichierRR!);
    expect(await fichierRR.exists(), isTrue);
    final List<String> lignesRR =
        await fichierRR.readAsLines();
    expect(lignesRR.first, 'timestamp_iso,rr_ms');
    expect(lignesRR.length, greaterThan(2));
    for (final String ligne in lignesRR.skip(1)) {
      expect(regexLigneRR.hasMatch(ligne), isTrue,
          reason: 'Ligne R-R mal formée : $ligne');
    }

    final File fichierECG = File(session.cheminFichierECG!);
    expect(await fichierECG.exists(), isTrue);
    final List<String> lignesECG = await fichierECG.readAsLines();
    expect(lignesECG.first, 'timestamp_iso,microvolts');
    expect(lignesECG.length, greaterThan(2));
    for (final String ligne in lignesECG.skip(1)) {
      expect(regexLigneECG.hasMatch(ligne), isTrue,
          reason: 'Ligne ECG mal formée : $ligne');
    }

    // --- Arborescence miroir du kit (T-59) ---------------------------------
    expect(
      await Directory('${temp.path}/${session.dateJour}/P01_${session.dateJour}/03_h10')
          .exists(),
      isTrue,
    );
    // Frontière figée : les dossiers PC ne sont PAS créés par l'app.
    expect(
      await Directory('${temp.path}/${session.dateJour}/P01_${session.dateJour}/01_oxymetre')
          .exists(),
      isFalse,
    );

    // --- Journal des événements (T-24) --------------------------------------
    final List<EvenementH10> evenements = await journal.tous();
    final List<TypeEvenementH10> types =
        evenements.map((e) => e.type).toList();
    expect(types, contains(TypeEvenementH10.connexion));
    expect(types, contains(TypeEvenementH10.deconnexion));
    expect(types, contains(TypeEvenementH10.reconnexion));
    expect(session.cumulDeconnexions, greaterThanOrEqualTo(1));
  });

  test('reprise après coupure : append dans les mêmes fichiers (T-32)',
      () async {
    // --- « Première vie » de l'app : acquisition puis crash ---------------
    final SimulatedH10Source source1 = SimulatedH10Source(
      periodeRR: const Duration(milliseconds: 50),
    );
    final ProviderContainer container1 = conteneur(source1);
    final SessionAcquisitionNotifier notifier1 =
        container1.read(sessionAcquisitionProvider.notifier);

    await notifier1.configurerJournee(
      codeSujet: 'P01',
      h10NumeroSerie: 'SIM00001',
    );
    await notifier1.connecter('SIM00001');
    await notifier1.demarrerAcquisition();
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final SessionState? avantCrash = await store.lire();
    final String cheminRR = avantCrash!.cheminFichierRR!;
    final int lignesAvant =
        (await File(cheminRR).readAsLines()).length;

    // Crash simulé : on dispose le conteneur SANS appeler arreterAcquisition.
    // La phase persistée reste « acquisitionRR ».
    container1.dispose();
    source1.disposer();
    // Temporisation de robustesse : le flush déclenché par onDispose est
    // asynchrone ; on attend qu'il se termine avant de rouvrir le MÊME
    // fichier (sinon course entre les deux handles sous Windows → test
    // instable, constaté le 29/12/2026).
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect((await store.lire())!.phase, PhaseSession.acquisitionRR);

    // --- « Seconde vie » : reprise -----------------------------------------
    final SimulatedH10Source source2 = SimulatedH10Source(
      periodeRR: const Duration(milliseconds: 50),
    );
    final ProviderContainer container2 = conteneur(source2);
    final SessionAcquisitionNotifier notifier2 =
        container2.read(sessionAcquisitionProvider.notifier);

    final bool reprise =
        await notifier2.reprendreSession(coupureDetectee: true);
    expect(reprise, isTrue);
    expect(
      container2.read(sessionAcquisitionProvider).enregistrementActif,
      isTrue,
      reason: 'L\'acquisition doit redémarrer après reprise',
    );
    expect(
      container2.read(sessionAcquisitionProvider).session.codeSujet,
      'P01',
      reason: 'État restauré à l\'identique (T-78)',
    );

    await Future<void>.delayed(const Duration(milliseconds: 500));
    await notifier2.arreterAcquisition();
    container2.dispose();
    source2.disposer();

    // --- Vérifications ------------------------------------------------------
    final List<String> lignes = await File(cheminRR).readAsLines();
    expect(
      'timestamp_iso,rr_ms'.allMatches(lignes.join('\n')).length,
      1,
      reason: 'Titre non dupliqué à la reprise',
    );
    expect(lignes.length, greaterThan(lignesAvant),
        reason: 'Les nouvelles données sont ajoutées à la suite (append)');

    final List<EvenementH10> evenements = await journal.tous();
    expect(
      evenements.any((e) => e.type == TypeEvenementH10.coupure),
      isTrue,
      reason: 'La coupure doit être journalisée (EVENEMENT_COUPURE)',
    );
  });
}
