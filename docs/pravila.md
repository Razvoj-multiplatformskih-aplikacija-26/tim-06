# Pravila rada bez mreže

Ovaj dokument je izvor istine za KT3: šta mobilna aplikacija radi bez mreže, kako
red operacija ponavlja slanje, ko pobeđuje kada dva planinara promene istu stazu
i šta korisnik tada vidi. Kôd prati ovaj dokument; gde se razilaze, greška je u
kodu.

## 1. Šta radi bez mreže, a šta namerno ne radi

| Radnja | Bez mreže | Zašto |
| --- | --- | --- |
| Pregled staza (tab „Staze“) | da | čita se lokalna baza, ne server |
| Detalj staze, tačke na putu, visinski profil | da | isti izvor podataka |
| Tab „Potvrde“ i tab „Moje staze“ | da | isti izvor podataka |
| Praćenje rute (stikliranje tacaka) | da | ne dodiruje server |
| **Pošalji na potvrdu** (`submission`) | **da**, kroz red | autor odlučuje o svojoj pripremi |
| **Potvrdi stazu** (`confirmation`) | **da**, kroz red | planinar potvrđuje stazu koju je upravo prešao, na terenu |
| **Povuci** (`archival`) | **da**, kroz red | autor povlači svoj predlog i bez signala |
| Nova staza | ne | identifikator staze dodeljuje server; zapis napravljen bez mreže ne bi imao ime pod kojim bi ga server primio |
| Vremenska prognoza za vrh | ne | podatak koji bez mreže nema smisla: stara prognoza je gora od nikakve |
| Objava i odbijanje (moderator) | ne | backoffice po zadatku radi uz mrežu |
| Prijava | ne | lozinku proverava server. Posle odjave bez mreže niko ne može da se prijavi dok se veza ne vrati |

**Odbačeno:** nova staza bez mreže, sa identifikatorom napravljenim na telefonu.
Dva planinara bi tako mogla da pošalju staze sa istim identifikatorom, a autor
bi staze koje je „sačuvao“ video u listi i pre nego što ih je server ikada
primio. Priprema staze nije hitna na terenu: planinar je pravi uveče, kod kuće,
a bez mreže mu treba ono što radi *na* stazi — potvrda, slanje i povlačenje.

## 2. Šta ostaje na telefonu

U lokalnoj bazi (SQLite preko paketa `drift`, fajl u folderu aplikacije) stoje:

- staze koje prijavljeni planinar sme da vidi, kao JSON ugovora, uz `owner_id`;
- katalog (planine, vrhovi, imena planinara) i **vreme poslednjeg uspešnog
  osvežavanja** — zato je tačno i posle gašenja aplikacije;
- ko je poslednji bio prijavljen, da se aplikacija bez mreže otvori prijavljena;
- red neposlatih izmena.

Ništa se ne preuzima unapred: čuva se ono što je poslednji put viđeno.

| Događaj | Keš (staze, katalog, prijavljeni korisnik) | Red neposlatih izmena |
| --- | --- | --- |
| Odjava, i ona bez mreže | briše se | **ostaje** |
| Prijava je istekla (401) | briše se, pre nego što ekran sazna za istek | **ostaje** |
| Prijavio se drugi korisnik | briše se, pa se upisuju podaci novog | **ostaje**, i ne šalje se u njegovo ime |
| Odgovor servera stigne posle odjave | ne upisuje se | — |
| Server ne odgovara pri pokretanju | ostaje; aplikacija se otvara prijavljena | ostaje |

Red nije keš nego posao koji još nije obavljen, pa se ne briše tiho. Odjava
kaže koliko izmena čeka i čijem korisniku pripadaju.

## 3. Pravilo ponavljanja

Svaka izmena se u **jednoj transakciji** upisuje kao novo stanje staze i kao
operacija u redu, pa nema izmene bez operacije ni operacije bez izmene, ni kada
se aplikacija ugasi usred upisa. Operacija dobija **UUID v4 ključ** u trenutku
upisa u red i šalje ga u zaglavlju `Idempotency-Key` uz **svaki** pokušaj.

