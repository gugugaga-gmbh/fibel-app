# Android Beta-Release-Leitfaden – Fips & Fina

Dieser Leitfaden beschreibt Schritt für Schritt, wie signierte Beta-Builds
(`.apk` und `.aab`) für **Fips & Fina** erstellt und an erste Beta-Tester
(Familien, Erstklässler, Lehrkräfte) verteilt werden.

---

## 1. Upload-Keystore einmalig erstellen

Für Google Play (Interner / Geschlossener Test) sowie signierte Beta-APKs wird
ein Android-Upload-Keystore benötigt. **Den Keystore und Passwörter niemals
in Git committen!**

```bash
keytool -genkey -v \
  -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

Anschließend `android/key.properties.example` nach `android/key.properties`
kopieren und die eigenen Werte eintragen (`android/key.properties` und `*.jks`
stehen bereits in `.gitignore`).

---

## 2. Lokaler Release-Build (APK & Play Store AAB)

Vor jedem Beta-Release prüfen:

```bash
flutter analyze
flutter test
```

Danach die signierten Artefakte bauen:

```bash
# Direkt installierbare Beta-APK (z. B. für Familie / Testgeräte)
flutter build apk --release
# -> build/app/outputs/flutter-apk/app-release.apk

# Google Play App Bundle (für Google Play Interner / Geschlossener Test)
flutter build appbundle --release
# -> build/app/outputs/bundle/release/app-release.aab
```

> **Hinweis:** Bei jedem neuen Upload in die Google Play Console muss die
> Build-Nummer (`+1` → `+2`) in `pubspec.yaml` (`version: 1.0.0+2`) erhöht und
> `AppInfo.buildNumber` in `lib/core/config/app_info.dart` synchron gehalten
> werden.

---

## 3. Automatisches Signing in GitLab CI (optional)

Die Pipeline in `.gitlab-ci.yml` baut auf `main` automatisch sowohl `.apk` als
auch `.aab`. Um CI-Builds direkt mit dem Release-Keystore zu signieren, in den
**GitLab CI/CD-Variablen** (geschützt & maskiert) folgende Variablen hinterlegen:

| Variable | Inhalt |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w 0 android/upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Store-Passwort |
| `ANDROID_KEY_ALIAS` | z. B. `upload` |
| `ANDROID_KEY_PASSWORD` | Key-Passwort |

---

## 4. Google Play Console – Checkliste für Kinder-Apps (Families Policy)

- **Paketname:** `de.gugugaga.fibel_app`
- **App-Name:** `Fips & Fina`
- **Zielgruppe:** Kinder (6–8 Jahre, Grundschule 1. Klasse)
- **Datensicherheit (Data Safety):** „Nein – diese App erhebt oder teilt keine Nutzerdaten“ (100 % offline, `android:allowBackup="false"`, keine SDKs/Tracker).
- **Werbung:** „Nein, meine App enthält keine Werbung.“
- **Elternbereich:** Durch Rechenaufgabe (`ParentalGateDialog`) geschützt; Datenschutzhinweis & Open-Source-Lizenzen (inkl. Andika SIL OFL 1.1) im Elternbereich einsehbar.
- **Test-Track:** Mit **Internem Test** (bis 100 Tester, sofort verfügbar ohne langes Review) starten, danach **Geschlossener Test** (mind. 12 Tester über 14 Tage für neue persönliche Developer-Konten).

---

## 5. Kurz-Anleitung für Beta-Tester

1. **Installation:** Link aus Google Play Interner Test öffnen (oder Beta-APK installieren).
2. **Erststart:** Über die Startkarte „Einrichten“ Name, Tier-Freund und Sprachausgabe testen.
3. **Sprachausgabe-Check:** Falls auf einem älteren Android-Gerät kein Ton kommt, im Elternbereich (Profil-Chip → „Elternbereich“ → Rechenaufgabe) auf **„de-DE prüfen“** tippen und ggf. in den Android-Systemeinstellungen unter *Text-in-Sprache* die deutsche Google-Stimme laden.
4. **Feedback geben:** Im Elternbereich ganz unten auf **„Beta-Feedback erstellen“** tippen – der kopierbare Bericht enthält automatisch App-Version, Plattform und Einstellungen, aber **keine Kindernamen**.
