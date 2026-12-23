import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';
import 'package:fake_data/fake_data.dart';
import 'package:use_cases/use_cases.dart';

final class BackofficeDependencies {
  BackofficeDependencies({
    required this.clock,
    required this.ascents,
    required this.feed,
    required this.weather,
    required SessionRepository sessions,
  }) : logIn = LogIn(sessions: sessions),
        restoreSession = RestoreSession(sessions: sessions),
        logOut = LogOut(sessions: sessions),
        sessionExpirations = sessions.expirations;

  factory BackofficeDependencies.server({
    required Uri baseUri,
    required TokenStore tokens,
    Clock clock = const SystemClock(),
  }) {
    final api = ApiClient(baseUri: baseUri, tokens: tokens);
    final ascents = HttpAscentRepository(api);
    return BackofficeDependencies(
      clock: clock,
      ascents: ascents,
      feed: OnlineAscentFeed(ascents, clock: clock),
      weather: HttpWeatherService(api),
      sessions: HttpSessionRepository(api),
    );
  }

  factory BackofficeDependencies.fake({
    Clock clock = const SystemClock(),
    Duration delay = const Duration(milliseconds: 400),
  }) {
    final ascents = FakeAscentRepository(delay);
    return BackofficeDependencies(
      clock: clock,
      ascents: ascents,
      feed: OnlineAscentFeed(ascents, clock: clock),
      weather: const FakeWeather(),
      sessions: FakeSessions(signedInAs: moderator),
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
}