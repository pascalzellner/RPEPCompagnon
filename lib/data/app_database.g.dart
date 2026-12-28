// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SessionRowTable extends SessionRow
    with TableInfo<$SessionRowTable, SessionRowData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionRowTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _etatJsonMeta = const VerificationMeta(
    'etatJson',
  );
  @override
  late final GeneratedColumn<String> etatJson = GeneratedColumn<String>(
    'etat_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _majLeMeta = const VerificationMeta('majLe');
  @override
  late final GeneratedColumn<String> majLe = GeneratedColumn<String>(
    'maj_le',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, etatJson, majLe];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_row';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRowData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('etat_json')) {
      context.handle(
        _etatJsonMeta,
        etatJson.isAcceptableOrUnknown(data['etat_json']!, _etatJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_etatJsonMeta);
    }
    if (data.containsKey('maj_le')) {
      context.handle(
        _majLeMeta,
        majLe.isAcceptableOrUnknown(data['maj_le']!, _majLeMeta),
      );
    } else if (isInserting) {
      context.missing(_majLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRowData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRowData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      etatJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etat_json'],
      )!,
      majLe: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}maj_le'],
      )!,
    );
  }

  @override
  $SessionRowTable createAlias(String alias) {
    return $SessionRowTable(attachedDatabase, alias);
  }
}

class SessionRowData extends DataClass implements Insertable<SessionRowData> {
  /// Identifiant fixe = 1 (une seule session active par appareil et par jour,
  /// T-72 : un appareil = un sujet par jour).
  final int id;

  /// État sérialisé (SessionState.toJsonString).
  final String etatJson;

