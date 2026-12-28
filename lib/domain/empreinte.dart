/// Empreintes SHA-256 (T-65, T-77).
///
/// À la finalisation du sujet, le SHA-256 de chaque fichier de flux et de la
/// chronologie est affiché à l'écran (copiable) et consigné dans le
/// `qc_report` (M1/M2). Le mini-contrôle sur site (kit §8.2) recopie ces
/// sommes : c'est la preuve d'intégrité des exports.
///
/// Les vecteurs de test connus sont vérifiés unitairement (T-77).
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

abstract final class Empreinte {
  /// SHA-256 d'une chaîne UTF-8, en hexadécimal minuscule.
  static String sha256Texte(String texte) =>
      sha256.convert(utf8.encode(texte)).toString();

  /// SHA-256 d'un fichier, lu en streaming (les fichiers ECG peuvent faire
  /// plusieurs dizaines de Mo, T-67 : on ne les charge pas en mémoire).
  static Future<String> sha256Fichier(File fichier) async {
    final Digest digest = await sha256.bind(fichier.openRead()).first;
    return digest.toString();
  }
}
