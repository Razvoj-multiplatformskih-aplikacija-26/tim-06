import 'altimeter_api.g.dart';
import 'altimeter_platform.dart';

/// Poziv ide kanalom do nativne strane. Generisani `AltimeterApi` je jedini
/// deo Darta koji zna da kanal uopste postoji.
final class ChannelAltimeter implements AltimeterPlatform {
  ChannelAltimeter({AltimeterApi? api}) : _api = api ?? AltimeterApi();

  final AltimeterApi _api;

  @override
  Future<ReadingMessage> measure() => _api.measure();
}
