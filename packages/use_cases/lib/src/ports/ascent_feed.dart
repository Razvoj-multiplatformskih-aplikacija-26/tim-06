import 'package:domain/domain.dart';

import 'ascent_sender.dart';


final class PendingChange {
  const PendingChange({required this.id, required this.ascentId, required this.kind, required this.recordedAt});

  final int id;
  final AscentId ascentId;
  final AscentChangeKind kind;

  final DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      other is PendingChange &&
          other.id == id &&
          other.ascentId == ascentId &&
          other.kind == kind &&
          other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(id, ascentId, kind, recordedAt);
}

final class RejectedChange {
  const RejectedChange({
    required this.id,
    required this.ascentId,
    required this.kind,
    required this.recordedAt,
    required this.title,
    this.error,
  });

  final int id;
  final AscentId ascentId;
  final AscentChangeKind kind;
  final DateTime recordedAt;

  final String title;

  final DomainError? error;

  @override
  bool operator ==(Object other) =>
      other is RejectedChange &&
          other.id == id &&
          other.ascentId == ascentId &&
          other.kind == kind &&
          other.recordedAt == recordedAt &&
          other.title == title &&
          other.error == error;

  @override
  int get hashCode => Object.hash(id, ascentId, kind, recordedAt, title, error);
}

final class AscentsSnapshot {
  const AscentsSnapshot({
    required this.ascents,
    required this.peaks,
    required this.mountains,
    required this.users,
    required this.refreshedAt,
    this.pending = const <PendingChange>[],
    this.rejections = const <RejectedChange>[],
  });

  final List<Ascent> ascents;
  final List<Peak> peaks;
  final List<Mountain> mountains;
  final List<User> users;

  final DateTime? refreshedAt;

  final List<PendingChange> pending;
  final List<RejectedChange> rejections;

  AscentsSnapshot copyWith({List<Ascent>? ascents}) => AscentsSnapshot(
    ascents: ascents ?? this.ascents,
    peaks: peaks,
    mountains: mountains,
    users: users,
    refreshedAt: refreshedAt,
    pending: pending,
    rejections: rejections,
  );
}

abstract interface class AscentFeed {
  Stream<AscentsSnapshot?> watch();

  Future<void> refresh();

  Future<void> dismissRejection(int id);
}
