-- migrate:up

-- Kljuc koji klijent napravi kada izmenu upise u svoj red, pa ga salje uz svaki
-- pokusaj. Server uz kljuc pamti otisak zahteva i odgovor koji je dao, da bi
-- ponovljeno slanje (posle izgubljenog odgovora ili gasenja aplikacije) dobilo
-- isti odgovor umesto drugog efekta.
--
-- Kljuc vazi po korisniku: dva planinara mogu da naprave isti nasumican niz, a
-- operacija jednog ne sme da postane odgovor drugom.
CREATE TABLE idempotency_keys (
  user_id text NOT NULL REFERENCES users (id),
  key text NOT NULL,
  -- Metod, putanja i telo zahteva. Isti kljuc sa drugim otiskom je greska
  -- klijenta, a ne ponovljeno slanje.
  fingerprint text NOT NULL,
  -- Dok su prazni, zahtev je jos u obradi.
  status int,
  body text,
  created_at timestamptz NOT NULL,
  PRIMARY KEY (user_id, key),
  CONSTRAINT idempotency_answer_is_whole CHECK ((status IS NULL) = (body IS NULL))
);

-- Kljucevi se posle 24 h brisu, pa brisanje ide po vremenu.
CREATE INDEX idempotency_keys_by_age ON idempotency_keys (created_at);

-- migrate:down
DROP TABLE idempotency_keys;