Red šalje jednu po jednu operaciju, **najstariju prvu** (`id` kroz
`autoIncrement`), i samo one koje je napravio trenutno prijavljeni korisnik.

| Odgovor na prvu operaciju u redu | Šta red radi |
| --- | --- |
| nema veze, isteklo vreme (10 s), 5xx | ostaje prva u redu; ponovo pri sledećoj prilici |
| 409 `idempotency-key-in-use` | isto: server još obrađuje isti ključ |
| 401 (prijava istekla) | red staje dok se **isti** korisnik ponovo ne prijavi |
| 2xx | izlazi iz reda; odgovor servera se upisuje u lokalnu bazu |
| 2xx uz `Idempotent-Replayed: true` | isto; odgovor opisuje stanje iz prve obrade |
| 409 `invalid-transition`, 422, 403, 404 | **više se ne šalje**; lokalno stanje se vraća na stanje sa servera, a razlog ostaje zapisan |

Kada red šalje, bez ijednog klika korisnika:

- pri pokretanju aplikacije (prvo osvežavanje),
- odmah posle svake izmene,
- posle svakog uspešnog osvežavanja,
- na tajmer od 30 s.

Nema rastućeg čekanja između pokušaja: razmak diktira tajmer osvežavanja. Red
se ne prazni sam od sebe i preživljava gašenje aplikacije, jer je u bazi.

Server pamti ključ i odgovor **24 h**. Zapis koji je ostao bez odgovora duže od
**60 s** smatra se napuštenim (server je pao usred obrade), pa isti ključ sme
ponovo da se zauzme. Posle odgovora 5xx ključ se zaboravlja, da bi ponovni
pokušaj zaista pokušao.

Otisak zahteva (metod, putanja i telo) čuva se uz ključ: isti ključ sa drugim
telom dobija **422 `idempotency-key-reused`** i ništa se ne izvršava.

## 4. Pravilo sukoba

**Važi prva izmena čiji je prelaz još dozvoljen.**

Uređaj ne šalje stanje koje je video. Server pravilo proverava nad svojim
trenutnim stanjem i upisuje uslovno: `UPDATE ascents SET status = … WHERE id = …
AND status = @previous`, u transakciji sa `SELECT … FOR UPDATE`. Ako je status u
međuvremenu promenjen, upis ne prolazi, pravilo se proverava iznova (najviše tri
puta), pa se izmena ili primeni ili odbije.

Zašto baš prva, a ne poslednja: potvrda i povlačenje staze su odluke koje su se
već desile na terenu. Kada bi važila poslednja izmena, povučena staza bi se
vratila u potvrđivanje samo zato što je nečija potvrda kasnije stigla sa
telefona koji je duže bio bez signala.

### Ista namera nije sukob

Kada izmena koja stigne druga traži baš ono stanje koje na serveru već stoji,
njena namera je ispunjena: server to prijavljuje kao **uspeh** i vraća stanje
koje je prvi upisao (`sameIntent` u `packages/domain`). Bez tog pravila drugi
planinar bi dobio odbijanje za izmenu koja se već desila.

| Prva izmena | Druga izmena | Ishod druge |
| --- | --- | --- |
| objava | objava | ista namera: uspeh, vredi odluka prvog moderatora |
| odbijanje | odbijanje | ista namera: uspeh, vredi razlog prvog |
| povlačenje | povlačenje | ista namera: uspeh |
| slanje na potvrdu | slanje na potvrdu | ista namera: staza je već predložena |
| potvrda (prvi glas) | potvrda drugog planinara | **nije** ista namera: nov glas, oba se broje |
| potvrda istog planinara | potvrda istog planinara | ista namera: glas već stoji, uspeh |
| potvrda koja je dovela do „potvrđena“ | zakasnela potvrda trećeg planinara | ista namera: staza je potvrđena, uspeh bez novog glasa |
| objava | odbijanje | **sukob**: odbijena |
| odbijanje | objava | **sukob**: odbijena |
| povlačenje | potvrda | **sukob**: odbijena |
| povlačenje | slanje na potvrdu | **sukob**: odbijena |

