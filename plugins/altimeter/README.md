# altimeter

Barometarski visinomer za aplikaciju Staze: nadmorska visina iz senzora
pritiska, kroz nativni kod.

| Deo | Gde |
| --- | --- |
| Opis veze Darta i Kotlina (jedno mesto) | `pigeons/altimeter_api.dart` |
| Nativni kod | `android/src/main/kotlin/rs/raf/rma/altimeter/AltimeterPlugin.kt` |
| Dart strana plugin-a | `lib/altimeter.dart`, `lib/src/` |
| Rezervni put za platforme bez nativnog dela | `lib/src/unknown_altimeter.dart`, `lib/altimeter_web.dart` |

Posle svake izmene `pigeons/altimeter_api.dart`:

```bash
cd plugins/altimeter
dart run pigeon --input pigeons/altimeter_api.dart
cd ../.. && dart format .
```

Generisani fajlovi (`lib/src/altimeter_api.g.dart`,
`android/.../AltimeterApi.g.kt`) idu u git.

## Platforme

| Platforma | Sta plugin ima | Sta korisnik vidi |
| --- | --- | --- |
| Android 5+ sa barometrom | Kotlin klasu na kanalu | izmerenu visinu i pritisak |
| Android bez barometra | istu Kotlin klasu | „Ovaj telefon nema barometar…“ |
| iOS, macOS, Windows, Linux | Dart klasu `UnknownAltimeter` | „Merenje visine nije dostupno…“ |
| pregledac | Dart klasu `AltimeterWeb` | isto |

Senzor pritiska ne trazi nijednu dozvolu, pa nema koraka u kojem korisnik moze
da je odbije. Zbog toga `AndroidManifest.xml` plugin-a trazi barometar sa
`required="false"`: telefon bez njega i dalje moze da instalira aplikaciju.

## Ako Gradle prijavi gresku

Android deo je pisan po Flutter-ovom sablonu za plugin. Ako verzija Gradle-a ili
AGP-a ne odgovara, kostur se moze napraviti iznova, pa se preko njega vrate
fajlovi ovog paketa:

```bash
flutter create --template=plugin --platforms=android -a kotlin \
  --org rs.raf.rma --project-name altimeter plugins/altimeter
```

Komanda prepisuje `pubspec.yaml`, `lib/altimeter.dart` i
`android/src/main/kotlin/rs/raf/rma/altimeter/AltimeterPlugin.kt`, pa ta tri
fajla treba vratiti iz ovog paketa; `lib/src/`, `pigeons/` i ostalo ostaju.
