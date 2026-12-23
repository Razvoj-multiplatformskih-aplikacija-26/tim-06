import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:api_client/api_client.dart';
import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:async/async.dart' show StreamGroup;
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

final class LocalFirstAscents implements AscentRepository, AscentFeed {
  LocalFirstAscents({
    required this.database,
    required AscentRepository remote,
    required AscentSender sender,
    this.clock = const SystemClock(),
  }) : _remote = remote,
        _sender = sender;

  static const _catalogRow = 'catalog';

  final LocalDatabase database;
  final AscentRepository _remote;
  final AscentSender _sender;
  final Clock clock;

  final Random _random = Random.secure();
  bool _sending = false;


  @override
  Stream<AscentsSnapshot?> watch() {
    final changes = StreamGroup.merge<void>([
      database.select(database.storedAscents).watch().map<void>((_) {}),
      database.select(database.storedCatalogs).watch().map<void>((_) {}),
      database.select(database.outbox).watch().map<void>((_) {}),
    ]);
    return changes.asyncMap((_) => _snapshot());
  }

  Future<AscentsSnapshot?> _snapshot() async {
    final catalog = await _catalogRecord();
    if (catalog == null) return null;
    final owner = await signedInId();
    if (owner == null) return null;

    final rows = await (database.select(database.storedAscents)..where((t) => t.ownerId.equals(owner))).get();
    final ascents = [for (final row in rows) _ascentOf(row.contract)]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final dto = CatalogDto.fromJson(jsonObject(jsonDecode(catalog.contract)));
    final queue = await (database.select(database.outbox)
      ..where((o) => o.userId.equals(owner))
      ..orderBy([(o) => OrderingTerm.asc(o.id)]))
        .get();

    return AscentsSnapshot(
      ascents: ascents,
      peaks: dto.peaksDomain,
      mountains: dto.mountainsDomain,
      users: dto.usersDomain,
      refreshedAt: catalog.refreshedAt,
      pending: [
        for (final row in queue)
          if (row.problem == null) _pendingOf(row),
      ],
      rejections: [
        for (final row in queue)
          if (row.problem != null) _rejectionOf(row),
      ],
    );
  }

