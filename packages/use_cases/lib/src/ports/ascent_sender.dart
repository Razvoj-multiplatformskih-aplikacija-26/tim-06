import 'package:domain/domain.dart';

enum AscentChangeKind { submission, confirmation, publication, rejection, archival }

AscentChangeKind? changeKindOf(AscentStatus from, AscentStatus to) => switch ((from, to)) {
  (Draft(), Proposed()) => AscentChangeKind.submission,
  (Proposed(), Proposed() || Confirmed()) => AscentChangeKind.confirmation,
  (_, Published()) => AscentChangeKind.publication,
  (_, Rejected()) => AscentChangeKind.rejection,
  (_, Archived()) => AscentChangeKind.archival,
  _ => null,
};

abstract interface class AscentSender {
  Future<Result<Ascent>> send(
      AscentId id,
      AscentChangeKind kind, {
        required String idempotencyKey,
        String? reason,
      });
}