  /// Horodatage de dernière sauvegarde (ISO millisecondes, heure de Paris).
  final String majLe;
  const SessionRowData({
    required this.id,
    required this.etatJson,
    required this.majLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['etat_json'] = Variable<String>(etatJson);
    map['maj_le'] = Variable<String>(majLe);
    return map;
  }

  SessionRowCompanion toCompanion(bool nullToAbsent) {
    return SessionRowCompanion(
      id: Value(id),
      etatJson: Value(etatJson),
      majLe: Value(majLe),
    );
  }

  factory SessionRowData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRowData(
      id: serializer.fromJson<int>(json['id']),
      etatJson: serializer.fromJson<String>(json['etatJson']),
      majLe: serializer.fromJson<String>(json['majLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'etatJson': serializer.toJson<String>(etatJson),
      'majLe': serializer.toJson<String>(majLe),
    };
  }

  SessionRowData copyWith({int? id, String? etatJson, String? majLe}) =>
      SessionRowData(
        id: id ?? this.id,
        etatJson: etatJson ?? this.etatJson,
        majLe: majLe ?? this.majLe,
      );
  SessionRowData copyWithCompanion(SessionRowCompanion data) {
    return SessionRowData(
      id: data.id.present ? data.id.value : this.id,
      etatJson: data.etatJson.present ? data.etatJson.value : this.etatJson,
      majLe: data.majLe.present ? data.majLe.value : this.majLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRowData(')
          ..write('id: $id, ')
          ..write('etatJson: $etatJson, ')
          ..write('majLe: $majLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, etatJson, majLe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRowData &&
          other.id == this.id &&
          other.etatJson == this.etatJson &&
          other.majLe == this.majLe);
}

class SessionRowCompanion extends UpdateCompanion<SessionRowData> {
  final Value<int> id;
  final Value<String> etatJson;
  final Value<String> majLe;
  const SessionRowCompanion({
    this.id = const Value.absent(),
    this.etatJson = const Value.absent(),
    this.majLe = const Value.absent(),
  });
  SessionRowCompanion.insert({
    this.id = const Value.absent(),
    required String etatJson,
    required String majLe,
  }) : etatJson = Value(etatJson),
       majLe = Value(majLe);
  static Insertable<SessionRowData> custom({
    Expression<int>? id,
    Expression<String>? etatJson,
    Expression<String>? majLe,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (etatJson != null) 'etat_json': etatJson,
      if (majLe != null) 'maj_le': majLe,
    });
  }

  SessionRowCompanion copyWith({
    Value<int>? id,
    Value<String>? etatJson,
    Value<String>? majLe,
  }) {
    return SessionRowCompanion(
      id: id ?? this.id,
      etatJson: etatJson ?? this.etatJson,
      majLe: majLe ?? this.majLe,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (etatJson.present) {
      map['etat_json'] = Variable<String>(etatJson.value);
    }
    if (majLe.present) {
      map['maj_le'] = Variable<String>(majLe.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionRowCompanion(')
          ..write('id: $id, ')
          ..write('etatJson: $etatJson, ')
          ..write('majLe: $majLe')
          ..write(')'))
        .toString();
  }
}

class $JournalBleRowTable extends JournalBleRow
    with TableInfo<$JournalBleRowTable, JournalBleRowData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalBleRowTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _horodatageMeta = const VerificationMeta(
    'horodatage',
  );
  @override
  late final GeneratedColumn<String> horodatage = GeneratedColumn<String>(
    'horodatage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, horodatage, type, detail];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_ble_row';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalBleRowData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('horodatage')) {
      context.handle(
        _horodatageMeta,
        horodatage.isAcceptableOrUnknown(data['horodatage']!, _horodatageMeta),
      );
    } else if (isInserting) {
      context.missing(_horodatageMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    } else if (isInserting) {
      context.missing(_detailMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalBleRowData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalBleRowData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      horodatage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}horodatage'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      )!,
    );
  }

  @override
  $JournalBleRowTable createAlias(String alias) {
    return $JournalBleRowTable(attachedDatabase, alias);
  }
}

class JournalBleRowData extends DataClass
    implements Insertable<JournalBleRowData> {
  final int id;

  /// Horodatage ISO millisecondes (heure de Paris).
  final String horodatage;

  /// Type (TypeEvenementH10.name).
  final String type;

  /// Détail libre (durée de déconnexion, message d'erreur…).
  final String detail;
  const JournalBleRowData({
    required this.id,
    required this.horodatage,
    required this.type,
    required this.detail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['horodatage'] = Variable<String>(horodatage);
    map['type'] = Variable<String>(type);
    map['detail'] = Variable<String>(detail);
    return map;
  }

  JournalBleRowCompanion toCompanion(bool nullToAbsent) {
    return JournalBleRowCompanion(
      id: Value(id),
      horodatage: Value(horodatage),
      type: Value(type),
      detail: Value(detail),
    );
  }

  factory JournalBleRowData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalBleRowData(
      id: serializer.fromJson<int>(json['id']),
      horodatage: serializer.fromJson<String>(json['horodatage']),
      type: serializer.fromJson<String>(json['type']),
      detail: serializer.fromJson<String>(json['detail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'horodatage': serializer.toJson<String>(horodatage),
      'type': serializer.toJson<String>(type),
      'detail': serializer.toJson<String>(detail),
    };
  }

  JournalBleRowData copyWith({
    int? id,
    String? horodatage,
    String? type,
    String? detail,
  }) => JournalBleRowData(
    id: id ?? this.id,
    horodatage: horodatage ?? this.horodatage,
    type: type ?? this.type,
    detail: detail ?? this.detail,
  );
  JournalBleRowData copyWithCompanion(JournalBleRowCompanion data) {
    return JournalBleRowData(
      id: data.id.present ? data.id.value : this.id,
      horodatage: data.horodatage.present
          ? data.horodatage.value
          : this.horodatage,
      type: data.type.present ? data.type.value : this.type,
      detail: data.detail.present ? data.detail.value : this.detail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalBleRowData(')
          ..write('id: $id, ')
          ..write('horodatage: $horodatage, ')
          ..write('type: $type, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, horodatage, type, detail);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalBleRowData &&
          other.id == this.id &&
          other.horodatage == this.horodatage &&
          other.type == this.type &&
          other.detail == this.detail);
}

class JournalBleRowCompanion extends UpdateCompanion<JournalBleRowData> {
  final Value<int> id;
  final Value<String> horodatage;
  final Value<String> type;
  final Value<String> detail;
  const JournalBleRowCompanion({
    this.id = const Value.absent(),
    this.horodatage = const Value.absent(),
    this.type = const Value.absent(),
    this.detail = const Value.absent(),
  });
  JournalBleRowCompanion.insert({
    this.id = const Value.absent(),
    required String horodatage,
    required String type,
    required String detail,
  }) : horodatage = Value(horodatage),
       type = Value(type),
       detail = Value(detail);
  static Insertable<JournalBleRowData> custom({
    Expression<int>? id,
    Expression<String>? horodatage,
    Expression<String>? type,
    Expression<String>? detail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (horodatage != null) 'horodatage': horodatage,
      if (type != null) 'type': type,
      if (detail != null) 'detail': detail,
    });
  }

  JournalBleRowCompanion copyWith({
    Value<int>? id,
    Value<String>? horodatage,
    Value<String>? type,
    Value<String>? detail,
  }) {
    return JournalBleRowCompanion(
      id: id ?? this.id,
      horodatage: horodatage ?? this.horodatage,
      type: type ?? this.type,
      detail: detail ?? this.detail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (horodatage.present) {
      map['horodatage'] = Variable<String>(horodatage.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalBleRowCompanion(')
          ..write('id: $id, ')
          ..write('horodatage: $horodatage, ')
          ..write('type: $type, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SessionRowTable sessionRow = $SessionRowTable(this);
  late final $JournalBleRowTable journalBleRow = $JournalBleRowTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessionRow,
    journalBleRow,
  ];
}

typedef $$SessionRowTableCreateCompanionBuilder =
    SessionRowCompanion Function({
      Value<int> id,
      required String etatJson,
      required String majLe,
    });
typedef $$SessionRowTableUpdateCompanionBuilder =
    SessionRowCompanion Function({
      Value<int> id,
      Value<String> etatJson,
      Value<String> majLe,
    });

class $$SessionRowTableFilterComposer
    extends Composer<_$AppDatabase, $SessionRowTable> {
  $$SessionRowTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etatJson => $composableBuilder(
    column: $table.etatJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get majLe => $composableBuilder(
    column: $table.majLe,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionRowTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionRowTable> {
  $$SessionRowTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etatJson => $composableBuilder(
    column: $table.etatJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get majLe => $composableBuilder(
    column: $table.majLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionRowTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionRowTable> {
  $$SessionRowTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get etatJson =>
      $composableBuilder(column: $table.etatJson, builder: (column) => column);

  GeneratedColumn<String> get majLe =>
      $composableBuilder(column: $table.majLe, builder: (column) => column);
}

class $$SessionRowTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionRowTable,
          SessionRowData,
          $$SessionRowTableFilterComposer,
          $$SessionRowTableOrderingComposer,
          $$SessionRowTableAnnotationComposer,
          $$SessionRowTableCreateCompanionBuilder,
          $$SessionRowTableUpdateCompanionBuilder,
          (
            SessionRowData,
            BaseReferences<_$AppDatabase, $SessionRowTable, SessionRowData>,
          ),
          SessionRowData,
          PrefetchHooks Function()
        > {
  $$SessionRowTableTableManager(_$AppDatabase db, $SessionRowTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionRowTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionRowTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionRowTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> etatJson = const Value.absent(),
                Value<String> majLe = const Value.absent(),
              }) =>
                  SessionRowCompanion(id: id, etatJson: etatJson, majLe: majLe),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String etatJson,
                required String majLe,
              }) => SessionRowCompanion.insert(
                id: id,
                etatJson: etatJson,
                majLe: majLe,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionRowTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionRowTable,
      SessionRowData,
      $$SessionRowTableFilterComposer,
      $$SessionRowTableOrderingComposer,
      $$SessionRowTableAnnotationComposer,
      $$SessionRowTableCreateCompanionBuilder,
      $$SessionRowTableUpdateCompanionBuilder,
      (
        SessionRowData,
        BaseReferences<_$AppDatabase, $SessionRowTable, SessionRowData>,
      ),
      SessionRowData,
      PrefetchHooks Function()
    >;
typedef $$JournalBleRowTableCreateCompanionBuilder =
    JournalBleRowCompanion Function({
      Value<int> id,
      required String horodatage,
      required String type,
      required String detail,
    });
typedef $$JournalBleRowTableUpdateCompanionBuilder =
    JournalBleRowCompanion Function({
      Value<int> id,
      Value<String> horodatage,
      Value<String> type,
      Value<String> detail,
    });

class $$JournalBleRowTableFilterComposer
    extends Composer<_$AppDatabase, $JournalBleRowTable> {
  $$JournalBleRowTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get horodatage => $composableBuilder(
    column: $table.horodatage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$JournalBleRowTableOrderingComposer
    extends Composer<_$AppDatabase, $JournalBleRowTable> {
  $$JournalBleRowTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get horodatage => $composableBuilder(
    column: $table.horodatage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JournalBleRowTableAnnotationComposer
    extends Composer<_$AppDatabase, $JournalBleRowTable> {
  $$JournalBleRowTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get horodatage => $composableBuilder(
    column: $table.horodatage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);
}

class $$JournalBleRowTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JournalBleRowTable,
          JournalBleRowData,
          $$JournalBleRowTableFilterComposer,
          $$JournalBleRowTableOrderingComposer,
          $$JournalBleRowTableAnnotationComposer,
          $$JournalBleRowTableCreateCompanionBuilder,
          $$JournalBleRowTableUpdateCompanionBuilder,
          (
            JournalBleRowData,
            BaseReferences<
              _$AppDatabase,
              $JournalBleRowTable,
              JournalBleRowData
            >,
          ),
          JournalBleRowData,
          PrefetchHooks Function()
        > {
  $$JournalBleRowTableTableManager(_$AppDatabase db, $JournalBleRowTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalBleRowTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalBleRowTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalBleRowTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> horodatage = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> detail = const Value.absent(),
              }) => JournalBleRowCompanion(
                id: id,
                horodatage: horodatage,
                type: type,
                detail: detail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String horodatage,
                required String type,
                required String detail,
              }) => JournalBleRowCompanion.insert(
                id: id,
                horodatage: horodatage,
                type: type,
                detail: detail,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JournalBleRowTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JournalBleRowTable,
      JournalBleRowData,
      $$JournalBleRowTableFilterComposer,
      $$JournalBleRowTableOrderingComposer,
      $$JournalBleRowTableAnnotationComposer,
      $$JournalBleRowTableCreateCompanionBuilder,
      $$JournalBleRowTableUpdateCompanionBuilder,
      (
        JournalBleRowData,
        BaseReferences<_$AppDatabase, $JournalBleRowTable, JournalBleRowData>,
      ),
      JournalBleRowData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SessionRowTableTableManager get sessionRow =>
      $$SessionRowTableTableManager(_db, _db.sessionRow);
  $$JournalBleRowTableTableManager get journalBleRow =>
      $$JournalBleRowTableTableManager(_db, _db.journalBleRow);
}
