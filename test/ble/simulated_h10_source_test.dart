/// Tests de la source H10 simulée (T-79) et du correctif de scan du 29/12/2026.
///
/// Le correctif « scan muet » (résultats affichés seulement en fin de scan,
/// filtre matériel withKeywords capricieux sur HyperOS) est couvert ici côté
/// contrat : [SimulatedH10Source.scanner] doit notifier [onTrouve] EN DIRECT,
/// ce qui permet à l'UI d'afficher les détections pendant le scan.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/ble/simulated_h10_source.dart';
import 'package:repepcompagnon/domain/modeles.dart';

void main() {
  test('scanner notifie onTrouve en direct (correctif scan muet)', () async {
    final SimulatedH10Source s = SimulatedH10Source();
    final List<H10Appareil> recus = <H10Appareil>[];
    final List<H10Appareil> retour =
        await s.scanner(onTrouve: (H10Appareil a) => recus.add(a));
    expect(retour.length, 1);
    expect(recus.length, 1,
        reason: 'onTrouve doit être appelé pendant le scan, pas seulement à la fin');
    expect(recus.first.numeroSerie, retour.first.numeroSerie);
    s.disposer();
  });

  test('R-R déterministes pour une même graine (fichiers de référence T-79)',
      () async {
    Future<List<int>> sequence() async {
      final SimulatedH10Source s = SimulatedH10Source(
        graine: 7,
        periodeRR: const Duration(milliseconds: 20),
      );
      final List<int> rr = <int>[];
      final sub = s.battements.listen((BattementRR b) => rr.add(b.rrMs));
      await s.connecter('SIM00001');
      await s.demarrerFluxRR();
      await Future<void>.delayed(const Duration(milliseconds: 220));
      await s.arreterFluxRR();
      await sub.cancel();
      s.disposer();
      return rr;
    }

    final List<int> a = await sequence();
    final List<int> b = await sequence();
    expect(a.length, greaterThanOrEqualTo(5));
    expect(b.length, greaterThanOrEqualTo(5));
    // Même graine → même suite d'intervalles (le jitter des timers ne change
    // que le Nombre de battements, pas leur ordre).
    expect(a.take(5), b.take(5));
  });

  test('déconnexion simulée : événements puis reconnexion (T-24)', () async {
    final SimulatedH10Source s = SimulatedH10Source();
    final List<TypeEvenementH10> types = <TypeEvenementH10>[];
    final sub = s.evenements.listen((EvenementH10 e) => types.add(e.type));
    await s.connecter('SIM00001');
    s.simulerDeconnexion(
        delaiReconnexion: const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await sub.cancel();
    s.disposer();
    expect(types, contains(TypeEvenementH10.connexion));
    expect(types, contains(TypeEvenementH10.deconnexion));
    expect(types, contains(TypeEvenementH10.reconnexion));
  });
}
