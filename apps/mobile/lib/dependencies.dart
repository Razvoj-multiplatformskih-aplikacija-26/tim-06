import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fake_data/fake_data.dart';
import 'package:path_provider/path_provider.dart';
import 'package:use_cases/use_cases.dart';

import 'data/device_altimeter.dart';
import 'data/local/local_database.dart';
import 'data/local_first_ascents.dart';
import 'data/local_first_sessions.dart';

/// jedino mesto u mobilnoj aplikaciji koje zna da li podaci dolaze sa servera ili
/// iz liste u memoriji, ekrani i blokovi iznad ovoga ne znaju ni jedno ni drugo
final class AppDependencies {
  AppDependencies({
    required this.clock,
    required this.ascents,
    required this.feed,
    required this.weather,
    required SessionRepository sessions,
    required Altimeter altimeter,
    this.database,
    this.outbox,
  }) : measureAltitude = MeasureAltitude(altimeter: altimeter),
        logIn = LogIn(sessions: sessions),
        restoreSession = RestoreSession(sessions: sessions),
        logOut = LogOut(sessions: sessions),
        sessionExpirations = sessions.expirations;

  /// Telefon radi iznad lokalne baze: ekran cita nju, a server je puni.
  factory AppDependencies.server({
    required Uri baseUri,
    required TokenStore tokens,
    Clock clock = const SystemClock(),
  }) {
    final api = ApiClient(baseUri: baseUri, tokens: tokens);
    final database = LocalDatabase(
      driftDatabase(
        name: 'staze',
        // Baza aplikacije ide u folder koji korisnik ne vidi, a ne medju
        // dokumente.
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
      altimeter: const DeviceAltimeter(),
      database: database,
      outbox: ascents,
    );
  }

  /// rad bez servera, za ekrane i za demonstraciju kada baza nije podignuta
  factory AppDependencies.fake({
    Clock clock = const SystemClock(),
    Duration delay = const Duration(milliseconds: 400),
    Altimeter? altimeter,
  }) {
    final ascents = FakeAscentRepository(delay);
    return AppDependencies(
      clock: clock,
      ascents: ascents,
      feed: OnlineAscentFeed(ascents, clock: clock),
      weather: const FakeWeather(),
      sessions: FakeSessions(signedInAs: currentUser),
      // I u laznom rezimu stoji pravi plugin, pa demonstracija bez servera
      // koristi stvarni senzor telefona. Test predaje svoj.
      altimeter: altimeter ?? const DeviceAltimeter(),
    );
  }

  final Clock clock;
  final AscentRepository ascents;
  final AscentFeed feed;
  final WeatherService weather;

  /// Mogucnost uredjaja iza porta: merenje visine barometrom.
  final MeasureAltitude measureAltitude;
  final LogIn logIn;
  final RestoreSession restoreSession;
  final LogOut logOut;
  final Stream<void> sessionExpirations;

  /// Postoji samo kada aplikacija radi nad lokalnom bazom. Odjava je pita
  /// koliko izmena jos ceka slanje.
  final LocalDatabase? database;
  final LocalFirstAscents? outbox;
}
