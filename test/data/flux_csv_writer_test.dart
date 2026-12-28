/// Tests du writer CSV crash-safe (T-30, T-31, T-61, T-32).
///
/// Scénarios :
/// - création avec titre unique, fins de ligne LF (pas de CR) ;
/// - flush manuel puis relecture : les lignes flushées sont sur le disque ;
/// - lignes non flushées = perte maximale d'une période de flush en cas de
///   crash (comportement documenté T-30) ;
/// - RÉOUVERTURE EN APPEND après « coupure » : mêmes fichier, titre non
///   dupliqué, ancienne données préservées (T-32) ;
/// - tampon borné : overflow journalisé, lignes les plus anciennes écrites
///   en priorité, aucune perte silencieuse (T-31).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/data/flux_csv_writer.dart';
import 'package:repepcompagnon/domain/formats_fichiers.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('repep_writer');
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  File fichierRR() => File('${temp.path}/P01_2027-01-12_rr.csv');

  test('création : titre unique + LF uniquement (T-61)', () async {
    final FluxCsvWriter w = await FluxCsvWriter.ouvrir(
      fichier: fichierRR(),
      entete: FormatsFichiers.enteteRR,
    );
    await w.ajouter('2027-01-12 09:46:02.113,847');
    await w.flush();
    await w.fermer();

    final String contenu = await fichierRR().readAsString();
    expect(contenu, 'timestamp_iso,rr_ms\n2027-01-12 09:46:02.113,847\n');
    expect(contenu.contains('\r'), isFalse, reason: 'Pas de retour chariot');
  });

  test('lignes non flushées = perte bornée par la période de flush (T-30)',
      () async {
    final FluxCsvWriter w = await FluxCsvWriter.ouvrir(
      fichier: fichierRR(),
      entete: FormatsFichiers.enteteRR,
      periodeFlush: const Duration(hours: 1), // pas de flush auto pendant le test
    );
    await w.ajouter('L1');
    await w.flush();
    await w.ajouter('L2'); // reste dans le tampon : perdue si crash ici

    final String contenu = await fichierRR().readAsString();
    expect(contenu, contains('L1'));
    expect(contenu.contains('L2'), isFalse,
        reason: 'L2 n\'est pas encore sur le disque (perte ≤ période de flush)');
    await w.fermer(); // fermeture propre : flush final, L2 est écrite
    expect(await fichierRR().readAsString(), contains('L2'));
  });

  test('réouverture en append après coupure (T-32) : titre non dupliqué',
      () async {
    final File f = fichierRR();
    final FluxCsvWriter w1 = await FluxCsvWriter.ouvrir(
      fichier: f,
      entete: FormatsFichiers.enteteRR,
    );
    await w1.ajouter('AVANT_COUPURE,800');
    await w1.flush();
    await w1.fermer();

    // « Redémarrage » : on rouvre le MÊME fichier.
    final FluxCsvWriter w2 = await FluxCsvWriter.ouvrir(
      fichier: f,
      entete: FormatsFichiers.enteteRR,
    );
    await w2.ajouter('APRES_COUPURE,810');
    await w2.flush();
    await w2.fermer();

    final String contenu = await f.readAsString();
    expect(contenu, contains('AVANT_COUPURE,800'));
    expect(contenu, contains('APRES_COUPURE,810'));
    expect(
      'timestamp_iso,rr_ms'.allMatches(contenu).length,
      1,
      reason: 'Le titre ne doit pas être dupliqué à la reprise',
    );
    // Ordre préservé : append à la fin.
    expect(
      contenu.indexOf('AVANT_COUPURE'),
      lessThan(contenu.indexOf('APRES_COUPURE')),
    );
  });

  test('tampon borné : overflow journalisé, pas de perte silencieuse (T-31)',
      () async {
    final List<String> evenements = <String>[];
    final FluxCsvWriter w = await FluxCsvWriter.ouvrir(
      fichier: fichierRR(),
      entete: FormatsFichiers.enteteRR,
      tailleTamponMax: 3,
      periodeFlush: const Duration(hours: 1),
      surEvenement: (String type, String detail) {
        evenements.add('$type: $detail');
      },
    );
    await w.ajouter('L1');
    await w.ajouter('L2');
    await w.ajouter('L3');
    // Le tampon est plein (3/3) : la 4e ligne déclenche un flush prioritaire
    // des plus anciennes + un événement BUFFER_OVERFLOW.
    await w.ajouter('L4');
    await w.fermer();

    expect(evenements.any((e) => e.startsWith('BUFFER_OVERFLOW')), isTrue);
    final String contenu = await fichierRR().readAsString();
    for (final String l in <String>['L1', 'L2', 'L3', 'L4']) {
      expect(contenu, contains(l), reason: '$l ne doit pas être perdue');
    }
  });

  test('écriture sur writer fermé refusée', () async {
    final FluxCsvWriter w = await FluxCsvWriter.ouvrir(
      fichier: fichierRR(),
      entete: FormatsFichiers.enteteRR,
    );
    await w.fermer();
    expect(() => w.ajouter('X'), throwsStateError);
  });
}
