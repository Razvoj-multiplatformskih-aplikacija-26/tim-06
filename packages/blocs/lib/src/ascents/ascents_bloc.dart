import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'ascents_event.dart';
import 'ascents_state.dart';

class AscentsBloc extends Bloc<AscentsEvent, AscentsState> {
  AscentsBloc({
    required AscentRepository repository,
    required AscentFeed feed,
    required User currentUser,
    Clock clock = const SystemClock(),
    Duration refreshEvery = const Duration(seconds: 30),
  }) : _feed = feed,
        _currentUser = currentUser,
        _refreshEvery = refreshEvery,
        _create = CreateAscentUseCase(ascents: repository, clock: clock),
        _submit = SubmitAscent(ascents: repository),
        _confirm = ConfirmAscent(ascents: repository, clock: clock),
        _publish = PublishAscent(ascents: repository, clock: clock),
        _reject = RejectAscent(ascents: repository, clock: clock),
        _archive = ArchiveAscent(ascents: repository, clock: clock),
        super(const AscentsLoading()) {
    on<AscentsRequested>(_onRequested);
    on<AscentsRefreshRequested>(_onRefreshRequested);
    on<AscentsSnapshotArrived>(_onSnapshotArrived);
    on<AscentRejectionDismissed>(_onRejectionDismissed);
    on<AscentCreated>(_onCreated);
    on<AscentSubmitted>(_onSubmitted);
    on<AscentConfirmed>(_onConfirmed);
    on<AscentPublished>(_onPublished);
    on<AscentRejected>(_onRejected);
    on<AscentArchived>(_onArchived);
    on<AscentErrorCleared>(_onErrorCleared);
  }

  final AscentFeed _feed;
  final User _currentUser;
  final Duration _refreshEvery;
  final CreateAscentUseCase _create;
  final SubmitAscent _submit;
  final ConfirmAscent _confirm;
  final PublishAscent _publish;
  final RejectAscent _reject;
  final ArchiveAscent _archive;

  StreamSubscription<AscentsSnapshot?>? _snapshots;
  Timer? _timer;

  AscentsSnapshot? _snapshot;
  RepositoryFailure? _refreshFailure;
  DomainError? _lastError;
  RepositoryFailure? _lastFailure;

  User get currentUser => _currentUser;

  AscentsState _stateOf() {
    final snapshot = _snapshot;
    if (snapshot == null) {
      final failure = _refreshFailure;
      return failure == null ? const AscentsLoading() : AscentsFailure(failure);
    }
    return AscentsLoaded(
      snapshot.ascents,
      snapshot.peaks,
      snapshot.mountains,
      snapshot.users,
      lastError: _lastError,
      lastFailure: _lastFailure,
      refreshedAt: snapshot.refreshedAt,
      refreshFailure: _refreshFailure,
      pending: snapshot.pending,
      rejections: snapshot.rejections,
    );
  }

  Future<void> _onRequested(AscentsRequested event, Emitter<AscentsState> emit) async {
    await _snapshots?.cancel();
    _snapshots = _feed.watch().listen(
          (snapshot) => add(AscentsSnapshotArrived(snapshot)),
      onError: (Object error, StackTrace stackTrace) => addError(error, stackTrace),
    );
    _timer?.cancel();
    if (_refreshEvery > Duration.zero) {
      _timer = Timer.periodic(_refreshEvery, (_) => add(const AscentsRefreshRequested()));
    }
    await _refresh(emit);
  }

  Future<void> _onRefreshRequested(AscentsRefreshRequested event, Emitter<AscentsState> emit) => _refresh(emit);

  Future<void> _refresh(Emitter<AscentsState> emit) async {
    try {
      await _feed.refresh();
      _refreshFailure = null;
    } on RepositoryException catch (error) {
      _refreshFailure = error.failure;
    } on Object {
      _refreshFailure = RepositoryFailure.unavailable;
    }
    emit(_stateOf());
  }

  void _onSnapshotArrived(AscentsSnapshotArrived event, Emitter<AscentsState> emit) {
    _snapshot = event.snapshot;
    emit(_stateOf());
  }

  Future<void> _onRejectionDismissed(AscentRejectionDismissed event, Emitter<AscentsState> emit) async {
    await _feed.dismissRejection(event.id);
  }

  void _onErrorCleared(AscentErrorCleared event, Emitter<AscentsState> emit) {
    _lastError = null;
    _lastFailure = null;
    emit(_stateOf());
  }

  Future<void> _onCreated(AscentCreated event, Emitter<AscentsState> emit) async {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    try {
      final result = await _create(
        id: AscentId('local-${DateTime.now().microsecondsSinceEpoch}'),
        peakId: event.peakId,
        author: _currentUser,
        title: event.title,
        difficulty: event.difficulty,
        distanceKm: event.distanceKm,
        waypoints: event.waypoints,
        description: event.description,
        track: event.track,
      );
      switch (result) {
        case Failure<Ascent>(:final error):
          _lastError = error;
          _lastFailure = null;
        case Success<Ascent>(:final value):
          _lastError = null;
          _lastFailure = null;
          _snapshot = snapshot.copyWith(ascents: [value, ...snapshot.ascents]);
      }
      emit(_stateOf());
    } on RepositoryException catch (error) {
      _lastError = null;
      _lastFailure = error.failure;
      emit(_stateOf());
    }
  }

  Future<void> _run(Emitter<AscentsState> emit, Future<Result<Ascent>> Function() action) async {
    final snapshot = _snapshot;
    if (snapshot == null) return;

    try {
      final result = await action();
      switch (result) {
        case Failure<Ascent>(:final error):
          _lastError = error;
          _lastFailure = null;
          emit(_stateOf());
          await _refresh(emit);
        case Success<Ascent>(:final value):
          _lastError = null;
          _lastFailure = null;
          _snapshot = _snapshot?.copyWith(ascents: _replaced(value));
          emit(_stateOf());
      }
    } on RepositoryException catch (error) {
      _lastError = null;
      _lastFailure = error.failure;
      emit(_stateOf());
    } on Object {
      _lastError = null;
      _lastFailure = RepositoryFailure.unavailable;
      emit(_stateOf());
    }
  }

  List<Ascent> _replaced(Ascent value) {
    final ascents = _snapshot?.ascents ?? const <Ascent>[];
    return [
      for (final ascent in ascents)
        if (ascent.id == value.id) value else ascent,
    ];
  }

  Future<void> _onSubmitted(AscentSubmitted event, Emitter<AscentsState> emit) =>
      _run(emit, () => _submit(id: event.id, by: _currentUser));

  Future<void> _onConfirmed(AscentConfirmed event, Emitter<AscentsState> emit) =>
      _run(emit, () => _confirm(id: event.id, by: _currentUser));

  Future<void> _onPublished(AscentPublished event, Emitter<AscentsState> emit) =>
      _run(emit, () => _publish(id: event.id, by: _currentUser));

  Future<void> _onRejected(AscentRejected event, Emitter<AscentsState> emit) =>
      _run(emit, () => _reject(id: event.id, by: _currentUser, reason: event.reason));

  Future<void> _onArchived(AscentArchived event, Emitter<AscentsState> emit) =>
      _run(emit, () => _archive(id: event.id, by: _currentUser));

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _snapshots?.cancel();
    return super.close();
  }
}