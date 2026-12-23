# tim-06
# Staze

Aplikacija u kojoj planinari prave i predlažu nove planinarske staze, čak i u planini bez signala, drugi planinari ih potvrđuju i ocenjuju, a moderator ih objavljuje u javni katalog.

## Tim

| Ime i prezime | Broj indeksa | GitHub nalog |
| --- | --- | --- |
| Luka Ljubičić | SI 98/2024 | [@nalog](https://github.com/lljubicic9824si) |
| Anđela Stanišić | SI 77/2025 | [@nalog](https://github.com/astanisic7725si)|

## Zahtevi za temu

1. **Uloge.** Sistem koriste planinari i moderator, sa različitim ovlašćenjima: planinar predlaže stazu, potvrđuje tuđe staze i ocenjuje objavljene, a moderator pregleda sve predloge, objavljuje ili odbija stazu i arhivira je.
2. **Stanja.** Staza prolazi kroz više stanja: priprema, predložena, potvrđena, objavljena i arhivirana, a može biti i odbijena.
3. **Pravila.** Staza se potvrđuje tek kad je potvrde dva druga planinara, autor ne može da potvrdi svoju stazu, a svako potvrđuje samo jednom. Objavljena staza se više ne menja, osim opisa, a ocenu daje samo onaj ko je stazu prešao. Potvrde dolaze od drugih korisnika, pa o prelasku u stanje potvrđena konačno odlučuje server.
4. **Rad bez mreže.** Planinar u planini pravi pripremu staze, beleži da je prešao stazu i povlači svoj predlog i bez signala; izmene se šalju kada se veza vrati.
5. **Posao za osoblje.** Moderator radi sa tabelom svih staza i potvrda, filtrira po stanju i težini i rešava predloge koji čekaju odluku, što je posao za veći ekran.
6. **Javni sadržaj.** Katalog objavljenih staza, sa nazivom, planinom, težinom, dužinom i ocenom, zanima i one koji nemaju nalog, pa ima smisla da ga pronađu pretraživači.

## Delovi sistema

| Deo | Korisnici | Tehnologija | Platforme |
| --- | --- | --- | --- |
| Mobilna aplikacija | planinari | Flutter | Android |
| Backoffice | moderator | Flutter | Windows, veb |
| Javni veb | svi posetioci | Jaspr | pregledač |
| Server | ostali delovi sistema | Relic, PostgreSQL | Linux |
| Domenski paket | svi delovi sistema | Dart | sve |

## Rad bez mreze: izabran je telefon

**Bez mreze radi mobilna aplikacija.** Backoffice i javni veb rade uz mrezu, a
backoffice u pregledacu kaze kada veze nema.

*Ciji posao staje bez mreze i koliko dugo.* Planinarov, i to bas tamo gde se
posao radi. Signal nestaje na ulasku u planinu i vraca se u dolini: cetiri do
deset sati, na visedevnim turama i duze. Moderatorov posao ne staje - on sedi za
stolom, na stalnoj vezi; kada mu internet padne, priceka i objavi stazu deset
minuta kasnije, jer predlozi koji ga cekaju stoje u redu danima.

*Sta taj korisnik tada mora da vidi i uradi.* Da vidi stazu koju hoda: polazak,
tacke na putu, visinsku razliku i profil uspona - podatke koji mu trebaju bas
kada signala nema. Da potvrdi tudju stazu koju je upravo presao, dok mu je jos
pred ocima; da svoju pripremu posalje na potvrdu i da je povuce. Zbog toga
tabovi „Staze“, „Potvrde“ i „Moje staze“, detalj staze i pracenje rute citaju
samo lokalnu bazu.

*Koliko uredjaja menja iste podatke.* Jednu stazu menja vise telefona: potvrde
po pravilu dolaze od dva razlicita planinara, a autor u isto vreme moze da je
povuce. Sukobi su zato ocekivani, a ne redak slucaj, i resava ih server.

*Zasto backoffice nije izabran.* Rad bez mreze se placa lokalnom bazom, redom
operacija, pravilima brisanja i sukobima. Ulaze se tamo gde prekid zaista
zaustavlja posao. Moderatorov prekid je cekanje, planinarov je prazan ekran na
1.800 metara. Da je izabran backoffice, menjali bi se samo adapteri i zavisnosti
(`apps/backoffice/lib/dependencies.dart`): port `AscentFeed` i Bloc ostaju isti,
jer telefon i backoffice vec sada stoje iza istog porta, samo sa razlicitim
adapterima.

Sta se cuva na uredjaju, kako red salje izmene i ko pobedjuje u sukobu stoji u
[docs/pravila.md](docs/pravila.md).

## Sopstveni plugin: barometarski visinomer

Staza se u ovoj temi opisuje visinskom razlikom i profilom uspona, a planinar na
terenu ima pitanje koje aplikacija do sada nije umela da odgovori: *da li sam
stvarno na vrhu*. Telefon to moze da izmeri, barometrom. Dugme „Izmeri visinu“
na detalju staze ocita pritisak sa senzora, pretvori ga u nadmorsku visinu i
uporedi je sa visinom vrha iz kataloga.

*Zasto sopstveni plugin.* Flutter nema API za senzor pritiska; Android ga ima u
Kotlinu (`SensorManager`, `TYPE_PRESSURE`).

| Deo | Gde |
| --- | --- |
| Opis veze Darta i Kotlina, na jednom mestu | `plugins/altimeter/pigeons/altimeter_api.dart` |
| Nativni kod (jedini deo koji zna za Android) | `plugins/altimeter/android/src/main/kotlin/rs/raf/rma/altimeter/AltimeterPlugin.kt` |
| Rezervni put za platforme bez nativnog dela | `plugins/altimeter/lib/src/unknown_altimeter.dart` |
| Port (zajednicki paket) | `packages/use_cases/lib/src/ports/altimeter.dart` |
| Odluka sta izmerena visina znaci | `packages/use_cases/lib/src/measure_altitude.dart` |
| Adapter (jedini uvoz plugin-a u aplikaciji) | `apps/mobile/lib/data/device_altimeter.dart` |
| Bloc i poruka korisniku | `packages/blocs/lib/src/altitude/`, `apps/mobile/lib/widgets/altitude_button.dart` |

*Sta korisnik vidi kada mogucnosti nema.* Senzor pritiska ne trazi nijednu
dozvolu, pa nema koraka u kojem korisnik moze da je odbije; zato se ishod
„dozvola odbijena“ u ovoj temi ne pojavljuje. Ono sto se pojavljuje jeste
uredjaj bez barometra, i platforma bez nativnog dela:

| Gde | Poruka |
| --- | --- |
| Android sa barometrom | „Barometar: 2.150 m. Na vrhu ste (Midzor, 2169 m).“ |
| Android bez barometra | „Ovaj telefon nema barometar, pa visina ne moze da se izmeri.“ |
| iOS, desktop, pregledac | „Merenje visine nije dostupno na ovoj platformi.“ |
| senzor ne odgovori za 3 s | „Barometar nije odgovorio. Probajte ponovo, na otvorenom.“ |

Tolerancija „na vrhu ste“ je 40 m, jer se barometarska visina racuna prema
standardnoj atmosferi, a stvarni pritisak se menja sa vremenom
(`packages/use_cases/lib/src/measure_altitude.dart`).

### Zasto sopstveni plugin, a ne gotov paket

Odbaceno: `sensors_plus`, i manji `flutter_barometer` i `barometer2`. Ti paketi
daju tok sirovog pritiska u hPa; `sensors_plus` u svojoj dokumentaciji altimetar
navodi kao *primer upotrebe* tog podatka, ne kao ono sto isporucuje. Ekranu ne
treba pritisak nego odgovor na pitanje „da li sam na vrhu“, pa plugin vraca ishod
(`measured`, `notSupported`, `unavailable`, `unknown`) i nadmorsku visinu u
metrima iz nativnog `SensorManager.getAltitude`, uz prepoznavanje telefona bez
barometra i prekid posle 3 s bez odgovora.

Uz to, stavka trazi sopstveni plugin kao adapter iza porta, pa bi namirivanje
zavisnoscu sa pub.dev-a bilo upravo ono sto se ne racuna. Kada bi se
`sensors_plus` ipak koristio, stajao bi unutar `plugins/altimeter` i ne bi se
video izvan njega: port, use case, bloc i ekran ostali bi nepromenjeni.

## Pokretanje iz cistog klona

```bash
git clone <adresa-repozitorijuma> staze
cd staze
cp .env.example .env          # bez ijedne izmene
docker compose up --build     # baza, migracije i server
```

Dva dela projekta imaju generisan kod: tabele lokalne baze (drift) i veza Darta
i Kotlina u plugin-u (Pigeon). Iz ciste kopije se prave jednom, ovim redom:

```bash
flutter pub get

# 1. veza Darta i Kotlina (plugin mora prvi: mobilna aplikacija ga uvozi)
cd plugins/altimeter
dart run pigeon --input pigeons/altimeter_api.dart
cd ../..

# 2. tabele lokalne baze
cd apps/mobile
dart run build_runner build --delete-conflicting-outputs
cd ../..

dart format .
```

Generisani fajlovi idu u git, pa se komande ponavljaju samo posle izmene
definicija:

| Fajl | Nastaje iz |
| --- | --- |
| `apps/mobile/lib/data/local/local_database.g.dart` | `local_database.dart` (drift) |
| `plugins/altimeter/lib/src/altimeter_api.g.dart` | `pigeons/altimeter_api.dart` |
| `plugins/altimeter/android/.../AltimeterApi.g.kt` | isto |

Server je na `http://localhost:8080`, provera: `curl http://localhost:8080/health`.

Pregled baze u pregledacu, kada zatreba: `docker compose --profile tools up adminer`
pa `http://localhost:8082` (sistem PostgreSQL, server `db`, korisnik i lozinka iz `.env`).

Klijenti:

```bash
flutter run -d emulator-5554 --target apps/mobile/lib/main.dart
flutter run -d windows        --target apps/backoffice/lib/main.dart
flutter run -d chrome --web-port 8081 --target apps/backoffice/lib/main.dart
```

Adresa servera se ne upisuje u kod. Android emulator sam zove `10.0.2.2`, desktop i
veb `localhost`. Za pravi telefon ili drugi racunar:
`--dart-define=SERVER_URL=http://192.168.0.10:8080`, a ta adresa se doda u
`CORS_ORIGINS` u `.env` ako se koristi veb.

## Demo nalozi

Lozinka je za sve naloge ista i stoji u `.env` kao `DEMO_PASSWORD` (`staze-demo`).
U bazi postoji samo Argon2id hes; otvorena lozinka se nigde ne cuva.

| Uloga | Korisnicko ime | Gde se prijavljuje |
| --- | --- | --- |
| moderator | `moderator` | backoffice |
| planinar | `ana` | mobilna aplikacija |
| planinar | `petar` | mobilna aplikacija |
| planinar | `jovana`, `marko`, `dunja`, `vuk`, `milica`, `nikola`, `stefan` | mobilna aplikacija |

Prijava u pogresnu aplikaciju prolazi na serveru, ali je aplikacija odbija i kaze
zasto: backoffice sa „Backoffice je za moderatore", mobilna sa „Ova aplikacija je
za planinare".

## Kako se proverava rad bez mreze

```bash
# 1. sve radi: lampica u aplikaciji kaze „Na mrezi“
docker compose up -d

# 2. prekid veze: avionski rezim na telefonu, ili
docker compose stop server
```

Posle najvise 30 s (tajmer osvezavanja) ili odmah na dugme „Ucitaj ponovo“
lampica postaje crvena: „Van mreze - poslednja veza HH:MM“. Staze ostaju na
ekranu, jer se citaju iz lokalne baze.

- **Izmena bez mreze:** „Potvrdi“ ili „Povuci“ - staza odmah dobija oznaku
  „ceka slanje“, a u traci stoji brojac.
- **Gasenje i pokretanje bez mreze:** aplikacija se otvara prijavljena, sa
  poslednjim podacima, i izmena je i dalje u redu.
- **Povratak veze:** `docker compose start server` - red salje sam, bez klika.
- **Isti kljuc dvaput:** vidi „Poziv mimo aplikacije“ nize.
- **Sukob:** dok je telefon bez mreze, istu stazu promeni drugi korisnik (drugi
  telefon ili `curl`). Kada se veza vrati, server odbija izmenu koja vise nije
  dozvoljena, a aplikacija prikazuje crvenu traku sa razlogom i stanjem sa
  servera.
- **Odjava bez mreze:** pita sta sa neposlatim izmenama i kaze da ostaju na
  telefonu, za korisnika koji ih je napravio.

## Kako se proverava plugin

```bash
cd apps/mobile
flutter run                      # ili: flutter run --dart-define=FAKE_DATA=true
```

Staza → detalj → **Izmeri visinu**, ispod visinskog profila.

- **Emulator ili telefon sa barometrom:** poruka sa izmerenom visinom i
  poredjenjem sa vrhom. U emulatoru se pritisak zadaje u Extended Controls →
  Virtual sensors → Additional sensors → Pressure.
- **Telefon bez barometra:** „Ovaj telefon nema barometar…“ — isti kod, drugi
  ishod iz Kotlina.
- **Platforma bez nativnog dela** (`flutter run -d windows`, `-d chrome`):
  „Merenje visine nije dostupno na ovoj platformi.“ Aplikacija radi dalje, jer
  pubspec plugin-a i te platforme navodi, sa rezervnom Dart klasom.

### Put jedne izmene kroz slojeve

Mala izmena uzivo (na primer novo polje ili nova vrednost ishoda) ide ovim redom:

1. `plugins/altimeter/pigeons/altimeter_api.dart` — izmena definicije
2. `dart run pigeon --input pigeons/altimeter_api.dart` — obe strane iznova
3. `AltimeterPlugin.kt` — nativna strana popuni novo polje
4. `packages/use_cases/lib/src/ports/altimeter.dart` — port, ako ishod dobija novu vrednost
5. `apps/mobile/lib/data/device_altimeter.dart` — adapter prevodi novu vrednost
6. `packages/use_cases/lib/src/measure_altitude.dart` — sta ona znaci
7. `apps/mobile/lib/widgets/altitude_button.dart` — poruka korisniku

Posle koraka 2 analyzer sam trazi novu vrednost u iscrpnim `switch`-evima
(koraci 5 i 6), pa se ne moze zaboraviti.

## Testovi

```bash
cd packages/use_cases && dart test -p vm   # sukob, ista namera, merenje visine
cd plugins/altimeter  && flutter test      # rezervni put plugin-a
cd apps/mobile        && flutter test      # red prezivi gasenje (trazi sqlite3)
```

Poslednjem testu treba sqlite3 na racunaru. Na Windows-u, ako biblioteka
nedostaje: `flutter test --exclude-tags sqlite`.

## Pocetni podaci

Pri prvom podizanju baze upisuje se 8 planina, 11 vrhova, 10 naloga i 13 staza,
od kojih bar jedna u svakom od sest stanja: priprema, ceka potvrde, potvrdjena,
objavljena, odbijena, arhivirana. Isti spisak koriste i klijenti kada rade bez
servera, jer stoji na jednom mestu (`packages/fake_data`).

## Sta se gde nalazi

```
packages/domain         model, stanja i pravila; cist Dart, bez Fluttera
packages/use_cases      akcije nad stazom i portovi (repozitorijum, prijava, vreme)
packages/blocs          blokovi koje dele obe aplikacije
packages/api_contract   adrese, kodovi gresaka i oblik JSON-a; bez domena i bez dart:io
packages/api_mapping    prevod domen <-> ugovor, u oba smera
packages/api_client     repozitorijumi preko HTTP-a, isti za VM i za pregledac
packages/ui             prijava i stanja ekrana, zajednicki za obe aplikacije
packages/ui_text        recenice za korisnika, na jednom mestu
plugins/altimeter       sopstveni plugin: barometar u Kotlinu, port u use_cases
packages/fake_data      podaci i repozitorijum u memoriji
apps/server             Relic i PostgreSQL; idempotency.dart cuva kljuceve
apps/mobile             Flutter, Android; data/local lokalna baza, red operacija
apps/backoffice         Flutter, Windows i veb
```

## Adrese

| Metod | Adresa | Prijava |
| --- | --- | --- |
| GET | `/health` | ne |
| GET | `/api/v1/catalog` | ne |
| GET | `/api/v1/ascents` | nije uslov; bez nje se vide samo objavljene |
| GET | `/api/v1/ascents/{id}` | nije uslov |
| POST | `/api/v1/ascents` | planinar |
| POST | `/api/v1/ascents/{id}/submission` | autor staze |
| POST | `/api/v1/ascents/{id}/confirmation` | planinar koji nije autor |
| POST | `/api/v1/ascents/{id}/publication` | moderator |
| POST | `/api/v1/ascents/{id}/rejection` | moderator |
| POST | `/api/v1/ascents/{id}/archival` | autor ili moderator, zavisno od stanja |
| GET | `/api/v1/peaks/{id}/weather` | ne |
| POST | `/api/v1/sessions` | — |
| GET, DELETE | `/api/v1/sessions/current` | da |

## Poziv mimo aplikacije

```bash
# prijava
TOKEN=$(curl -s -X POST http://localhost:8080/api/v1/sessions \
  -H 'Content-Type: application/json' \
  -d '{"username":"ana","password":"staze-demo"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')

# planinar pokusava da objavi stazu, sto sme samo moderator
curl -i -X POST http://localhost:8080/api/v1/ascents/a-1/publication -H "Authorization: Bearer $TOKEN"
# -> 403 application/problem+json, "code": "not-allowed"
```

Isto pravilo, isti kod greske i ista poruka koju bi korisnik video da je dugme
uopste bilo prikazano u aplikaciji.

### Isti kljuc dvaput

```bash
TOKEN=$(curl -s -X POST http://localhost:8080/api/v1/sessions \
  -H 'Content-Type: application/json' \
  -d '{"username":"petar","password":"staze-demo"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')
K=$(uuidgen)

# prvi poziv: potvrda se izvrsava
curl -si -X POST http://localhost:8080/api/v1/ascents/a-3/confirmation \
  -H "Authorization: Bearer $TOKEN" -H "Idempotency-Key: $K"
# -> 200, staza ima jednu potvrdu vise

# drugi poziv, isti kljuc: isti odgovor iz tabele idempotency_keys
curl -si -X POST http://localhost:8080/api/v1/ascents/a-3/confirmation \
  -H "Authorization: Bearer $TOKEN" -H "Idempotency-Key: $K"
# -> 200 i zaglavlje idempotent-replayed: true; drugi upis se ne desi

# isti kljuc, drugi zahtev
curl -si -X POST http://localhost:8080/api/v1/ascents/a-3/archival \
  -H "Authorization: Bearer $TOKEN" -H "Idempotency-Key: $K"
# -> 422 "code": "idempotency-key-reused"; nista se ne izvrsava
```