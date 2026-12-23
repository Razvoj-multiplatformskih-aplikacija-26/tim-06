import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

void main() {
  group('sukob dva uredjaja', () {
    test('objava pa odbijanje: druga izmena je odbijena, prva vazi', () async {
      final ascents = _Ascents(_ascent(Confirmed(const {_ana, _petar}, _at)));

      final first = await PublishAscent(ascents: ascents, clock: _clock)(id: _id, by: _moderator);
      final second = await RejectAscent(
        ascents: ascents,
        clock: _clock,
      )(id: _id, by: _moderator, reason: 'Trag nije tacan');

      expect(first, isA<Success<Ascent>>());
      expect(second, isA<Failure<Ascent>>());
      expect((second as Failure<Ascent>).error, isA<InvalidTransition>());
      expect(ascents.current.status, isA<Published>());
    });

    test('potvrda staze koja je u medjuvremenu povucena je odbijena', () async {
      final ascents = _Ascents(_ascent(const Proposed({_ana})));
      await ArchiveAscent(ascents: ascents, clock: _clock)(id: _id, by: _author);

      final late = await ConfirmAscent(ascents: ascents, clock: _clock)(id: _id, by: _petarUser);

      expect(late, isA<Failure<Ascent>>());
      expect((late as Failure<Ascent>).error, isA<InvalidTransition>());
      expect(ascents.current.status, isA<Archived>());
    });
  });

  group('ista namera nije sukob', () {
    test('druga objava iste staze uspeva, sa stanjem koje je prva upisala', () async {
      final ascents = _Ascents(_ascent(Confirmed(const {_ana, _petar}, _at)));
      final publish = PublishAscent(ascents: ascents, clock: _clock);

      final first = await publish(id: _id, by: _moderator);
      final second = await publish(id: _id, by: _otherModerator);

      expect(first, isA<Success<Ascent>>());
      expect(second, isA<Success<Ascent>>());
      final published = (second as Success<Ascent>).value.status as Published;
      expect(published.publishedBy, _moderator.id, reason: 'vazi odluka onoga ko je stigao prvi');
    });

    test('potvrda planinara koji je vec potvrdio prolazi kao uspeh', () async {
      final ascents = _Ascents(_ascent(const Proposed({_ana})));

      final again = await ConfirmAscent(ascents: ascents, clock: _clock)(id: _id, by: _anaUser);

      expect(again, isA<Success<Ascent>>());
      expect(confirmersOf(ascents.current.status), {_ana});
    });

    test('druga potvrda drugog planinara nije ista namera nego nov glas', () async {
      final ascents = _Ascents(_ascent(const Proposed({_ana})));

      final second = await ConfirmAscent(ascents: ascents, clock: _clock)(id: _id, by: _petarUser);

      expect(second, isA<Success<Ascent>>());
      expect(ascents.current.status, isA<Confirmed>());
    });
  });

  test('kada neko upise izmenu izmedju citanja i upisa, pravilo se proverava iznova', () async {
    final ascents = _Ascents(_ascent(Confirmed(const {_ana, _petar}, _at)))
      ..changeBeforeNextWrite = _ascent(Published(_otherModeratorId, _at));

    final result = await PublishAscent(ascents: ascents, clock: _clock)(id: _id, by: _moderator);

    expect(result, isA<Success<Ascent>>(), reason: 'drugi pokusaj vidi objavljenu stazu: ista namera');
    expect(ascents.replaceCalls, 1, reason: 'drugi put se upis i ne pokusava');
  });
}

const _id = AscentId('a-1');
const _peak = PeakId('p-1');
const _ana = UserId('u-ana');
const _petar = UserId('u-petar');
const _authorId = UserId('u-marko');
const _moderatorId = UserId('u-mod');
const _otherModeratorId = UserId('u-mod-2');
final _at = DateTime.utc(2026, 12, 1, 10);

const _anaUser = User(_ana, 'Ana V.', Role.hiker);
const _petarUser = User(_petar, 'Petar K.', Role.hiker);
const _author = User(_authorId, 'Marko T.', Role.hiker);
const _moderator = User(_moderatorId, 'moderator', Role.moderator);
const _otherModerator = User(_otherModeratorId, 'moderator 2', Role.moderator);

final _clock = FixedClock(DateTime.utc(2026, 12, 10, 12));

Ascent _ascent(AscentStatus status) => Ascent(
  _id,
  _peak,
  _authorId,
  _title,
  null,
  Difficulty.moderate,
  8.5,
  const [Waypoint(0, 900, 'Polazak', null, null), Waypoint(8.5, 1800, 'Vrh', null, null)],
  const [],
  status,
  DateTime.utc(2026, 11, 1),
);

final _title = switch (AscentTitle.parse('Staza za test')) {
  Success<AscentTitle>(:final value) => value,
  Failure<AscentTitle>() => throw StateError('naslov iz testa ne prolazi pravilo'),
};

final class _Ascents implements AscentRepository {
  _Ascents(this._ascent);

  Ascent _ascent;
  int replaceCalls = 0;

  Ascent? changeBeforeNextWrite;

  Ascent get current => _ascent;

  @override
  Future<Ascent?> find(AscentId id) async => _ascent.id == id ? _ascent : null;

  @override
  Future<Result<Ascent>> replace(Ascent ascent, {required AscentStatus from}) async {
    if (changeBeforeNextWrite case final other?) {
      _ascent = other;
      changeBeforeNextWrite = null;
    }
    replaceCalls++;
    if (_ascent.status.runtimeType != from.runtimeType) {
      return Failure<Ascent>(InvalidTransition(_ascent.status, ascent.status));
    }
    _ascent = ascent;
    return Success<Ascent>(ascent);
  }

  @override
  Future<Result<Ascent>> add(Ascent ascent) async {
    _ascent = ascent;
    return Success<Ascent>(ascent);
  }

  @override
  Future<List<Ascent>> loadAscents() async => [_ascent];

  @override
  Future<List<Mountain>> loadMountains() async => const <Mountain>[];

  @override
  Future<List<Peak>> loadPeaks() async => const <Peak>[];

  @override
  Future<List<User>> loadUsers() async => const <User>[];
}
