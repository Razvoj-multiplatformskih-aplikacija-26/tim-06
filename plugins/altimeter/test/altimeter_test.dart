import 'package:altimeter/altimeter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('platforma bez nativnog dela odgovara „nepoznato“ umesto da pukne', () async {
    const altimeter = UnknownAltimeter();

    final reading = await altimeter.measure();

    expect(reading.status, ReadingStatus.unknown);
    expect(reading.altitudeM, isNull);
  });

  test('registerWith zamenjuje podrazumevani kanal', () async {
    UnknownAltimeter.registerWith();

    expect(AltimeterPlatform.instance, isA<UnknownAltimeter>());

    // Ostali testovi u ovom paketu polaze od podrazumevanog kanala.
    AltimeterPlatform.instance = ChannelAltimeter();
  });
}
