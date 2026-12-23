
import 'package:domain/domain.dart';
import 'package:use_cases/use_cases.dart';

/// Sat i minut, po vremenu telefona: korisnik „poslednju vezu“ cita kao sat na
/// zidu, a ne kao UTC iz baze.
String clockTime(DateTime instant) {
  final local = instant.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

/// Ime radnje onako kako ga korisnik vidi na dugmetu koje ju je napravilo.
String changeLabel(AscentChangeKind kind) => switch (kind) {
  AscentChangeKind.submission => 'Posalji na potvrdu',
  AscentChangeKind.confirmation => 'Potvrdi',
  AscentChangeKind.publication => 'Objavi',
  AscentChangeKind.rejection => 'Odbij',
  AscentChangeKind.archival => 'Povuci',
};

String statusLabel(AscentStatus status) => switch (status) {
  Draft() => 'Priprema',
  Proposed() => 'Predlozena',
  Confirmed() => 'Potvrdjena',
  Published() => 'Objavljena',
  Rejected() => 'Odbijena',
  Archived() => 'Arhivirana',
};

String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
  Difficulty.easy => 'Laka',
  Difficulty.moderate => 'Srednja',
  Difficulty.hard => 'Teska',
};

String plural(int count, String one, String few, String many) {
  final lastDigit = count % 10;
  final lastTwo = count % 100;
  if (lastDigit == 1 && lastTwo != 11) return one;
  if (lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14)) return few;
  return many;
}

int confirmationCount(AscentStatus status) => switch (status) {
  Proposed(:final confirmedBy) => confirmedBy.length,
  Confirmed(:final confirmedBy) => confirmedBy.length,
  Draft() || Published() || Rejected() || Archived() => 0,
};

String kilometers(double km) => '${formatNumber(km)} km';

String duration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}

String formatNumber(double value) {
  final rounded = (value * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) return rounded.round().toString();
  return rounded.toStringAsFixed(1).replaceAll('.', ',');
}