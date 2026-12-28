/// Implémentations drift des contrats de stockage + fabrique de base (T-18).
///
/// Localisation : tout vit dans le dossier externe spécifique à l'app
/// `.../Android/data/fr.ifremmont.repepcompagnon/files/REPEP/` (T-59), ce qui
/// permet :
/// - la copie des fichiers par le PC en USB/MTP sans permission supplémentaire ;
/// - la purge complète de la réinitialisation du lendemain (T-58, M2) en
///   supprimant un seul dossier.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/modeles.dart';
import '../domain/session_state.dart';
import 'app_database.dart';
import 'contrats_stockage.dart';

/// Dossier racine REPEP de l'appareil (T-59).
Future<Directory> dossierRacineRepep() async {
  final Directory? ext = await getExternalStorageDirectory();
  if (ext == null) {
    throw StateError(
      'Stockage externe spécifique à l\'app indisponible sur cet appareil.',
    );
  }
  final Directory racine = Directory(p.join(ext.path, 'REPEP'));
  await racine.create(recursive: true);
  return racine;
}

/// Ouvre (ou crée) la base SQLite dans le dossier REPEP.
Future<AppDatabase> ouvrirBase({Directory? racine}) async {
  final Directory base = racine ?? await dossierRacineRepep();
  return AppDatabase(LazyDatabase(() async {
    final File fichier = File(p.join(base.path, 'session.sqlite'));
    return NativeDatabase(fichier);
  }));
}

/// Journal H10 persisté dans SQLite (production).
class DriftJournalSink implements JournalSink {
  final AppDatabase base;

  DriftJournalSink(this.base);

  @override
  Future<void> ecrire(EvenementH10 evenement) =>
      base.ajouterEvenementJournal(
        horodatage: evenement.horodatage.toIso8601String(),
        type: evenement.type.name,
        detail: evenement.detail,
      );

  @override
  Future<List<EvenementH10>> tous() async {
    final List<JournalBleRowData> lignes = await base.tousEvenementsJournal();
    return lignes
        .map((l) => EvenementH10(
              DateTime.parse(l.horodatage),
              TypeEvenementH10.values.firstWhere((t) => t.name == l.type),
              l.detail,
            ))
        .toList();
  }

  @override
  Future<({int nombre, int dureeCumuleeS})> agregatDeconnexions() async {
    final List<EvenementH10> tous = await this.tous();
    final int nombre =
        tous.where((e) => e.type == TypeEvenementH10.deconnexion).length;
    // La durée cumulée est calculée par appariement déconnexion/reconnexion
    // dans le notifier (qui connaît les horodatages de reconnexion) ; on
    // retrouve ici l'information si elle a été journalisée dans le détail.
    int duree = 0;
    for (final EvenementH10 e in tous) {
      if (e.type == TypeEvenementH10.reconnexion) {
        final RegExp re = RegExp(r'duree=([0-9]+)s');
        final Match? m = re.firstMatch(e.detail);
        if (m != null) duree += int.parse(m.group(1)!);
      }
    }
    return (nombre: nombre, dureeCumuleeS: duree);
  }
}

/// Store de session persisté dans SQLite (production).
class DriftSessionStore implements SessionStore {
  final AppDatabase base;

  DriftSessionStore(this.base);

  @override
  Future<SessionState?> lire() async {
    final SessionRowData? ligne = await base.lireSession();
    if (ligne == null) return null;
    return SessionState.fromJsonString(ligne.etatJson);
  }

  @override
  Future<void> sauvegarder(SessionState etat) => base.sauvegarderSession(
        etat.toJsonString(),
        DateTime.now().toIso8601String(),
      );

  @override
  Future<void> effacer() => base.effacerSession();
}
