import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'src/altimeter_platform.dart';
import 'src/unknown_altimeter.dart';

/// Pregledac nema senzor pritiska, ali plugin i tu mora da se prijavi: bez
/// registracije bi poziv iz Darta zavrsio izuzetkom, umesto porukom korisniku.
class AltimeterWeb {
  static void registerWith(Registrar registrar) {
    AltimeterPlatform.instance = const UnknownAltimeter();
  }
}
