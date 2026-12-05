# AGENTS.md – Leitfaden für Entwickler & KI-Agenten

Dieses Dokument beschreibt Architektur, Konventionen und verbindliche Regeln für
die **Fips & Fina – Fibel-App** (Flutter, Android & iOS). **Alle KI-Agenten, die
in diesem Repository arbeiten, müssen diese Regeln einhalten.**

## 1. Grundsätze

- **Erst klären, dann bauen:** Bei unklaren Anforderungen (z. B. pädagogische
  Reihenfolge, neue Module, Store-Themen) vor der Umsetzung Rückfragen stellen.
- **Quellcode ist die einzige Wahrheit:** Den aktuellen Stand immer aus den
  Dateien ableiten, nicht aus früheren Gesprächen oder Annahmen.
- **Zielgruppe Erstklässler (6–7 Jahre):** Große Touch-Flächen (min. 48 dp,
  besser 56 dp+), kurze Texte, Audio-Unterstützung für jede Anweisung, kein
  Frust durch zu strenge Bewertung.

## 2. Datenschutz & Kinderschutz (nicht verhandelbar)

- **100 % offline:** Keine Netzwerkaufrufe zur Laufzeit. Keine Analytics, keine
  Werbung, keine Crash-Reporter, keine Accounts/Logins.
- **Keine Pakete, die zur Laufzeit Daten nachladen.** `google_fonts` darf nicht
  verwendet werden (lädt Schriften aus dem Netz) – Schriften liegen lokal in
  `assets/fonts/`.
- **Elternbereich:** Alles, was Daten löscht oder Einstellungen ändert, muss
  hinter dem `ParentalGateDialog` (Rechenaufgabe) liegen.
- Fortschritt wird ausschließlich lokal über `shared_preferences` gespeichert
  (`ProgressRepository`, Schlüssel `fibel_child_progress_v5` mit automatischer
  Migration von `v4`, `v3`, `v2` und `v1`). Bei Schemaänderungen den Schlüssel versionieren
  und migrieren.

## 3. Marken- & Urheberrecht

- „Flex und Flora“ ist eine Marke des Westermann/Diesterweg-Verlags. Es wird nur
  das **pädagogische Prinzip** übernommen. **Keine** Namen, Figuren,
  Illustrationen, Texte oder Wortlisten aus den Original-Heften verwenden.
- Maskottchen sind die eigenen Figuren **Fips (Fuchs)** und **Fina (Eule)**
  (`lib/core/widgets/mascot_widget.dart`).
- Schriftart **Andika** steht unter der SIL Open Font License 1.1. Der
  Lizenztext liegt in `assets/fonts/OFL.txt`, wird mit der App gebündelt und in
  `main.dart` über `LicenseRegistry` registriert – nicht entfernen.

## 4. Architektur

```
lib/
├── main.dart                     # ProviderScope + GoRouter (inkl. State-Restoration-Fallback) + BedtimePauseWrapper
├── core/
│   ├── audio/                    # AudioService (just_audio + flutter_tts, de-DE-Diagnose, DaZ-Brückensprachen, Offline-Chimes & Fanfare)
│   ├── config/                   # AppInfo (Version, Offline-Datenschutztext & anonymes Beta-Feedback)
│   ├── curriculum/               # Modelle + Laden von curriculum_de.json
│   ├── i18n/                     # AppLocalizations (de/en/tr/uk/ar/es) & DazWordBridge (Offline-Wörterbuch + DazWordBridgeChip)
│   ├── storage/                  # ProgressRepository / ProgressNotifier (Schema v5, Mehrkind-Profile, Spaced Repetition, Lernzeit-Limit, Onboarding)
│   ├── theme/                    # AppColors, AppTheme (Andika + High-Contrast-Option)
│   └── widgets/                  # SyllableTextWidget, MascotBanner, ParentalGateDialog, StageCertificateDialog, BedtimePauseWrapper
└── features/
    ├── home/                     # Lernwelt mit Buchstaben-Karten, Erststart-Setup (FirstRunSetupDialog), Abenteuer-Runde, Tagesziel, Tour & ProfileSelectorSheet
    ├── mission/                  # Geführte 3-Stationen-Tages-Mission („Abenteuer-Runde“) mit Spaced Repetition (Leitner-Boxen 1–3)
    ├── parents/                  # Eltern- & Lehrkräfte-Dashboard (Profile, DaZ, Schatzkiste, TTS-Check, Lernzeit-Pause, Backup, Beta-Feedback & Lizenzen)
    ├── phonics/                  # Modul 1: Anlauttabelle, Laut-Zug & Reim-Detektiv (Minimalpaare)
    ├── writing/                  # Modul 2: Nachspuren (Groß/Klein/Frei, animiertes „Vormachen“, Rückgängig, Links-/Rechtshänder) & Anlaut-Werkstatt (inkl. Hör-Diktat)
    ├── syllables/                # Modul 3: Silbenbögen, Silbenteppich, Silben-Klatschen & Silbenkönige
    ├── reading/                  # Modul 4: Silben-Puzzle, erste Sätze, Satz-Rätsel, Blitzlesen & Stufen-Geschichten
    └── rewards/                  # Modul 5: Sticker-Album, Kategorien & Lese-Urkunden (Stufen 1–5)
```

