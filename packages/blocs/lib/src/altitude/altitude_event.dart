import 'package:domain/domain.dart';

sealed class AltitudeEvent {
  const AltitudeEvent();
}

/// Planinar je pritisnuo „Izmeri visinu“ na stazi ciji je vrh poznat.
final class AltitudeRequested extends AltitudeEvent {
  const AltitudeRequested(this.peak);

  final Peak peak;
}

/// Poruka je prikazana, pa stanje moze nazad na pocetak. Bez ovoga bi se ista
/// poruka pojavila ponovo pri svakom ponovnom crtanju ekrana.
final class AltitudeNoticeShown extends AltitudeEvent {
  const AltitudeNoticeShown();
}