  @override
  Future<List<Ascent>> loadAscents() async {
    final owner = await signedInId();
    if (owner == null) return const <Ascent>[];
    final rows = await (database.select(database.storedAscents)..where((t) => t.ownerId.equals(owner))).get();
    return [for (final row in rows) _ascentOf(row.contract)]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Mountain>> loadMountains() async {
    final catalog = await _catalogDto();
    return catalog == null ? const <Mountain>[] : catalog.mountainsDomain;
  }

  @override
  Future<List<Peak>> loadPeaks() async {
    final catalog = await _catalogDto();
    return catalog == null ? const <Peak>[] : catalog.peaksDomain;
  }

  @override
  Future<List<User>> loadUsers() async {
    final catalog = await _catalogDto();
    return catalog == null ? const <User>[] : catalog.usersDomain;
  }

  @override
  Future<Ascent?> find(AscentId id) async {
    final row = await (database.select(database.storedAscents)..where((t) => t.id.equals(id.value))).getSingleOrNull();
    return row == null ? null : _ascentOf(row.contract);
  }


  @override
  Future<void> refresh() async {
    await _pull();
    unawaited(send());
  }

  Future<void> _pull() async {
    final owner = await signedInId();
    if (owner == null) return;

    final remote = _remote;
    if (remote is HttpAscentRepository) remote.refresh();

    final mountains = await _remote.loadMountains();
    final peaks = await _remote.loadPeaks();
    final users = await _remote.loadUsers();
    final ascents = await _remote.loadAscents();
    final waiting = await _waiting(owner);

    await database.transaction(() async {
      if (await signedInId() != owner) return;

      for (final ascent in ascents) {
        if (waiting.contains(ascent.id.value)) continue;
        await _store(ascent, owner);
      }

      final keep = <String>{for (final ascent in ascents) ascent.id.value, ...waiting};
      if (keep.isEmpty) {
        await database.delete(database.storedAscents).go();
      } else {
        await (database.delete(database.storedAscents)..where((t) => t.id.isNotIn(keep.toList()))).go();
      }

      final catalog = CatalogDto(
        mountains: [for (final mountain in mountains) mountain.toDto()],
        peaks: [for (final peak in peaks) peak.toDto()],
        users: [for (final user in users) user.toDto()],
      );
      await database
          .into(database.storedCatalogs)
          .insertOnConflictUpdate(
        StoredCatalogsCompanion.insert(
          id: _catalogRow,
          contract: jsonEncode(catalog.toJson()),
          refreshedAt: clock.now(),
        ),
      );
    });
  }

  @override
  Future<Result<Ascent>> add(Ascent ascent) async {
    final created = await _remote.add(ascent);
    if (created case Success<Ascent>(:final value)) {
      final owner = await signedInId();
      if (owner != null) await _store(value, owner);
    }
    return created;
  }

  @override
  Future<Result<Ascent>> replace(Ascent ascent, {required AscentStatus from}) async {
    final kind = changeKindOf(from, ascent.status);
    if (kind == null) {
      throw ArgumentError.value(ascent, 'ascent', 'Nepoznat prelaz: $from -> ${ascent.status}');
    }
    final reason = switch (ascent.status) {
      Rejected(:final reason) => reason,
      _ => null,
    };

    await database.transaction(() async {
      final owner = await signedInId();
      if (owner == null) {
        throw const RepositoryException('Niko nije prijavljen', failure: RepositoryFailure.sessionExpired);
      }
      await _store(ascent, owner);
      await database
          .into(database.outbox)
          .insert(
        OutboxCompanion.insert(
          idempotencyKey: _newKey(),
          userId: owner,
          ascentId: ascent.id.value,
          kind: kind.name,
          recordedAt: clock.now(),
          reason: Value(reason),
        ),
      );
    });

    unawaited(send());
    return Success(ascent);
  }
  Future<void> send() async {
    if (_sending) return;
    _sending = true;
    var sent = false;
    try {
      while (await _sendNext()) {
        sent = true;
      }
    } finally {
      _sending = false;
    }
    if (!sent) return;
    try {
      await _pull();
    } on RepositoryException {
      return;
    }
  }

  Future<bool> _sendNext() async {
    final owner = await signedInId();
    if (owner == null) return false;

    final next = await (database.select(database.outbox)
      ..where((o) => o.userId.equals(owner) & o.problem.isNull())
      ..orderBy([(o) => OrderingTerm.asc(o.id)])
      ..limit(1))
        .getSingleOrNull();
    if (next == null) return false;

    final Result<Ascent> answer;
    try {
      answer = await _sender.send(
        AscentId(next.ascentId),
        AscentChangeKind.values.byName(next.kind),
        idempotencyKey: next.idempotencyKey,
        reason: next.reason,
      );
    } on RepositoryException catch (error) {
      if (error.failure != RepositoryFailure.refused) return false;
      await _reject(
        next,
        const ProblemDto(status: 400, code: ErrorCodes.badRequest, title: 'Server nije prihvatio izmenu.'),
      );
      return true;
    } on Object {
      return false;
    }

    switch (answer) {
      case Success<Ascent>(:final value):
        await database.transaction(() async {
          await (database.delete(database.outbox)..where((o) => o.id.equals(next.id))).go();
          final waiting = await _waiting(owner);
          if (!waiting.contains(next.ascentId)) await _store(value, owner);
        });
      case Failure<Ascent>(:final error):
        await _reject(next, error.toProblem());
    }
    return true;
  }

  Future<void> _reject(OutboxData row, ProblemDto problem) async {
    Ascent? fresh;
    try {
      fresh = await _remote.find(AscentId(row.ascentId));
    } on RepositoryException {
      fresh = null;
    }
    final owner = await signedInId();
    final latest = fresh;

    await database.transaction(() async {
      await (database.update(database.outbox)..where((o) => o.id.equals(row.id))).write(
        OutboxCompanion(problem: Value(jsonEncode(problem.toJson()))),
      );
      if (latest != null && owner != null) await _store(latest, owner);
    });
  }

  @override
  Future<void> dismissRejection(int id) async {
    await (database.delete(database.outbox)..where((o) => o.id.equals(id))).go();
  }

  Future<int> pendingCount() async {
    final owner = await signedInId();
    if (owner == null) return 0;
    return (await _waitingRows(owner)).length;
  }

  Future<String?> signedInId() async {
    final row = await database.select(database.signedInUsers).getSingleOrNull();
    return row?.id;
  }


  Future<Set<String>> _waiting(String owner) async =>
      {for (final row in await _waitingRows(owner)) row.ascentId};

  Future<List<OutboxData>> _waitingRows(String owner) =>
      (database.select(database.outbox)..where((o) => o.userId.equals(owner) & o.problem.isNull())).get();

  Future<StoredCatalog?> _catalogRecord() =>
      (database.select(database.storedCatalogs)..where((t) => t.id.equals(_catalogRow))).getSingleOrNull();

  Future<CatalogDto?> _catalogDto() async {
    final row = await _catalogRecord();
    return row == null ? null : CatalogDto.fromJson(jsonObject(jsonDecode(row.contract)));
  }

  Future<void> _store(Ascent ascent, String owner) => database
      .into(database.storedAscents)
      .insertOnConflictUpdate(
    StoredAscentsCompanion.insert(
      id: ascent.id.value,
      ownerId: owner,
      contract: jsonEncode(ascent.toDto().toJson()),
    ),
  );

  Ascent _ascentOf(String contract) => AscentDto.fromJson(jsonObject(jsonDecode(contract))).toDomain();

  PendingChange _pendingOf(OutboxData row) => PendingChange(
    id: row.id,
    ascentId: AscentId(row.ascentId),
    kind: AscentChangeKind.values.byName(row.kind),
    recordedAt: row.recordedAt,
  );

  RejectedChange _rejectionOf(OutboxData row) {
    final problem = ProblemDto.fromJson(jsonObject(jsonDecode(row.problem!)));
    return RejectedChange(
      id: row.id,
      ascentId: AscentId(row.ascentId),
      kind: AscentChangeKind.values.byName(row.kind),
      recordedAt: row.recordedAt,
      title: problem.title,
      error: problem.toDomainError(),
    );
  }

  String _newKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