- **State Management:** `flutter_riverpod` (2.x, `StateNotifierProvider`,
  `FutureProvider`).
- **Navigation:** `go_router`. Lektionen werden als `extra` (`LessonUnit`) an
  die Modul-Routen `/unit/:id/{phonics|tracing|syllables|reading}` übergeben
  (mit sicherem ID-Fallback über `curriculumProvider` bei State-Restoration);
  Stufen-Geschichten liegen unter `/stories`, die geführte Tages-Mission unter `/mission`.
- **Imports:** In Flutter ≥ 3.47 ist `package:flutter/material.dart` veraltet.
  Immer `package:material_ui/material_ui.dart` verwenden.

## 5. Curriculum (`assets/data/curriculum_de.json`)

- **Neue Inhalte immer hier pflegen, nicht im Dart-Code.**
- Lektionen (`units`) werden nach `order` sortiert und in 5 Stufen (`stage: 1..5`)
  gegliedert. Die Reihenfolge folgt dem Silbenprinzip: zuerst Dauerlaute und
  Vokale (`M, A, O, I, L, S, E …`), bis hin zu Stufe 5 („Lese-Profis“: `Ie, Pf, Ng, Ck, Tz, ß`).
- **Schreibpfade** (`upperStrokes`/`lowerStrokes`): normierte Koordinaten
  `[x, y]` im Bereich `0.0–1.0`. Das Dreilinien-Haus liegt bei
  `y = 0.12` (Dach), `0.35` (Mittellinie), `0.65` (Grundlinie), `0.90` (Keller).
  Großbuchstaben: `0.12–0.65`; Kleinbuchstaben ohne Ober-/Unterlänge:
  `0.35–0.65`; Unterlängen (g, j, p, q) reichen bis `~0.90`.
- **Silben** (`syllables`): Silbentrennung nach deutscher Rechtschreibung. Die
  Verkettung aller Silben eines Wortes **muss exakt `fullWord` ergeben** (das
  Silben-Puzzle prüft `join() == fullWord`).
- **Silbenfärbung:** Ungerade Silben Blau (`AppColors.syllableBlue`), gerade
  Rot (`AppColors.syllableRed`) – nicht ändern.
- **Laut-Quiz** (`soundQuiz.position`): nur `start`, `middle` oder `end`.
- Nach Änderungen die Zählungen in `test/curriculum_and_stroke_test.dart`
  anpassen (aktuell 39 Lektionen in 5 Stufen, 42 Anlaute, 28 Sticker,
  5 Stufen-Geschichten, 10 Reim-/Minimalpaar-Aufgaben).

## 6. Tests

| Ebene | Ort | Befehl |
| --- | --- | --- |
| Unit | `test/curriculum_and_stroke_test.dart` | `flutter test` |
| Widget | `test/widget_test.dart` | `flutter test` |
| E2E | `integration_test/app_e2e_test.dart` | `flutter test integration_test -d <device>` |

- Vor jedem Commit: `flutter analyze` (0 Issues) und `flutter test` müssen grün
  sein.
- **Asset-Laden in Tests:** `rootBundle` lädt echte I/O. Nach `pumpWidget` immer
  `await tester.runAsync(() => Future.delayed(...))` vor `pumpAndSettle()`.
- **Endlos-Animationen:** Der Nachspur-Bildschirm hat eine pulsierende
  Animation (`repeat`). Dort **kein** `pumpAndSettle()`, sondern
  `pump(Duration)` verwenden – sonst Timeout.
- E2E-Tests brauchen ein echtes Gerät oder einen Emulator (läuft nicht auf
  `linux`/`chrome`, da nur Android/iOS als Plattformen angelegt sind).

## 7. CI/CD (ausschließlich GitLab CI)

- Pipeline: `.gitlab-ci.yml` mit den Stages `analyze → test → e2e → build`.
- **Keine GitHub-Actions-Workflows anlegen** (`.github/workflows/` wurde bewusst
  entfernt).
- Image: `ghcr.io/cirruslabs/flutter:stable`.
- Der Job `e2e_android_emulator` startet einen Headless-Emulator
  (`android-34`, x86_64). **Er benötigt einen Runner mit KVM-Unterstützung**
  (`/dev/kvm`); auf Standard-Shared-Runnern ohne KVM schlägt er fehl oder ist
  extrem langsam.

## 8. Bekannte offene Punkte

- `AudioService` prüft zuerst lokale Phonem-Aufnahmen unter
  `assets/audio/phonemes/<slug>.{mp3,wav}` via `just_audio` und nutzt als
  Fallback eine lautgetreue Phonetik-Abbildung für `flutter_tts`. Studio-Aufnahmen
  können jederzeit unter `assets/audio/phonemes/` abgelegt werden.
- Kein iOS-Build-Job in der Pipeline (benötigt macOS-Runner).
