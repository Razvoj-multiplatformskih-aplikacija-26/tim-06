import 'package:domain/domain.dart';

import 'ports/ascent_repository.dart';

const _attempts = 3;

Future<Result<Ascent>> changeStatus(
    AscentRepository ascents,
    AscentId id, {
      required Result<Ascent> Function(Ascent current) change,
      UserId? by,
    }) async {
  Result<Ascent>? outcome;

  for (var attempt = 0; attempt < _attempts; attempt++) {
    final current = await ascents.find(id);
    if (current == null) return const Failure(NotFound());

    final wanted = change(current);
    switch (wanted) {
      case Failure<Ascent>(:final error):
        if (error case InvalidTransition(:final from, :final to) when sameIntent(from, to)) {
          return Success(current);
        }
        if (error is AlreadyConfirmed && by != null && confirmersOf(current.status).contains(by)) {
          return Success(current);
        }
        return wanted;

      case Success<Ascent>(:final value):
        outcome = await ascents.replace(value, from: current.status);
        if (outcome case Failure<Ascent>(error: InvalidTransition(:final from))
        when from.runtimeType != current.status.runtimeType) {
          continue;
        }
        return outcome;
    }
  }

  return outcome ?? const Failure(NotFound());
}
