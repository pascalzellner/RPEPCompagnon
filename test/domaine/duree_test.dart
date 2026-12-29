/// Tests du formatage des durées (chrono, T-40).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/domain/duree.dart';

void main() {
  test('format HH:MM:SS standard', () {
    expect(
      DureeFormat.formatChrono(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '01:02:03',
    );
    expect(DureeFormat.formatChrono(const Duration(seconds: 59)), '00:00:59');
    expect(DureeFormat.formatChrono(Duration.zero), '00:00:00');
  });

  test('les heures peuvent dépasser 24 (journée longue, pas de rebouclage)', () {
    expect(DureeFormat.formatChrono(const Duration(hours: 27)), '27:00:00');
    expect(
      DureeFormat.formatChrono(const Duration(hours: 9, minutes: 5, seconds: 9)),
      '09:05:09',
    );
  });

  test('format à partir de millisecondes (durée figée à l’arrêt)', () {
    expect(DureeFormat.formatChronoMs(3661000), '01:01:01');
    expect(DureeFormat.formatChronoMs(0), '00:00:00');
    expect(DureeFormat.formatChronoMs(500), '00:00:00'); // tronqué à la seconde
  });
}
