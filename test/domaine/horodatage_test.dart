/// Tests de l'horodatage (T-04, T-62, T-63, T-77).
///
/// Point clé : le fuseau Europe/Paris est FORCÉ, indépendamment du fuseau de
/// la machine de test. Les vecteurs utilisent des instants UTC explicites :
/// - janvier : Paris = UTC+1 ;
/// - juillet : Paris = UTC+2 (heure d'été).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/domain/horodatage.dart';

void main() {
  setUpAll(Horodatage.initialiser);

  group('Fuseau Europe/Paris forcé (T-04)', () {
    test('hiver : 08:46:02.113 UTC → 09:46:02.113 à Paris', () {
      final DateTime utc = DateTime.utc(2027, 1, 12, 8, 46, 2, 113);
      expect(
        Horodatage.isoMillisecondes(utc),
        '2027-01-12 09:46:02.113',
      );
    });

    test('été : 08:46:02.113 UTC → 10:46:02.113 à Paris (UTC+2)', () {
      final DateTime utc = DateTime.utc(2027, 7, 12, 8, 46, 2, 113);
      expect(
        Horodatage.isoMillisecondes(utc),
        '2027-07-12 10:46:02.113',
      );
    });

    test('minuit UTC → date du jour parisien correcte', () {
      // 23:30 UTC le 12 janvier = 00:30 le 13 janvier à Paris.
      final DateTime utc = DateTime.utc(2027, 1, 12, 23, 30);
      expect(Horodatage.dateDuJour(utc), '2027-01-13');
      expect(Horodatage.isoSecondes(utc), '2027-01-13 00:30:00');
    });
  });

  group('Formats (T-62, T-63, kit §1)', () {
    test('isoSecondes : pas de millisecondes', () {
      final DateTime utc = DateTime.utc(2027, 1, 12, 8, 46, 2, 113);
      expect(Horodatage.isoSecondes(utc), '2027-01-12 09:46:02');
    });

    test('isoMillisecondes : millisecondes sur 3 chiffres (padding)', () {
      final DateTime utc = DateTime.utc(2027, 1, 12, 8, 46, 2, 7);
      expect(Horodatage.isoMillisecondes(utc), '2027-01-12 09:46:02.007');
    });

    test('dateDuJour : AAAA-MM-JJ', () {
      final DateTime utc = DateTime.utc(2027, 1, 12, 8, 46);
      expect(Horodatage.dateDuJour(utc), '2027-01-12');
    });
  });
}
