import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fake_data/fake_data.dart';
import 'package:path_provider/path_provider.dart';
import 'package:use_cases/use_cases.dart';

import 'data/local/local_database.dart';
import 'data/local_first_ascents.dart';
import 'data/local_first_sessions.dart';

final class AppDependencies {
  AppDependencies({
    required this.clock,
    required this.ascents,
    required this.feed,
    required this.weather,
    required SessionRepository sessions,
    this.database,
    this.outbox,
  }) : logIn = LogIn(sessions: sessions),
        restoreSession = RestoreSession(sessions: sessions),
        logOut = LogOut(sessions: sessions),
        sessionExpirations = sessions.expirations;

  factory AppDependencies.server({
    required Uri baseUri,
    required TokenStore tokens,
    Clock clock = const SystemClock(),
  }) {
    final api = ApiClient(baseUri: baseUri, tokens: tokens);
    final database = LocalDatabase(
      driftDatabase(
        name: 'staze',
        native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      ),
    );
    final remote = HttpAscentRepository(api);
    final ascents = LocalFirstAscents(database: database, remote: remote, sender: remote, clock: clock);
    return AppDependencies(
      clock: clock,
      ascents: ascents,
      feed: ascents,
      weather: HttpWeatherService(api),
      sessions: LocalFirstSessions(HttpSessionRepository(api), database),
      database: database,
      outbox: ascents,
    );
  }

  factory AppDependencies.fake({
    Clock clock = const SystemClock(),
    Duration delay = const Duration(milliseconds: 400),
  }) {
    final ascents = FakeAscentRepository(delay);
    return AppDependencies(
      clock: clock,
      ascents: ascents,
      feed: OnlineAscentFeed(ascents, clock: clock),
      weather: const FakeWeather(),
      sessions: FakeSessions(signedInAs: currentUser),
    );
  }

  final Clock clock;
  final AscentRepository ascents;
  final AscentFeed feed;
  final WeatherService weather;
  final LogIn logIn;
  final RestoreSession restoreSession;
  final LogOut logOut;
  final Stream<void> sessionExpirations;

  final LocalDatabase? database;
  final LocalFirstAscents? outbox;
}

