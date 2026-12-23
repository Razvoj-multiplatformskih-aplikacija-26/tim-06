import 'package:use_cases/use_cases.dart';

/// Stanja merenja visine.
///
/// Namerno bez `Equatable`: dva merenja sa istim ishodom su dva dogadjaja, pa
/// ekran na svako treba da odgovori porukom. Da su stanja jednaka po vrednosti,
/// drugo merenje ne bi stiglo do slusaoca.
sealed class AltitudeState {
  const AltitudeState();
}

final class AltitudeIdle extends AltitudeState {
  const AltitudeIdle();
}

final class AltitudeMeasuring extends AltitudeState {
  const AltitudeMeasuring();
}

final class AltitudeFinished extends AltitudeState {
  const AltitudeFinished(this.check);

  final SummitCheck check;
}

/// Poziv nije ni stigao do nativne strane (kanal bez prijemnika) ili je nativni
/// deo prijavio gresku.
final class AltitudeFailed extends AltitudeState {
  const AltitudeFailed(this.cause);

  final Object cause;
}