Potvrdu istog planinara dvaput sprečava i baza: `ascent_confirmations` ima
složeni primarni ključ `(ascent_id, user_id)`, pa ni dva zahteva koja stignu u
istom trenutku ne mogu da se izbroje kao dve potvrde.

**Odbačeno:** „poslednja izmena važi“. Tada bi povlačenje staze o kome autor već
zna tiho nestalo zato što je nečija potvrda duže čekala u redu, a potvrđena
staza bi se vratila u potvrđivanje. Odbačeno je i „korisnik bira“: spajanje dve
odluke ima smisla za dokument koji čovek uređuje, a ne za stazu koja u svakom
trenutku ima tačno jedno stanje.

Serverski testovi za sukob i istu nameru: `packages/use_cases/test/change_status_test.dart`
(`dart test -p vm`, bez Docker-a).

## 5. Odbijena operacija

Kada server odbije izmenu:

1. operacija **izlazi iz reda** i više se ne šalje;
2. staza se preuzima sa servera i upisuje u lokalnu bazu, pa oba uređaja
   prikazuju isto stanje;
3. razlog se upisuje u red (kolona `problem`, kao `ProblemDto`), pa obaveštenje
   **preživljava gašenje aplikacije** i čeka i korisnika koji u tom trenutku nije
   bio na tom ekranu;
4. traka na vrhu ekrana kaže koja izmena nije prošla, kada je napravljena i
   zašto, i nestaje tek kada korisnik klikne **U redu**.

## 6. Čije vreme važi

Važi **vreme servera**.

U ovoj temi nijedno pravilo ne zavisi od trenutka u kome je radnja napravljena:
staza se potvrđuje sa dva glasa, a prelazi su određeni stanjem, ne satom. Nema
roka kakav ima rezervacija stola. Zato se vreme sa uređaja ne koristi za
odlučivanje — time bi se samo otvorio put da pomeren sat na telefonu promeni
ishod, bez ijedne koristi.

Uređaj ipak beleži svoje vreme (`recordedAt` u redu) i prikazuje ga korisniku uz
oznaku „čeka slanje“ i uz obaveštenje o odbijanju („zabeleženo u 14:03“), da bi
znao kada je radnju napravio.

**Odbačeno:** vreme radnje sa uređaja kao osnov za odlučivanje (kao u primeru sa
vežbi, gde dolazak gosta mora da se sudi po trenutku u kom je termin još trajao).
Kod nas nijedno pravilo nema rok, pa bi to donelo samo nove načine da se pogreši:
planinar sa pomerenim satom, potvrda „iz budućnosti“ i granice (skew, najstarije
dozvoljeno vreme) koje bi trebalo održavati bez ijedne koristi za temu.

## 7. Poruke korisniku

| Situacija | Šta korisnik vidi |
| --- | --- |
| Osvežavanje ne uspe | traka: „Van mreže · poslednja veza 13:13“, podaci ostaju na ekranu |
| Izmena sačuvana bez mreže | oznaka „čeka slanje“ na toj stazi i brojač u traci |
| Radnja odbijena pravilom (npr. svoja staza) | poruka na dnu ekrana, iz `packages/ui_text` |
| Nova staza bez mreže | poruka „Nema veze sa serverom.“ — radnja nije sačuvana |
| Server odbio izmenu iz reda | crvena traka sa razlogom i dugmetom „U redu“ |
| Ništa nije učitano, a servera nema | ekran sa porukom i dugmetom „Pokušaj ponovo“ |

Nijedan ekran ne ostaje u učitavanju bez kraja: HTTP klijent čeka najviše 10 s,
pa javlja „nema veze“.
