import 'package:altimeter/altimeter.dart';
import 'package:use_cases/use_cases.dart';

/// Jedino mesto u aplikaciji koje uvozi plugin.
///
/// Prevodi ishode plugin-a u ishode porta, pa `use_cases` ne zna za plugin, a
/// plugin ne zna za staze. Zbog toga se plugin moze zameniti, a ekran i pravila
/// ostaju isti.
final class DeviceAltimeter implements Altimeter {
  const DeviceAltimeter({AltimeterPlatform? plugin}) : _plugin = plugin;

  /// Test predaje svoju implementaciju; aplikacija koristi onu koju je Flutter
  /// registrovao za ovu platformu.
  final AltimeterPlatform? _plugin;

  @override
  Future<AltitudeReading> measure() async {
    final reading = await (_plugin ?? AltimeterPlatform.instance).measure();
    return AltitudeReading(
      status: switch (reading.status) {
        ReadingStatus.measured => AltitudeStatus.measured,
        ReadingStatus.notSupported => AltitudeStatus.notSupported,
        ReadingStatus.unavailable => AltitudeStatus.unavailable,
        ReadingStatus.unknown => AltitudeStatus.unknown,
      },
      altitudeM: reading.altitudeM,
      pressureHpa: reading.pressureHpa,
    );
  }
}
