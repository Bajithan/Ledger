import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:ledger/core/app_identity.dart';
import 'package:ledger/core/utils/date_utils.dart';

part 'app_database.g.dart';

/// Stores calendar day-precision dates as timezone-independent YYYYMMDD ints.
class DayDateConverter extends TypeConverter<DateTime, int> {
  const DayDateConverter();

  @override
  DateTime fromSql(int fromDb) => AppDateUtils.fromYyyymmdd(fromDb);

  @override
  int toSql(DateTime value) => AppDateUtils.toYyyymmdd(value);
}

class Homes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Person')
class People extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId =>
      integer().nullable().references(Categories, #id)();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  BoolColumn get noteEnabled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_entries_date', columns: {#date})
@TableIndex(name: 'idx_entries_type_date', columns: {#type, #date})
@TableIndex(name: 'idx_entries_home', columns: {#homeId})
@TableIndex(name: 'idx_entries_person', columns: {#personId})
@TableIndex(name: 'idx_entries_category', columns: {#categoryId})
class Entries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  IntColumn get date => integer().map(const DayDateConverter())();
  TextColumn get storeOrSource => text().withDefault(const Constant(''))();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  IntColumn get homeId => integer().nullable().references(Homes, #id)();
  IntColumn get personId => integer().nullable().references(People, #id)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [Homes, People, Categories, Entries, AppSettings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(
          executor ??
              driftDatabase(
                name: AppIdentity.dbName,
                web: DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.js'),
                ),
              ),
        );

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
