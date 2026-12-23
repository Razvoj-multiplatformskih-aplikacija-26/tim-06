import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:use_cases/use_cases.dart';

/// Odluka o tome sta izmerena visina znaci stoji u cistom Dartu, pa se testira
/// bez telefona, emulatora i senzora: port se zameni laznim.
void main() {
  const peak = Peak(PeakId('p-1'), 'Midzor', MountainId('m-1'), 2169, GeoPoint(43.38, 22.66));

  test('izmerena visina u granici tolerancije znaci da je planinar na vrhu', () async {
    final measure = MeasureAltitude(altimeter: _Altimeter(_measured(2150)));

    final check = await measure(peak);

    expect(check.measured, isTrue);
    expect(check.atSummit, isTrue);
    expect(check.metersToGo, isNull);
  });

  test('visina ispod vrha kaze koliko jos ima', () async {
    final measure = MeasureAltitude(altimeter: _Altimeter(_measured(1400)));

    final check = await measure(peak);

    expect(check.atSummit, isFalse);
    expect(check.metersToGo, closeTo(769, 0.001));
  });

  test('telefon bez barometra ne daje visinu, ali ni gresku', () async {
    final measure = MeasureAltitude(
      altimeter: _Altimeter(const AltitudeReading(status: AltitudeStatus.notSupported)),
    );

    final check = await measure(peak);

    expect(check.measured, isFalse);
    expect(check.atSummit, isFalse);
    expect(check.reading.status, AltitudeStatus.notSupported);
  });

  test('platforma bez nativnog dela javlja nepoznato', () async {
    final measure = MeasureAltitude(
      altimeter: _Altimeter(const AltitudeReading(status: AltitudeStatus.unknown)),
    );

    expect((await measure(peak)).reading.status, AltitudeStatus.unknown);
  });

  test('bez poznatog vrha merenje se i ne nudi', () {
    final measure = MeasureAltitude(altimeter: _Altimeter(_measured(2150)));

    expect(measure.offersFor(null), isFalse);
    expect(measure.offersFor(peak), isTrue);
  });
}

AltitudeReading _measured(double altitudeM) =>
    AltitudeReading(status: AltitudeStatus.measured, altitudeM: altitudeM, pressureHpa: 780);

final class _Altimeter implements Altimeter {
  const _Altimeter(this._reading);

  final AltitudeReading _reading;

  @override
  Future<AltitudeReading> measure() async => _reading;
}
