import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:postgres/postgres.dart' hide Result;
import 'package:use_cases/use_cases.dart';

typedef Answer = ({int status, String body});

typedef ReplayedAnswer = ({int status, String body, bool replayed});

final class Idempotency {
  const Idempotency(
      this._database, {
        required Clock clock,
        this.keepFor = const Duration(hours: 24),
        this.abandonedAfter = const Duration(seconds: 60),
      }) : _clock = clock;

  final Pool<void> _database;
  final Clock _clock;

  final Duration keepFor;


  final Duration abandonedAfter;

  Future<ReplayedAnswer> run({
    required UserId user,
    required String? key,
    required String fingerprint,
    required Future<Answer> Function() work,
  }) async {

    if (key == null || key.isEmpty) {
      final answer = await work();
      return (status: answer.status, body: answer.body, replayed: false);
    }
    if (key.length > 255) {
      return _problem(
        const ProblemDto(status: 400, code: ErrorCodes.badRequest, title: 'Idempotency-Key je predugacak'),
      );
    }

    final now = _clock.now();
    await _forgetOld(now.subtract(keepFor));

    if (!await _claim(user: user, key: key, fingerprint: fingerprint, now: now)) {
      return _earlier(user: user, key: key, fingerprint: fingerprint);
    }

    final Answer answer;
    try {
      answer = await work();
    } on Object {
      await _forget(user, key);
      rethrow;
    }

    if (answer.status >= 500) {
      await _forget(user, key);
    } else {
      await _save(user: user, key: key, answer: answer);
    }
    return (status: answer.status, body: answer.body, replayed: false);
  }

  Future<ReplayedAnswer> _earlier({
    required UserId user,
    required String key,
    required String fingerprint,
  }) async {
    final saved = await _saved(user, key);
    if (saved == null) {
      return _problem(_inUse);
    }
    if (saved.fingerprint != fingerprint) {
      return _problem(_reused);
    }
    final status = saved.status;
    final body = saved.body;
    if (status == null || body == null) {
      return _problem(_inUse);
    }
    return (status: status, body: body, replayed: true);
  }

  Future<bool> _claim({
    required UserId user,
    required String key,
    required String fingerprint,
    required DateTime now,
  }) async {
    final result = await _database.execute(
      Sql.named('''
        INSERT INTO idempotency_keys AS saved (user_id, key, fingerprint, created_at)
        VALUES (@user, @key, @fingerprint, @now)
        ON CONFLICT (user_id, key) DO UPDATE SET created_at = @now
          WHERE saved.status IS NULL
            AND saved.fingerprint = @fingerprint
            AND saved.created_at < @abandoned
      '''),
      parameters: {
        'user': user.value,
        'key': key,
        'fingerprint': fingerprint,
        'now': now.toUtc(),
        'abandoned': now.subtract(abandonedAfter).toUtc(),
      },
    );
    return result.affectedRows == 1;
  }

  Future<({String fingerprint, int? status, String? body})?> _saved(UserId user, String key) async {
    final rows = await _database.execute(
      Sql.named('SELECT fingerprint, status, body FROM idempotency_keys WHERE user_id = @user AND key = @key'),
      parameters: {'user': user.value, 'key': key},
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return (fingerprint: row[0]! as String, status: row[1] as int?, body: row[2] as String?);
  }

  Future<void> _save({required UserId user, required String key, required Answer answer}) async {
    await _database.execute(
      Sql.named('UPDATE idempotency_keys SET status = @status, body = @body WHERE user_id = @user AND key = @key'),
      parameters: {'user': user.value, 'key': key, 'status': answer.status, 'body': answer.body},
    );
  }

  Future<void> _forget(UserId user, String key) async {
    await _database.execute(
      Sql.named('DELETE FROM idempotency_keys WHERE user_id = @user AND key = @key'),
      parameters: {'user': user.value, 'key': key},
    );
  }

  Future<void> _forgetOld(DateTime before) async {
    await _database.execute(
      Sql.named('DELETE FROM idempotency_keys WHERE created_at < @before'),
      parameters: {'before': before.toUtc()},
    );
  }

  ReplayedAnswer _problem(ProblemDto problem) =>
      (status: problem.status, body: jsonEncode(problem.toJson()), replayed: false);

  static const _inUse = ProblemDto(
    status: 409,
    code: ErrorCodes.idempotencyKeyInUse,
    title: 'Zahtev sa istim kljucem je jos u obradi',
  );

  static const _reused = ProblemDto(
    status: 422,
    code: ErrorCodes.idempotencyKeyReused,
    title: 'Isti kljuc je vec upotrebljen za drugi zahtev',
  );
}
