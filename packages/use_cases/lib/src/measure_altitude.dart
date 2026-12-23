import 'package:domain/domain.dart';

import 'ports/altimeter.dart';

/// Koliko metara razlike se jos racuna kao „na vrhu“.
///
/// Barometarska visina se racuna iz pritiska prema standardnoj atmosferi, a
/// stvarni pritisak se menja sa vremenom: ista tacka tokom dana ume da pokaze i
/// trideset metara razlike. Zato se „na vrhu ste“ ne odlucuje po tacnom metru.
const summitTolerance = 40.0;

/// Sta je barometar pokazao i kako to stoji prema visini vrha iz kataloga.
final class SummitCheck {
  const SummitCheck({required this.reading, required this.peak, this.difference});

  final AltitudeReading reading;
  final Peak peak;

  /// Izmerena visina minus visina vrha; null kada merenja nema.
  final double? difference;

  bool get measured => reading.status == AltitudeStatus.measured && difference != null;

  bool get atSummit => difference != null && difference!.abs() <= summitTolerance;

  /// Koliko jos ima do vrha, kada planinar nije na njemu.
  double? get metersToGo {
    final value = difference;
    if (value == null || atSummit) return null;
    return -value;
  }
}

/// Merenje visine na stazi.
///
/// Odluka kada se merenje uopste nudi i sta izmerena visina znaci stoji ovde, u
/// cistom Dartu, pa se testira bez telefona. Plugin je samo izvor broja.
final class MeasureAltitude {
  const MeasureAltitude({required this.altimeter});

  final Altimeter altimeter;

  /// Ekran pita pre nego sto nacrta dugme: bez poznatog vrha nema sa cim da se
  /// uporedi, pa merenje nema smisla.
  bool offersFor(Peak? peak) => peak != null;

  Future<SummitCheck> call(Peak peak) async {
    final reading = await altimeter.measure();
    final altitude = reading.altitudeM;
    if (reading.status != AltitudeStatus.measured || altitude == null) {
      return SummitCheck(reading: reading, peak: peak);
    }
    return SummitCheck(reading: reading, peak: peak, difference: altitude - peak.altitudeM);
  }
}
