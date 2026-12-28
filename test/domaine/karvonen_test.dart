/// Tests unitaires des règles cardio (T-77).
///
/// Vecteurs calculés à la main, indépendants de l'implémentation :
/// - FCrepos = 50, FCmax = 190 → réserve = 140 → seuil = 50 + 0,75 × 140 = 155 ;
/// - FCrepos = 60, FCmax = 200 → réserve = 140 → seuil = 60 + 105 = 165 ;
/// - FC lissée : 5 intervalles de 800 ms → 60 000 / 800 = 75 bpm.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/domain/karvonen.dart';

void main() {
  group('Seuil SVA (Karvonen 75 %, T-34)', () {
    test('vecteur 50/190 → 155 bpm', () {
      expect(Karvonen.seuilSVA(fcRepos: 50, fcMax: 190), 155.0);
      expect(Karvonen.seuilSVAArrondi(fcRepos: 50, fcMax: 190), 155);
    });

    test('vecteur 60/200 → 165 bpm', () {
      expect(Karvonen.seuilSVA(fcRepos: 60, fcMax: 200), 165.0);
    });

    test('fraction personnalisable (pré-inclusion)', () {
      expect(
        Karvonen.seuilSVA(fcRepos: 50, fcMax: 190, fraction: 0.60),
        50 + 0.60 * 140,
      );
    });

    test('paramètres incohérents refusés', () {
      expect(
        () => Karvonen.seuilSVA(fcRepos: 190, fcMax: 50),
        throwsArgumentError,
      );
      expect(
        () => Karvonen.seuilSVA(fcRepos: 0, fcMax: 190),
        throwsArgumentError,
      );
      expect(
        () => Karvonen.seuilSVA(fcRepos: 100, fcMax: 100),
        throwsArgumentError,
      );
    });
  });

  group('FC lissée sur 5 derniers R-R (T-29)', () {
    test('5 × 800 ms → 75 bpm', () {
      expect(Karvonen.fCLissee5DerniersRR(<int>[800, 800, 800, 800, 800]), 75);
    });

    test('moyenne glissante : seuls les 5 derniers comptent', () {
      expect(
        Karvonen.fCLissee5DerniersRR(<int>[500, 800, 800, 800, 800, 800]),
        75,
      );
    });

    test('moins de 5 intervalles → null (affichage « — »)', () {
      expect(Karvonen.fCLissee5DerniersRR(<int>[800, 800]), isNull);
      expect(Karvonen.fCLissee5DerniersRR(<int>[]), isNull);
    });

    test('intervalle invalide → null (pas de valeur périmée)', () {
      expect(
        Karvonen.fCLissee5DerniersRR(<int>[800, 800, 0, 800, 800]),
        isNull,
      );
    });
  });

  group('Dépassement de seuil (T-44)', () {
    test('au-dessus / en dessous / indisponible', () {
      expect(Karvonen.depasseSeuil(160, 155), isTrue);
      expect(Karvonen.depasseSeuil(155, 155), isFalse); // strictement au-dessus
      expect(Karvonen.depasseSeuil(150, 155), isFalse);
      expect(Karvonen.depasseSeuil(null, 155), isFalse);
    });
  });

  group('Artefacts R-R (QC du soir, T-55)', () {
    test('bornes [300 ; 2000] ms', () {
      expect(Karvonen.rrArtefact(299), isTrue);
      expect(Karvonen.rrArtefact(300), isFalse);
      expect(Karvonen.rrArtefact(2000), isFalse);
      expect(Karvonen.rrArtefact(2001), isTrue);
    });

    test('écart > 50 % avec le précédent', () {
      expect(Karvonen.rrArtefact(800, precedent: 400), isTrue); // +100 %
      expect(Karvonen.rrArtefact(800, precedent: 820), isFalse);
      // Écart d'exactement 50 % : le critère est STRICTEMENT > 50 % (T-55).
      expect(Karvonen.rrArtefact(400, precedent: 800), isFalse);
      expect(Karvonen.rrArtefact(390, precedent: 800), isTrue); // −51,25 %
    });

    test('pourcentage sur liste', () {
      // 10 intervalles dont 2 artefacts (250 ms et saut > 50 %).
      final List<int> rr = <int>[800, 810, 250, 820, 800, 810, 800, 2000 * 2, 800, 810];
      final double pct = Karvonen.pourcentArtefacts(rr);
      expect(pct, greaterThanOrEqualTo(20));
      expect(Karvonen.pourcentArtefacts(<int>[]), 0);
    });
  });
}
