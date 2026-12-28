import 'package:flutter/material.dart';

/// Jetons de couleurs du système de design IFREMMONT.
///
/// Source : `CharteGraphiqueIfremmont.pdf` fourni par le promoteur
/// (section « Couleurs »). Les valeurs `summit` et `granite` sont relevées
/// du logo ; les autres jetons sont la proposition de la charte, validée
/// par le promoteur le 28/12/2026 (plan de travail §1.1).
///
/// Règle d'or de la charte, qui rejoint l'exigence de contraste T-10 :
/// « l'orange n'est jamais une couleur de texte sur fond clair »
/// (summit sur blanc = 2,13:1, insuffisant). L'orange signe l'identité et
/// l'action principale ; granite et ink portent le contenu.
///
/// Chaque jeton existe en thème clair et en thème sombre : le thème sombre
/// est prévu par la charte pour les « applications de terrain », notre cas
/// d'usage (tente à 3 842 m, lisibilité plein soleil, T-10).
abstract final class IfremmontTokens {
  // --- Identité (orange IFREMMONT) -------------------------------------
  /// Orange principal : aplats, bouton principal, pictos.
  /// Texte posé dessus : toujours [onSummit], jamais du blanc.
  static const Color summitClair = Color(0xFFFF9A10);
  static const Color summitSombre = Color(0xFFFF9A10);

  /// Orange assombri pour texte/lien sur fond clair (5,86:1 sur blanc).
  static const Color summitInkClair = Color(0xFF9A5200);
  static const Color summitInkSombre = Color(0xFFFFAD3D);

  /// Fond de badge / de sélection orange très clair.
  static const Color summitSoftClair = Color(0xFFFFF3E2);
  static const Color summitSoftSombre = Color(0xFF3A2A14);

  /// Texte posé sur un aplat [summit] (6,7:1). Jamais du blanc (charte).
  static const Color onSummitClair = Color(0xFF2B2A2C);
  static const Color onSummitSombre = Color(0xFF2B2A2C);

  // --- Gris et textes ---------------------------------------------------
  /// Gris du logo : grands titres (>= 24 px) et icônes uniquement,
  /// JAMAIS de texte courant (charte).
  static const Color graniteClair = Color(0xFF7B797B);
  static const Color graniteSombre = Color(0xFF8F8D90);

  /// Texte courant (13,1:1 sur surface claire / 12,5:1 sur surface sombre).
  static const Color inkClair = Color(0xFF2B2A2C);
  static const Color inkSombre = Color(0xFFEBE9E6);

  /// Texte secondaire (5,9:1 / 6,3:1).
  static const Color inkMutedClair = Color(0xFF5F5D60);
  static const Color inkMutedSombre = Color(0xFFA9A7AA);

  // --- Surfaces ---------------------------------------------------------
  static const Color surfaceClair = Color(0xFFFFFFFF);
  static const Color surfaceSombre = Color(0xFF1C1B1D);
  static const Color surfaceAltClair = Color(0xFFF6F5F3);
  static const Color surfaceAltSombre = Color(0xFF26252B);

  /// Filets et séparateurs (la charte n'utilise qu'une seule ombre ;
  /// le reste se sépare par des filets).
  static const Color lineClair = Color(0xFFDEDCDA);
  static const Color lineSombre = Color(0xFF3A383B);

  // --- Information / données (bleu glacier) -----------------------------
  static const Color glacierClair = Color(0xFF1F6391);
  static const Color glacierSombre = Color(0xFF7CBBE6);
  static const Color glacierSoftClair = Color(0xFFE6F0F7);
  static const Color glacierSoftSombre = Color(0xFF16293A);

  // --- Alerte / erreur (rouge) ------------------------------------------
  /// Réservé aux états d'alerte et d'erreur (charte) : écran d'alerte SVA
  /// (T-44), perte de contact H10 (T-45), batterie faible (T-46).
  /// Blanc sur alert clair = 6,54:1 (conforme T-10).
  static const Color alertClair = Color(0xFFB3261E);
  static const Color alertSombre = Color(0xFFFF8A80);
  static const Color alertSoftClair = Color(0xFFFBE9E7);
  static const Color alertSoftSombre = Color(0xFF3B1A18);

  // --- Validation (vert) -------------------------------------------------
  /// Réservé aux états de validation : QC OK, WASHOUT_OK confirmé (M1/M2).
  static const Color successClair = Color(0xFF2E7048);
  static const Color successSombre = Color(0xFF7FCF9C);
  static const Color successSoftClair = Color(0xFFEBF3EC);
  static const Color successSoftSombre = Color(0xFF173024);

  // --- Formes (charte « Espacement et formes ») --------------------------
  /// Rayons d'angles : radius-sm 4 (champs, badges), radius-md 8 (boutons),
  /// radius-lg 16 (cartes), radius-pill 999.
  static const double radiusSm = 4;
  static const double radiusMd = 8;
  static const double radiusLg = 16;
  static const double radiusPill = 999;

  /// Grille d'espacement 4 px : space-1 = 4 … space-12 = 48.
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double space12 = 48;

  /// Cible tactile minimale imposée par T-09 (utilisable avec des mouffles) :
  /// 64 dp ≈ 14 mm. Les actions principales sont en pleine largeur d'écran.
  static const double cibleTactileMin = 64;
}
