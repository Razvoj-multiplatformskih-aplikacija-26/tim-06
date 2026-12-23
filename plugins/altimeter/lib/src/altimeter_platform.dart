import 'altimeter_api.g.dart';
import 'channel_altimeter.dart';

/// Sta plugin nudi aplikaciji, bez reci o Androidu.
///
/// Podrazumevano ide kanal ka Kotlinu. Platforme koje u pubspec-u imaju
/// `dartPluginClass` pri pokretanju pozovu `registerWith()`, koji ovu
/// vrednost zameni klasom koja odmah odgovara „unknown“.
abstract interface class AltimeterPlatform {
  static AltimeterPlatform? _instance;

  static AltimeterPlatform get instance => _instance ??= ChannelAltimeter();

  static set instance(AltimeterPlatform value) => _instance = value;

  Future<ReadingMessage> measure();
}
