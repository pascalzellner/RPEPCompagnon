/// Test d'intégration de l'ARRÊT d'acquisition (bug du chrono, 29/12/2026).
///
/// Vérifie qu'après « Arrêter l'acquisition » :
/// - l'état passe bien en « arrêté » avec la durée figée (dureeArretMs) ;
/// - la phase redevient « configuree » ;
/// - SURTOUT : plus aucune écriture n'a lieu dans le fichier R-R après
///   l'arrêt (l'arrêt réel avait bien fonctionné sur le terrain ; seul
///   l'affichage du chrono était bogué — ce test verrouille les deux).
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/application/providers.dart';
import 'package:repepcompagnon/application/session_acquisition_notifier.dart';
import 'package:repepcompagnon/ble/simulated_h10_source.dart';
import 'package:repepcompagnon/data/contrats_stockage.dart';
import 'package:repepcompagnon/domain/session_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('arrêt : durée figée et aucune écriture après arrêt', () async {
    final Directory temp = await Directory.systemTemp.createTemp('repep_arret');
    final SimulatedH10Source source = SimulatedH10Source(
      periodeRR: const Duration(milliseconds: 50),
    );
    final MemoSessionStore store = MemoSessionStore();
    final ProviderContainer container = ProviderContainer(overrides: <Override>[
      h10SourceProvider.overrideWithValue(source),
      journalSinkProvider.overrideWithValue(MemoJournalSink()),
      sessionStoreProvider.overrideWithValue(store),
      racineRepepProvider.overrideWithValue(temp),
    ]);
    final SessionAcquisitionNotifier notifier =
        container.read(sessionAcquisitionProvider.notifier);

    await notifier.configurerJournee(
        codeSujet: 'P01', h10NumeroSerie: 'SIM00001');
    await notifier.connecter('SIM00001');
    await notifier.demarrerAcquisition();
    await Future<void>.delayed(const Duration(milliseconds: 400));

    await notifier.arreterAcquisition();

    final SessionAcquisitionState etat =
        container.read(sessionAcquisitionProvider);
    expect(etat.enregistrementActif, isFalse);
    expect(etat.dureeArretMs, greaterThanOrEqualTo(300),
        reason: 'La durée figée doit correspondre au temps écoulé');
    expect(etat.ecgActif, isFalse);
    expect(etat.session.phase, PhaseSession.configuree);

    final SessionState? session = await store.lire();
    final File fichier = File(session!.cheminFichierRR!);
    final int lignesApresArret = (await fichier.readAsLines()).length;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final int lignesEncore = (await fichier.readAsLines()).length;
    expect(lignesEncore, lignesApresArret,
        reason: 'Aucune écriture ne doit avoir lieu après l’arrêt');

    container.dispose();
    source.disposer();
    await temp.delete(recursive: true);
  });
}
