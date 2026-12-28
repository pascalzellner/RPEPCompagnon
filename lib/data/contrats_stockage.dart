/// Contrats de stockage injectables (T-16, T-79).
///
/// Pourquoi des interfaces : le notifier de session (couche application)
/// dépend de ces abstractions, pas des implémentations. En production on
/// injecte les implémentations drift (SQLite) ; dans les tests on injecte
/// des doublures en mémoire. C'est ce qui permet de tester toute la logique
/// sans Android et sans base native (T-77/T-79), et de rejouer des scénarios
/// (journée nominale, déconnexions en rafale, coupure) sur la VM.
library;

import '../domain/modeles.dart';
import '../domain/session_state.dart';

/// Puits de journal des événements H10 (`evenements_h10`, T-24/T-31/T-32).
abstract interface class JournalSink {
  Future<void> ecrire(EvenementH10 evenement);

  /// Tous les événements du jour, dans l'ordre chronologique.
  Future<List<EvenementH10>> tous();

  /// Agrégat pour `00_metadata.csv` : nombre de déconnexions et durée cumulée.
  Future<({int nombre, int dureeCumuleeS})> agregatDeconnexions();
}

/// Persistance de l'état de session (T-32, T-78).
abstract interface class SessionStore {
  /// État courant, ou null si aucune session n'a jamais été sauvegardée.
  Future<SessionState?> lire();

  /// Sauvegarde l'état (écrase la ligne singleton).
  Future<void> sauvegarder(SessionState etat);

  /// Efface la session (réinitialisation du lendemain, T-58 — M2).
  Future<void> effacer();
}

/// Doublure de test du journal : simple liste en mémoire.
class MemoJournalSink implements JournalSink {
  final List<EvenementH10> _evenements = <EvenementH10>[];

  @override
  Future<void> ecrire(EvenementH10 evenement) async {
    _evenements.add(evenement);
  }

  @override
  Future<List<EvenementH10>> tous() async => List.unmodifiable(_evenements);

  @override
  Future<({int nombre, int dureeCumuleeS})> agregatDeconnexions() async {
    final List<EvenementH10> deconnexions = _evenements
        .where((e) => e.type == TypeEvenementH10.deconnexion)
        .toList();
    // La durée cumulée est calculée par le notifier (appariement
    // déconnexion/reconnexion) ; la doublure se contente du compte.
    return (nombre: deconnexions.length, dureeCumuleeS: 0);
  }
}

/// Doublure de test du store de session : une référence en mémoire.
class MemoSessionStore implements SessionStore {
  SessionState? _etat;

  @override
  Future<SessionState?> lire() async => _etat;

  @override
  Future<void> sauvegarder(SessionState etat) async {
    // On stocke la CHAÎNE JSON puis on la re-désérialise, pour tester en
    // conditions réelles la propriété « bit à bit » de T-78 y compris avec
    /// la doublure.
    _etat = SessionState.fromJsonString(etat.toJsonString());
  }

  @override
  Future<void> effacer() async {
    _etat = null;
  }
}
