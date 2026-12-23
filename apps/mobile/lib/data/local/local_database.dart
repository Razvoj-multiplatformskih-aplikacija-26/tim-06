import 'package:drift/drift.dart';

part 'local_database.g.dart';

class StoredAscents extends Table {
  TextColumn get id => text()();

  TextColumn get ownerId => text()();

  TextColumn get contract => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class StoredCatalogs extends Table {
  TextColumn get id => text()();

  TextColumn get contract => text()();

  DateTimeColumn get refreshedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class SignedInUsers extends Table {
  TextColumn get id => text()();

  TextColumn get contract => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get idempotencyKey => text().unique()();

  TextColumn get userId => text()();

  TextColumn get ascentId => text()();

  TextColumn get kind => text()();

  TextColumn get reason => text().nullable()();

  DateTimeColumn get recordedAt => dateTime()();

  TextColumn get problem => text().nullable()();
}

@DriftDatabase(tables: [StoredAscents, StoredCatalogs, SignedInUsers, Outbox])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {

    },
  );

  Future<void> clearCache() => transaction(() async {
    await delete(storedAscents).go();
    await delete(storedCatalogs).go();
    await delete(signedInUsers).go();
  });
}
