import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'api_client.dart';

final class HttpAscentRepository implements AscentRepository, AscentSender {
  HttpAscentRepository(this._api);

  final ApiClient _api;

  Future<CatalogDto>? _catalog;

  void refresh() => _catalog = null;

  Future<CatalogDto> _loadCatalog() async {
    final pending = _catalog ??= _fetchCatalog();
    try {
      return await pending;
    } on Object {
      _catalog = null;
      rethrow;
    }
  }

  Future<CatalogDto> _fetchCatalog() async {
    final answer = await _api.get(ApiPaths.catalog);
    return accepted(answer, (json) => CatalogDto.fromJson(object(json)));
  }

  @override
  Future<List<Mountain>> loadMountains() async => (await _loadCatalog()).mountainsDomain;

  @override
  Future<List<Peak>> loadPeaks() async => (await _loadCatalog()).peaksDomain;

  @override
  Future<List<User>> loadUsers() async => (await _loadCatalog()).usersDomain;

  @override
  Future<List<Ascent>> loadAscents() async {
    final answer = await _api.get(ApiPaths.ascents);
    return accepted(answer, (json) => [for (final item in objects(json)) AscentDto.fromJson(item).toDomain()]);
  }

  @override
  Future<Ascent?> find(AscentId id) async {
    final answer = await _api.get(ApiPaths.ascent(id.value));
    if (answer case ApiRejected(error: NotFound())) return null;
    return accepted(answer, _ascent);
  }

  @override
  Future<Result<Ascent>> add(Ascent ascent) async {
    final body = NewAscentDto(
      peakId: ascent.peakId.value,
      title: ascent.title.text,
      description: ascent.description?.text,
      difficulty: ascent.difficulty.name,
      distanceKm: ascent.distanceKm,
      waypoints: [for (final waypoint in ascent.waypoints) waypoint.toDto()],
      track: [for (final point in ascent.track) point.toDto()],
    );
    return resultOf(await _api.post(ApiPaths.ascents, body: body.toJson()), _ascent);
  }
  @override
  Future<Result<Ascent>> replace(Ascent ascent, {required AscentStatus from}) {
    final kind = changeKindOf(from, ascent.status);
    if (kind == null) {
      throw ArgumentError.value(ascent, 'ascent', 'Nepoznat prelaz: $from -> ${ascent.status}');
    }
    final reason = switch (ascent.status) {
      Rejected(:final reason) => reason,
      _ => null,
    };
    return _change(ascent.id, kind, reason: reason);
  }

  @override
  Future<Result<Ascent>> send(
      AscentId id,
      AscentChangeKind kind, {
        required String idempotencyKey,
        String? reason,
      }) => _change(id, kind, reason: reason, idempotencyKey: idempotencyKey);

  Future<Result<Ascent>> _change(
      AscentId id,
      AscentChangeKind kind, {
        String? reason,
        String? idempotencyKey,
      }) async {
    final value = id.value;
    final answer = await switch (kind) {
      AscentChangeKind.submission => _api.post(ApiPaths.submission(value), idempotencyKey: idempotencyKey),
      AscentChangeKind.confirmation => _api.post(ApiPaths.confirmation(value), idempotencyKey: idempotencyKey),
      AscentChangeKind.publication => _api.post(ApiPaths.publication(value), idempotencyKey: idempotencyKey),
      AscentChangeKind.rejection => _api.post(
        ApiPaths.rejection(value),
        body: RejectionDto(reason: reason ?? '').toJson(),
        idempotencyKey: idempotencyKey,
      ),
      AscentChangeKind.archival => _api.post(ApiPaths.archival(value), idempotencyKey: idempotencyKey),
    };
    return resultOf(answer, _ascent);
  }

  Ascent _ascent(Object? json) => AscentDto.fromJson(object(json)).toDomain();
}