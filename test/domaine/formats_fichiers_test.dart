/// Tests des formats de fichiers et conventions de nommage (T-05, T-61 à
/// T-66, kit §1-§4, T-77).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/domain/formats_fichiers.dart';

void main() {
  group('Codes sujet (T-05, RGPD)', () {
    test('codes autorisés', () {
      expect(FormatsFichiers.codeSujetValide('S01'), isTrue);
      expect(FormatsFichiers.codeSujetValide('S24'), isTrue);
      expect(FormatsFichiers.codeSujetValide('P01'), isTrue);
      expect(FormatsFichiers.codeSujetValide('P04'), isTrue);
    });

    test('codes refusés (jamais de nom, jamais de format libre)', () {
      expect(FormatsFichiers.codeSujetValide('S7'), isFalse);
      expect(FormatsFichiers.codeSujetValide('S077'), isFalse);
      expect(FormatsFichiers.codeSujetValide('X07'), isFalse);
      expect(FormatsFichiers.codeSujetValide('s07'), isFalse); // minuscules
      expect(FormatsFichiers.codeSujetValide('Dupont'), isFalse);
      expect(FormatsFichiers.codeSujetValide(''), isFalse);
    });
  });

  group('Noms de fichiers (convention figée du kit)', () {
    test('noms exacts, sans suffixe', () {
      expect(
        FormatsFichiers.nomFichierRR('S07', '2027-01-12'),
        'S07_2027-01-12_rr.csv',
      );
      expect(
        FormatsFichiers.nomFichierECG('S07', '2027-01-12'),
        'S07_2027-01-12_ecg.csv',
      );
      expect(
        FormatsFichiers.nomFichierMarqueurs('S07', '2027-01-12'),
        'S07_2027-01-12_marqueurs.csv',
      );
      expect(
        FormatsFichiers.nomFichierChronologie('S07', '2027-01-12'),
        'S07_2027-01-12_chronologie.csv',
      );
      expect(
        FormatsFichiers.nomFichierQC('S07', '2027-01-12'),
        'S07_2027-01-12_qc_report.csv',
      );
      expect(
        FormatsFichiers.nomFichierCrash('2027-01-12'),
        'log_crash_2027-01-12.txt',
      );
    });

    test('code sujet ou date invalides → ArgumentError', () {
      expect(
        () => FormatsFichiers.nomFichierRR('Dupont', '2027-01-12'),
        throwsArgumentError,
      );
      expect(
        () => FormatsFichiers.nomFichierRR('S07', '12/01/2027'),
        throwsArgumentError,
      );
    });
  });

  group('Lignes CSV (T-61 à T-64)', () {
    test('ligne R-R : timestamp ms + intervalle', () {
      expect(
        FormatsFichiers.ligneRR('2027-01-12 09:46:02.113', 847),
        '2027-01-12 09:46:02.113,847',
      );
    });

    test('intervalle R-R invalide refusé', () {
      expect(
        () => FormatsFichiers.ligneRR('2027-01-12 09:46:02.113', 0),
        throwsArgumentError,
      );
      expect(
        () => FormatsFichiers.ligneRR('2027-01-12 09:46:02.113', -5),
        throwsArgumentError,
      );
    });

    test('ligne ECG : microvolts relatifs acceptés (négatifs)', () {
      expect(
        FormatsFichiers.ligneECG('2027-01-12 09:46:04.000', -37),
        '2027-01-12 09:46:04.000,-37',
      );
    });

    test('échappement des champs texte (commentaires)', () {
      expect(FormatsFichiers.champTexte(null), '');
      expect(FormatsFichiers.champTexte(''), '');
      expect(FormatsFichiers.champTexte('simple'), 'simple');
      expect(FormatsFichiers.champTexte('a,b'), '"a,b"');
      expect(FormatsFichiers.champTexte('il a dit "non"'), '"il a dit ""non"""');
      // Les retours à la ligne sont aplatis : une ligne = un événement.
      expect(FormatsFichiers.champTexte('l1\nl2'), 'l1 l2');
    });

    test('en-têtes conformes au kit', () {
      expect(FormatsFichiers.enteteRR, 'timestamp_iso,rr_ms');
      expect(FormatsFichiers.enteteECG, 'timestamp_iso,microvolts');
      expect(FormatsFichiers.enteteMarqueurs, 'timestamp_iso,marqueur,detail');
      expect(
        FormatsFichiers.enteteChronologie,
        'horodatage,type_evenement,detail,commentaire',
      );
    });
  });
}
