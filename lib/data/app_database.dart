/// Base SQLite (drift) de l'application (T-18, T-30, T-32).
///
/// Le CDC fonctionnel §7 disait SQLite « optionnel » ; le CDC-T le rend
/// OBLIGATOIRE car la reprise après coupure l'exige (T-30/T-32).
///
/// Deux tables en M0 :
/// - [SessionRow] : ligne singleton (id = 1) contenant l'état de session
///   sérialisé en JSON (propriété « bit à bit » T-78) ;
/// - [JournalBleRow] : journal append-only des événements H10
///   (connexions/déconnexions, overflow, coupures — T-24/T-31/T-32).
///
/// La chronologie, les marqueurs et le QC (M1/M2) ajouteront leurs tables
/// sans remis en cause de celles-ci.
///
/// Le code généré (`app_database.g.dart`) est produit par :
///   dart run build_runner build --delete-conflicting-outputs
library;

import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Ligne singleton de l'état de session.
class SessionRow extends Table {
  /// Identifiant fixe = 1 (une seule session active par appareil et par jour,
  /// T-72 : un appareil = un sujet par jour).
  IntColumn get id => integer()();

  /// État sérialisé (SessionState.toJsonString).
  TextColumn get etatJson => text()();

  /// Horodatage de dernière sauvegarde (ISO millisecondes, heure de Paris).
  TextColumn get majLe => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Journal des événements de la chaîne H10.
class JournalBleRow extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Horodatage ISO millisecondes (heure de Paris).
  TextColumn get horodatage => text()();

  /// Type (TypeEvenementH10.name).
  TextColumn get type => text()();

  /// Détail libre (durée de déconnexion, message d'erreur…).
  TextColumn get detail => text()();
}

@DriftDatabase(tables: [SessionRow, JournalBleRow])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  // --- Session (singleton id = 1) ---------------------------------------

  Future<SessionRowData?> lireSession() =>
      (select(sessionRow)..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<void> sauvegarderSession(String etatJson, String majLe) =>
      into(sessionRow).insert(
        SessionRowCompanion(
          id: const Value(1),
          etatJson: Value(etatJson),
          majLe: Value(majLe),
        ),
        mode: InsertMode.insertOrReplace,
      );

  Future<void> effacerSession() =>
      (delete(sessionRow)..where((t) => t.id.equals(1))).go();

  // --- Journal BLE --------------------------------------------------------

  Future<void> ajouterEvenementJournal({
    required String horodatage,
    required String type,
    required String detail,
  }) =>
      into(journalBleRow).insert(JournalBleRowCompanion(
        horodatage: Value(horodatage),
        type: Value(type),
        detail: Value(detail),
      ));

  Future<List<JournalBleRowData>> tousEvenementsJournal() =>
      (select(journalBleRow)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
}
