/// Barometarski visinomer: nadmorska visina iz senzora pritiska.
///
/// Aplikacija ovaj paket ne uvozi direktno nigde osim u jednom adapteru; sve
/// ostalo radi preko porta `Altimeter` u `packages/use_cases`.
library;

export 'src/altimeter_api.g.dart' show ReadingMessage, ReadingStatus;
export 'src/altimeter_platform.dart' show AltimeterPlatform;
export 'src/channel_altimeter.dart' show ChannelAltimeter;
export 'src/unknown_altimeter.dart' show UnknownAltimeter;
