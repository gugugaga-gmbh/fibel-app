import 'package:flutter/foundation.dart';
import '../curriculum/curriculum_models.dart';
import '../storage/progress_repository.dart';

/// Central release & privacy metadata for the Beta and Store builds.
class AppInfo {
  static const String appName = 'Fips & Fina';
  static const String appFullTitle = 'Fips & Fina – Lesen & Schreiben';
  static const String version = '1.0.0';
  static const int buildNumber = 1;
  static const String releaseChannel = 'Beta 1';

  static String get displayVersion => '$version+$buildNumber ($releaseChannel)';

  static const String privacySummaryDe =
      'Fips & Fina funktioniert zu 100 % offline.\n\n'
      '• Keine Internetverbindung nötig, keine Server-Übertragung.\n'
      '• Keine Werbung, keine In-App-Käufe, keine Analyse- oder Tracking-SDKs.\n'
      '• Keine Konten oder Logins.\n'
      '• Alle Lernstände, Profile und Einstellungen bleiben ausschließlich lokal '
      'auf diesem Gerät gespeichert und können jederzeit im Elternbereich gelöscht '
      'oder als lokale JSON-Datei gesichert werden.\n'
      '• Die Sprachausgabe nutzt die geräteeigene Offline-Sprachsynthese (TTS) '
      'sowie lokal eingebettete Audiosignale.';

  /// Generates a privacy-safe Beta feedback template for parents & teachers.
  /// Intentionally excludes child names, group names, and emoji PINs.
  static String buildOfflineBetaFeedbackReport({
    required String category,
    required String userNote,
    required ChildProgress progress,
    required CurriculumData curriculum,
    required bool? germanTtsAvailable,
  }) {
    final settings = progress.settings;
    final platformName = kIsWeb ? 'web' : defaultTargetPlatform.name;
    final stageProgress = curriculum.stages.map((st) {
      final stats = progress.stageProgress(st, curriculum.units);
      return 'S$st: ${stats.earned}/${stats.max}';
    }).join(' | ');
    final ttsStatus = switch (germanTtsAvailable) {
      true => 'de-DE verfügbar',
      false => 'de-DE NICHT erkannt',
      null => 'nicht geprüft',
    };

    final buf = StringBuffer()
      ..writeln('=== Fips & Fina Beta-Feedback ===')
      ..writeln('Version: $displayVersion')
      ..writeln('Plattform: $platformName')
      ..writeln('Kategorie: $category')
      ..writeln('')
      ..writeln('Rückmeldung:')
      ..writeln(userNote.trim().isEmpty ? '(Hier kurz beschreiben, was aufgefallen ist)' : userNote.trim())
      ..writeln('')
      ..writeln('--- Technische Diagnose (anonym, ohne Kindernamen) ---')
      ..writeln('Profile lokal: ${progress.profiles.length}')
      ..writeln('Lernstand aktives Profil: ${progress.totalStars} Sterne ($stageProgress)')
      ..writeln('Sprachausgabe (de-DE): $ttsStatus')
      ..writeln(
        'Einstellungen: Sprache=${settings.appLanguage.code}, '
        'DaZ=${progress.effectiveBridgeLanguage.code}, '
        'Tempo=${progress.effectiveSettings.speechSpeed.name}, '
        'Ton=${settings.soundEnabled ? "an" : "aus"}, '
        'Silbenbögen=${settings.showSyllableArcs ? "an" : "aus"}, '
        'Königskronen=${settings.showVowelCrowns ? "an" : "aus"}, '
        'Linkshänder=${progress.effectiveSettings.leftHandedMode ? "an" : "aus"}, '
        'Großschrift=${settings.largeTextMode ? "an" : "aus"}, '
        'Kontrast=${settings.highContrastMode ? "an" : "aus"}, '
        'Lernzeit-Limit=${settings.dailyScreenTimeLimitMinutes} Min.',
      );
    return buf.toString();
  }
}
