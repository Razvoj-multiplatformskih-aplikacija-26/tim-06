import 'altimeter_api.g.dart';
import 'altimeter_platform.dart';

/// Rezervni put za platforme bez nativnog dela.
///
/// Flutter za platformu sa `dartPluginClass` pri pokretanju pozove
/// `registerWith()`, pa poziv iz aplikacije ne zavrsi izuzetkom nego dobije
/// odgovor „nepoznato“, a korisnik tacnu poruku.
final class UnknownAltimeter implements AltimeterPlatform {
  const UnknownAltimeter();

  static void registerWith() {
    AltimeterPlatform.instance = const UnknownAltimeter();
  }

  @override
  Future<ReadingMessage> measure() async => ReadingMessage(status: ReadingStatus.unknown);
}
