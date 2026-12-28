/// Tests SHA-256 sur vecteurs connus (T-65, T-77).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repepcompagnon/domain/empreinte.dart';

void main() {
  test('vecteur connu : SHA-256("abc")', () {
    // Valeur de référence FIPS 180-4 / Wikipedia.
    expect(
      Empreinte.sha256Texte('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });

  test('vecteur connu : SHA-256("") (chaîne vide)', () {
    expect(
      Empreinte.sha256Texte(''),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
  });

  test('SHA-256 d\'un fichier correspond au texte', () async {
    final Directory temp = await Directory.systemTemp.createTemp('repep_sha');
    final File f = File('${temp.path}/test.csv');
    await f.writeAsString('timestamp_iso,rr_ms\n2027-01-12 09:46:02.113,847\n');
    expect(
      await Empreinte.sha256Fichier(f),
      Empreinte.sha256Texte(
          'timestamp_iso,rr_ms\n2027-01-12 09:46:02.113,847\n'),
    );
    await temp.delete(recursive: true);
  });
}
