import 'package:flutter/material.dart';

import 'ifremmont_tokens.dart';

/// Thèmes clair et sombre de l'application, construits sur les jetons
/// IFREMMONT ([IfremmontTokens]) et les polices Barlow / Barlow Condensed.
///
/// Exigences couvertes :
/// - T-10 : contrastes >= 4,5:1 sur les textes, >= 3:1 sur les boutons ;
///   taille de police de base >= 20 sp sur les ÉCRANS DE GUIDAGE.
///   Arbitrage documenté (plan §1.1) : la charte IFREMMONT prévoit un body
///   de 16 px (échelle web) ; sur les écrans de guidage, T-10 prime et une
///   échelle majorée dérivée est appliquée (voir [guidageTextTheme]).
/// - T-09 : cibles tactiles >= 64 dp, actions principales pleine largeur.
/// - Charte : boutons à `radius-md` (8), texte des boutons en Barlow
///   Condensed capitales (style « label/bouton » de la charte), verbe d'abord
///   dans les libellés (règle rédactionnelle).
abstract final class IfremmontTheme {
  static const String familleTexte = 'Barlow';
  static const String familleCondensed = 'Barlow Condensed';

  /// Thème clair (défaut charte : impression et web ; utilisable en tente
  /// si l'utilisateur le préfère en plein soleil).
  static ThemeData clair() => _base(
        brightness: Brightness.light,
        surface: IfremmontTokens.surfaceClair,
        surfaceAlt: IfremmontTokens.surfaceAltClair,
        ink: IfremmontTokens.inkClair,
        inkMuted: IfremmontTokens.inkMutedClair,
        line: IfremmontTokens.lineClair,
        summitInk: IfremmontTokens.summitInkClair,
        alert: IfremmontTokens.alertClair,
        success: IfremmontTokens.successClair,
        glacier: IfremmontTokens.glacierClair,
        ombreOpacite: 0.08, // shadow-card clair : 2 calques, 8 % (charte)
      );

  /// Thème sombre (charte : « applications de terrain, projection »).
  static ThemeData sombre() => _base(
        brightness: Brightness.dark,
        surface: IfremmontTokens.surfaceSombre,
        surfaceAlt: IfremmontTokens.surfaceAltSombre,
        ink: IfremmontTokens.inkSombre,
        inkMuted: IfremmontTokens.inkMutedSombre,
        line: IfremmontTokens.lineSombre,
        summitInk: IfremmontTokens.summitInkSombre,
        alert: IfremmontTokens.alertSombre,
        success: IfremmontTokens.successSombre,
        glacier: IfremmontTokens.glacierSombre,
        ombreOpacite: 0.40, // shadow-card sombre : 2 calques, 40 % (charte)
      );

  static ThemeData _base({
    required Brightness brightness,
    required Color surface,
    required Color surfaceAlt,
    required Color ink,
    required Color inkMuted,
    required Color line,
    required Color summitInk,
    required Color alert,
    required Color success,
    required Color glacier,
    required double ombreOpacite,
  }) {
    final bool clair = brightness == Brightness.light;
    final Color summit =
        clair ? IfremmontTokens.summitClair : IfremmontTokens.summitSombre;
    final Color onSummit =
        clair ? IfremmontTokens.onSummitClair : IfremmontTokens.onSummitSombre;

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: surface,
      fontFamily: familleTexte,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: summit,
        onPrimary: onSummit,
        secondary: summitInk,
        onSecondary: surface,
        error: alert,
        onError: Colors.white,
        surface: surface,
        onSurface: ink,
        outline: line,
      ),
      // Texte courant : encre sur surface (contrastes mesurés conformes T-10).
      textTheme: TextTheme(
        bodyLarge: TextStyle(fontSize: 16, color: ink, height: 1.4),
        bodyMedium: TextStyle(fontSize: 16, color: ink, height: 1.4),
        bodySmall: TextStyle(fontSize: 14, color: inkMuted),
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: clair ? IfremmontTokens.graniteClair : IfremmontTokens.graniteSombre,
        ),
        titleMedium: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: ink),
        labelLarge: const TextStyle(
          fontFamily: familleCondensed,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      // Boutons : aplat summit + texte onSummit (6,7:1), radius-md 8,
      // hauteur >= 64 dp (T-09, mouffles), libellé en Condensed capitales.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: summit,
          foregroundColor: onSummit,
          // Leçon du 29/12/2026 : NE JAMAIS mettre Size(double.infinity, …)
          // ici — un bouton dans un ListTile.trailing ou une Row hériterait
          // d'une largeur infinie et casserait le rendu (« Trailing widget
          // consumes the entire tile width »). La pleine largeur se demande
          // explicitement à chaque site avec SizedBox(width: double.infinity).
          minimumSize: const Size(64, IfremmontTokens.cibleTactileMin),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IfremmontTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: familleCondensed,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: summitInk,
          // Leçon du 29/12/2026 : NE JAMAIS mettre Size(double.infinity, …)
          // ici — un bouton dans un ListTile.trailing ou une Row hériterait
          // d'une largeur infinie et casserait le rendu (« Trailing widget
          // consumes the entire tile width »). La pleine largeur se demande
          // explicitement à chaque site avec SizedBox(width: double.infinity).
          minimumSize: const Size(64, IfremmontTokens.cibleTactileMin),
          side: BorderSide(color: summitInk, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IfremmontTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: familleCondensed,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceAlt,
        elevation: 0,
        margin: const EdgeInsets.all(IfremmontTokens.space2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IfremmontTokens.radiusLg),
          side: BorderSide(color: line),
        ),
        shadowColor: Colors.black.withValues(alpha: ombreOpacite),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceAlt,
        contentTextStyle: TextStyle(color: ink, fontSize: 16),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: ink,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: familleTexte,
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: clair ? IfremmontTokens.graniteClair : IfremmontTokens.graniteSombre,
        ),
      ),
    );
  }

  /// Échelle de texte MAJORÉE pour les écrans de guidage (T-10 : base >= 20 sp).
  ///
  /// Pourquoi un arbitrage : la charte IFREMMONT est une échelle web (body 16) ;
  /// le CDC-T impose >= 20 sp sur les écrans de guidage pour la lisibilité en
  /// plein soleil et avec des mouffles. T-10 (DOIT, sécurité) prime ; cet
  /// écart est documenté dans le plan de travail §1.1 et sera présenté à la
  /// revue d'architecture.
  ///
  /// Le style « data » (Barlow Condensed, chiffres tabulaires) est utilisé
  /// pour les chronos géants et l'affichage FC, conformément à la charte.
  static TextTheme guidageTextTheme(BuildContext context) {
    final TextTheme base = Theme.of(context).textTheme;
    final Color ink = Theme.of(context).colorScheme.onSurface;
    return base.copyWith(
      bodyLarge: TextStyle(fontSize: 22, color: ink, height: 1.35),
      bodyMedium: TextStyle(fontSize: 20, color: ink, height: 1.35),
      titleLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: ink),
      // Chronos et valeurs mesurées : style « data » de la charte.
      displayLarge: const TextStyle(
        fontFamily: familleCondensed,
        fontSize: 64,
        fontWeight: FontWeight.w700,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      displayMedium: const TextStyle(
        fontFamily: familleCondensed,
        fontSize: 44,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}
