# Fips & Fina – Fibel-App

Flutter-Lern-App (Android & iOS) für Erstklässler zum Lesen- und
Schreibenlernen nach dem **Silben- und Anlautprinzip** – 100 % offline, ohne
Login, ohne Werbung.

> Die App orientiert sich am pädagogischen Ansatz silbenbasierter
> Erstlese-Lehrgänge (z. B. „Flex und Flora“), verwendet aber ausschließlich
> eigene Figuren, Wörter und Inhalte.

## Funktionen

| Modul | Inhalt |
| --- | --- |
| 1. Laute hören | Interaktive Anlauttabelle (42 Laute, Filter nach Silbenkönigen 👑, Mitlauten & Mehrgraphemen), „Laut-Zug“ und **„Reim-Detektiv“** (10 Reimwörter & Minimalpaare) |
| 2. Nachspuren & Schreiben | 3-stufiges Schreiben im Dreilinien-Haus (Groß, Klein & Frei schreiben, inkl. Linkshänder-Modus) sowie **Anlaut-Werkstatt** (Freies Schreiben, Wort-Rätsel & akustisches **Hör-Diktat 🎧**) |
| 3. Silben schwingen | Zweifarbige Silben (Blau/Rot) mit Silbenbögen, Silbenteppich, „Silben klatschen“ und **„Silbenkönige 👑“**-Training |
| 4. Wörter, Sätze & Geschichten | Silben-Puzzle, erste Sätze, „Satz-Rätsel“, „Blitzlesen“ sowie **Lesepass & Stufen-Geschichten** (Stufen 1–5) |
| 5. Belohnung & Urkunden | Einstellbares Tagesziel & Lern-Serie 🔥, geführte **„Abenteuer-Runde 🧭“**, **28 sprechende Sticker** und **Lese-Urkunden 🏆** für jede gemeisterte Stufe (1–5) |

- **39 Lektionen in 5 Stufen:** Sanfte Stufen-Empfehlung (oder optional strikte 70-%-Regel) für alle Buchstaben A–Z, Umlaute (`Ä, Ö, Ü`), Mehrgrapheme (`Ei, Au, Sch, Eu, Ch, St, Sp, Qu`) sowie **Stufe 5 „Lese-Profis“** (`Ie, Pf, Ng, Ck, Tz, ß`) für den Übergang in Klasse 2
- **Geführte Tages-Mission & Spaced Repetition 🌱🌿🌳:** „Fips & Finas Abenteuer-Runde“ kombiniert in 3 Stationen (Hören, Silben, Lesen) fällige Wiederholungen nach dem Leitner-Schatzkisten-Prinzip (1 / 3 / 7 Tage) mit neuen Lerninhalten
- **Sanfte „Schlafenszeit-Pause“ 🌙:** Optionales tägliches Lernzeit-Limit (10 / 15 / 20 / 30 Min., standardmäßig aus) mit liebevoller Ruhe-Szene von Fips & Fina und rechenaufgabengeschützter `+5 Min.`-Freigabe für Eltern
- **Mehrsprachigkeit & DaZ-Wort-Brücke 🌍:** 6 Sprachen (`de`, `en`, `tr`, `uk`, `ar`, `es`) für Elternbereich & Lernberichte sowie optionale **DaZ-Wort-Brücke** (Offline-Übersetzung & Vorlesen von Anker- und Übungswörtern in der Herkunftssprache bei lautgetreuer deutscher Phonetik)
- **Mehrkind- & Klassen-Profil-Management:** 16 Tier-Avatare, Lieblingsfarben, Gruppen-/Klassen-Filter, individuelle Kind-Einstellungen (Linkshänder-Modus, Vorlesetempo, DaZ-Sprache), optionaler kindgerechter **2-Emoji-Schlüssel 🔑** sowie Einzel-Profil-Export & Merge-Import
- **Schulschrift & Barrierefreiheit:** Andika (lokal eingebunden, kindgerechte `a`/`g`-Formen), optional vergrößerte Leseschrift (+15 %) und erhöhter Kontrast-Modus
- **Sprachausgabe & Offline-Audio:** lautgetreue deutsche Phonetik-Abbildung, Offline-WAV-Chimes, Feier-Fanfare & sanftes Schlafenszeit-Glockenspiel (Geschwindigkeit anpassbar)
- **Eltern- & Lehrkräftebereich:** geschützt durch eine Rechenaufgabe; Geschwister-/Klassen-Vergleich (S1–S5), Spaced-Repetition-Schatzkiste, 7-Tage-Aktivitätsverlauf, Kompetenz-Diagnostik & Förderempfehlung, kopierbarer **mehrsprachiger Lernbericht & Lese-Pass**, Offline-JSON-Backup sowie Stufen-Freischaltung

## Schnellstart

Voraussetzungen: Flutter SDK (stable, Dart ≥ 3.14), Android Studio bzw. Xcode.

```bash
git clone https://github.com/gugugaga-gmbh/fibel-app.git
cd fibel-app
flutter pub get
flutter run            # auf angeschlossenem Gerät / Emulator
```

## Tests

```bash
flutter analyze                                   # statische Analyse
flutter test                                      # Unit- & Widget-Tests
flutter test integration_test -d <device-id>      # E2E (Gerät/Emulator nötig)
```

## CI/CD (GitLab CI)

Die Pipeline in [`.gitlab-ci.yml`](.gitlab-ci.yml) läuft in vier Stages:

1. **analyze** – `flutter analyze`
2. **test** – `flutter test --coverage` (Coverage als Artefakt)
3. **e2e** – Headless-Android-Emulator (API 34) + `integration_test`
   (auf `main` und in Merge Requests; benötigt einen Runner mit KVM)
4. **build** – Release-APK & Google Play App Bundle (`.aab`) als Artefakte (nur `main`, optional mit CI-Keystore signiert)

## Beta-Distribution (Android)

Anleitung für Upload-Keystore, signierte `.apk`/`.aab`-Builds und Google Play
Internen/Geschlossenen Test siehe
[`docs/BETA_RELEASE_GUIDE.md`](docs/BETA_RELEASE_GUIDE.md).

## Inhalte erweitern

Alle Lerninhalte liegen in
[`assets/data/curriculum_de.json`](assets/data/curriculum_de.json) – neue
Wörter, Sätze oder Buchstaben werden dort ergänzt, ohne Dart-Code zu ändern.
Format und Regeln (Schreibpfade, Silbentrennung, Reihenfolge) sind in
[`AGENTS.md`](AGENTS.md) beschrieben.

## Projektstruktur

```
assets/            Curriculum (JSON) und Schriftarten
lib/core/          Audio, Curriculum, Speicherung, Theme, gemeinsame Widgets
lib/features/      Die fünf Lernmodule + Startbildschirm
test/              Unit- und Widget-Tests
integration_test/  End-to-End-Tests
```

## Datenschutz

Die App erhebt und überträgt keine Daten. Der Lernfortschritt wird nur lokal
auf dem Gerät gespeichert.

## Lizenzen

- Schriftart **Andika** (© SIL International): SIL Open Font License 1.1 –
  siehe [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt)
