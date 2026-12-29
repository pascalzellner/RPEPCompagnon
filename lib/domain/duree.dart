/// Formatage des durées pour les chronos de l'interface (T-40).
///
/// Fonction pure, testable sans Flutter. Les heures peuvent dépasser 24
/// (une journée d'enregistrement longue ne doit jamais « reboucler »).
library;

abstract final class DureeFormat {
  /// Format `HH:MM:SS` (heures sur 2 chiffres minimum, au-delà si nécessaire).
  static String formatChrono(Duration d) {
    final int h = d.inHours;
    final int m = d.inMinutes % 60;
    final int s = d.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }

  /// Même format à partir d'une durée en millisecondes.
  static String formatChronoMs(int ms) =>
      formatChrono(Duration(milliseconds: ms));
}
