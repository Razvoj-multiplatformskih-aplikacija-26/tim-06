@Tags(['sqlite'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/local/local_database.dart';
import 'package:mobile/data/local_first_ascents.dart';
import 'package:use_cases/use_cases.dart';

void main() {
  late Directory folder;
  late File file;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('staze-red');
    file = File('${folder.path}/staze.sqlite');
  });

  tearDown(() async {
    if (folder.existsSync()) await folder.delete(recursive: true);
  });

  test('izmena bez mreze ceka u redu i posle ponovnog pokretanja', () async {
    var database = LocalDatabase(NativeDatabase(file));
    await _signIn(database);
    var ascents = _ascentsOver(database);

    final saved = await ascents.replace(_submitted, from: const Draft());

    expect(saved, isA<Success<Ascent>>(), reason: 'izmena je sacuvana na uredjaju');
    expect(await ascents.pendingCount(), 1);
    final waiting = await database.select(database.outbox).getSingle();
    expect(waiting.kind, AscentChangeKind.submission.name);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    await database.close();

    database = LocalDatabase(NativeDatabase(file));
    ascents = _ascentsOver(database);

    final queue = await database.select(database.outbox).get();
    expect(queue, hasLength(1), reason: 'red nije nestao sa aplikacijom');
    expect(queue.single.idempotencyKey, waiting.idempotencyKey, reason: 'isti kljuc ide uz svaki pokusaj');
    expect(queue.single.problem, isNull, reason: 'izmena jos ceka, nije odbijena');
    expect(await ascents.find(_id), isNotNull, reason: 'ekran vidi izmenu i bez mreze');

    await database.close();
  });
}

const _id = AscentId('a-1');

LocalFirstAscents _ascentsOver(LocalDatabase database) =>
    LocalFirstAscents(database: database, remote: _Remote(), sender: const _OfflineSender());

Future<void> _signIn(LocalDatabase database) => database
    .into(database.signedInUsers)
    .insertOnConflictUpdate(
  SignedInUsersCompanion.insert(id: _marko.id.value, contract: jsonEncode(_marko.toDto().toJson())),
);

const _marko = User(UserId('u-marko'), 'Marko T.', Role.hiker);

final _submitted = Ascent(
  _id,
  const PeakId('p-1'),
  _marko.id,
  switch (AscentTitle.parse('Staza za test')) {
    Success<AscentTitle>(:final value) => value,
    Failure<AscentTitle>() => throw StateError('naslov iz testa ne prolazi pravilo'),
  },
  null,
  Difficulty.moderate,
  8.5,
  const [Waypoint(0, 900, 'Polazak', null, null), Waypoint(8.5, 1800, 'Vrh', null, null)],
  const [],
  const Proposed({}),
  DateTime.utc(2026, 12, 1),
);

final class _Remote implements AscentRepository {
  @override
  Future<Result<Ascent>> add(Ascent ascent) async => Success(ascent);

  @override
  Future<Ascent?> find(AscentId id) async => null;

  @override
  Future<List<Ascent>> loadAscents() async => const <Ascent>[];

  @override
  Future<List<Mountain>> loadMountains() async => const <Mountain>[];

  @override
  Future<List<Peak>> loadPeaks() async => const <Peak>[];

  @override
  Future<List<User>> loadUsers() async => const <User>[];

  @override
  Future<Result<Ascent>> replace(Ascent ascent, {required AscentStatus from}) async =>
      throw StateError('red salje preko AscentSender-a, ne ovuda');
}

final class _OfflineSender implements AscentSender {
  const _OfflineSender();

  @override
  Future<Result<Ascent>> send(
      AscentId id,
      AscentChangeKind kind, {
        required String idempotencyKey,
        String? reason,
      }) async => throw const RepositoryException('Server nije dostupan', failure: RepositoryFailure.unreachable);
}
