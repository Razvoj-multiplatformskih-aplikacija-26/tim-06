/// Ishod merenja visine, onako kako ga aplikacija vidi.
///
/// Port ne zna ni za Android ni za senzor: zna samo da merenje moze da uspe,
/// da uredjaj tu mogucnost nema, da senzor nije odgovorio, ili da platforma
/// nema nativni deo. Plugin je adapter koji svoje ishode prevodi u ove.
enum AltitudeStatus {
  measured,

  /// Uredjaj nema barometar.
  notSupported,

  /// Barometar postoji, ali nije javio vrednost.
  unavailable,

  /// Platforma bez nativnog dela (desktop, pregledac, iOS).
  unknown,
}

final class AltitudeReading {
  const AltitudeReading({required this.status, this.altitudeM, this.pressureHpa});

  final AltitudeStatus status;
  final double? altitudeM;
  final double? pressureHpa;
}

/// Vrata ka mogucnosti uredjaja. Implementacija je u aplikaciji
/// (`apps/mobile/lib/data/device_altimeter.dart`), a ona jedina uvozi plugin.
abstract interface class Altimeter {
  Future<AltitudeReading> measure();
}
