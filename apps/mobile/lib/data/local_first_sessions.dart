import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:api_mapping/api_mapping.dart';
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

import 'local/local_database.dart';

final class LocalFirstSessions implements SessionRepository {
  const LocalFirstSessions(this._remote, this._database);

  final SessionRepository _remote;
  final LocalDatabase _database;

  @override
  Future<User?> logIn({required String username, required String password}) async {
    final user = await _remote.logIn(username: username, password: password);
    if (user == null) return null;
    await _switchTo(user);
    return user;
  }

  @override
  Future<User?> current() async {
    try {
      final user = await _remote.current();
      if (user == null) {
        await _forget();
        return null;
      }
      await _switchTo(user);
      return user;
    } on RepositoryException catch (error) {
      if (error.failure == RepositoryFailure.unreachable || error.failure == RepositoryFailure.serverError) {
        return _remembered();
      }
      rethrow;
    }
  }

  @override
  Future<void> logOut() async {
    try {
      await _remote.logOut();
    } finally {
      await _forget();
    }
  }

  @override
  Stream<void> get expirations => _remote.expirations.asyncMap((_) => _forget());

  Future<void> _switchTo(User user) async {
    final remembered = await _database.select(_database.signedInUsers).getSingleOrNull();
    if (remembered != null && remembered.id != user.id.value) {
      await _database.clearCache();
    }
    await _database
        .into(_database.signedInUsers)
        .insertOnConflictUpdate(
      SignedInUsersCompanion.insert(id: user.id.value, contract: jsonEncode(user.toDto().toJson())),
    );
  }

  Future<User?> _remembered() async {
    final row = await _database.select(_database.signedInUsers).getSingleOrNull();
    if (row == null) return null;
    return UserDto.fromJson(jsonObject(jsonDecode(row.contract))).toDomain();
  }

  Future<void> _forget() => _database.clearCache();
}