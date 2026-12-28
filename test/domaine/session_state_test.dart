/// Tests de la persistance de session (T-32, T-78).
///
/// Propriété clé (T-78) : l'état restauré après sérialisation /
/// désérialisation est IDENTIQUE bit à bit à l'état d'avant coupure, pour
/// TOUTE phase. On compare les chaînes JSON canoniques.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/data/contrats_stockage.dart';
import 'package:repepcompagnon/domain/session_state.dart';

void main() {
  SessionState sessionComplete(PhaseSession phase) => SessionState(
        codeSujet: 'P01',
        dateJour: '2027-01-12',
        phase: phase,
        h10NumeroSerie: '12345678',
        cheminFichierRR: '/REPEP/2027-01-12/P01_2027-01-12/03_h10/P01_2027-01-12_rr.csv',
        cheminFichierECG: '/REPEP/2027-01-12/P01_2027-01-12/03_h10/P01_2027-01-12_ecg.csv',
        debutAcquisitionIso: '2027-01-12 09:46:02.113',
        lignesRR: 32400,
        lignesECG: 125000,
        cumulDeconnexions: 3,
        deconnexionsDureeCumuleeS: 42,
        coupureJournalisee: true,
      );

  group('Propriété bit à bit (T-78)', () {
    test('pour TOUTE phase, y compris les compteurs et chemins', () {
      for (final PhaseSession phase in PhaseSession.values) {
        final SessionState avant = sessionComplete(phase);
        final String jsonAvant = avant.toJsonString();

        final SessionState apres = SessionState.fromJsonString(jsonAvant);
        final String jsonApres = apres.toJsonString();

        expect(jsonApres, jsonAvant,
            reason: 'Écart bit à bit pour la phase $phase');
      }
    });

    test('état vide (init) également stable', () {
      const SessionState vide = SessionState();
      expect(
        SessionState.fromJsonString(vide.toJsonString()).toJsonString(),
        vide.toJsonString(),
      );
    });
  });

  group('Reprenabilité (T-32)', () {
    test('session configurée ou en acquisition → reprenable', () {
      expect(sessionComplete(PhaseSession.configuree).estReprenable, isTrue);
      expect(sessionComplete(PhaseSession.acquisitionRR).estReprenable, isTrue);
    });

    test('init / finalisée / sans sujet → non reprenable', () {
      expect(sessionComplete(PhaseSession.init).estReprenable, isFalse);
      expect(sessionComplete(PhaseSession.finalisee).estReprenable, isFalse);
      expect(const SessionState().estReprenable, isFalse);
    });
  });

  group('Doublure MemoSessionStore (T-79)', () {
    test('sauvegarde puis lecture : état identique bit à bit', () async {
      final MemoSessionStore store = MemoSessionStore();
      final SessionState avant = sessionComplete(PhaseSession.acquisitionRR);
      await store.sauvegarder(avant);
      final SessionState? lu = await store.lire();
      expect(lu, isNotNull);
      expect(lu!.toJsonString(), avant.toJsonString());
    });

    test('effacer réinitialise (T-58, M2)', () async {
      final MemoSessionStore store = MemoSessionStore();
      await store.sauvegarder(sessionComplete(PhaseSession.configuree));
      await store.effacer();
      expect(await store.lire(), isNull);
    });
  });
}
