import 'dart:async';

import 'clock.dart';
import 'ports/ascent_feed.dart';
import 'ports/ascent_repository.dart';

final class OnlineAscentFeed implements AscentFeed {
  OnlineAscentFeed(this._ascents, {Clock clock = const SystemClock()}) : _clock = clock;

  final AscentRepository _ascents;
  final Clock _clock;
  final StreamController<AscentsSnapshot?> _updates = StreamController<AscentsSnapshot?>.broadcast();

  AscentsSnapshot? _last;

  @override
  Stream<AscentsSnapshot?> watch() async* {
    yield _last;
    yield* _updates.stream;
  }

  @override
  Future<void> refresh() async {
    final mountains = await _ascents.loadMountains();
    final peaks = await _ascents.loadPeaks();
    final users = await _ascents.loadUsers();
    final ascents = await _ascents.loadAscents();
    final snapshot = AscentsSnapshot(
      ascents: ascents,
      peaks: peaks,
      mountains: mountains,
      users: users,
      refreshedAt: _clock.now(),
    );
    _last = snapshot;
    if (!_updates.isClosed) _updates.add(snapshot);
  }

  @override
  Future<void> dismissRejection(int id) async {}

  Future<void> close() => _updates.close();
}
