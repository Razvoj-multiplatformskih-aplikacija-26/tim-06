import 'package:pigeon/pigeon.dart';

// Jedno mesto na kojem je opisana veza Darta i Kotlina.
//
// Rucni kanal trazi isto ime kanala i iste tipove na obe strane, a one se
// razilaze cim neko promeni jednu. Pigeon iz ove definicije generise obe
// strane, pa se ne mogu razici: posle svake izmene ovog fajla pokrece se
//
//   cd plugins/altimeter && dart run pigeon --input pigeons/altimeter_api.dart
//
// Generisani fajlovi (lib/src/altimeter_api.g.dart i
// android/.../AltimeterApi.g.kt) idu u git.

/// Ishod jednog merenja.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/altimeter_api.g.dart',
    kotlinOut: 'android/src/main/kotlin/rs/raf/rma/altimeter/AltimeterApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'rs.raf.rma.altimeter'),
    dartPackageName: 'altimeter',
  ),
)
enum ReadingStatus {
  /// Senzor je dao pritisak i visina je izracunata.
  measured,

  /// Uredjaj nema barometar, ili sistem ne daje pristup senzoru.
  notSupported,

  /// Senzor postoji, ali nije javio vrednost na vreme.
  unavailable,

  /// Platforma nema nativni deo plugin-a (desktop, pregledac, iOS).
  unknown,
}

/// Jedno merenje, onako kako ga nativna strana vraca.
class ReadingMessage {
  ReadingMessage({required this.status, this.altitudeM, this.pressureHpa});

  ReadingStatus status;

  /// Nadmorska visina u metrima, racunata iz pritiska.
  double? altitudeM;

  /// Izmeren pritisak u hPa, da se na ekranu vidi odakle visina dolazi.
  double? pressureHpa;
}

@HostApi()
abstract class AltimeterApi {
  /// Jedno merenje. Senzor odgovara tek kada se javi, pa je poziv asinhron:
  /// Dart ne blokira, a nativna strana javlja ishod kada ga ima.
  @async
  ReadingMessage measure();
}
