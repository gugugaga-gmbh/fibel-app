import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/config/app_info.dart';
import 'core/curriculum/curriculum_models.dart';
import 'core/curriculum/curriculum_repository.dart';
import 'core/storage/progress_repository.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/bedtime_pause_overlay.dart';
import 'features/home/home_screen.dart';
import 'features/mission/daily_mission_screen.dart';
import 'features/parents/parent_dashboard_screen.dart';
import 'features/phonics/anlaut_table_screen.dart';
import 'features/reading/stage_story_screen.dart';
import 'features/reading/word_sentence_builder_screen.dart';
import 'features/rewards/sticker_album_screen.dart';
import 'features/syllables/syllable_practice_screen.dart';
import 'features/writing/anlaut_keyboard_screen.dart';
import 'features/writing/letter_tracing_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Andika'], ofl);
  });
  runApp(const ProviderScope(child: FibelApp()));
}

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/mission',
      builder: (context, state) => const DailyMissionScreen(),
    ),
    GoRoute(
      path: '/anlaut',
      builder: (context, state) => const AnlautTableScreen(),
    ),
    GoRoute(
      path: '/werkstatt',
      builder: (context, state) => const AnlautKeyboardScreen(),
    ),
    GoRoute(
      path: '/stories',
      builder: (context, state) {
        final initialStage = state.extra as int?;
        return StageStoryScreen(initialStage: initialStage);
      },
    ),
    GoRoute(
      path: '/stickers',
      builder: (context, state) => const StickerAlbumScreen(),
    ),
    GoRoute(
      path: '/parents',
      builder: (context, state) => const ParentDashboardScreen(),
    ),
    GoRoute(
      path: '/unit/:id/phonics',
      builder: (context, state) {
        final unit = state.extra as LessonUnit?;
        if (unit != null) return AnlautTableScreen(unit: unit);
        return _UnitRouteLoader(
          unitId: state.pathParameters['id'],
          builder: (resolved) => AnlautTableScreen(unit: resolved),
        );
      },
    ),
    GoRoute(
      path: '/unit/:id/tracing',
      builder: (context, state) {
        final unit = state.extra as LessonUnit?;
        if (unit != null) return LetterTracingScreen(unit: unit);
        return _UnitRouteLoader(
          unitId: state.pathParameters['id'],
          builder: (resolved) => LetterTracingScreen(unit: resolved),
        );
      },
    ),
    GoRoute(
      path: '/unit/:id/syllables',
      builder: (context, state) {
        final unit = state.extra as LessonUnit?;
        if (unit != null) return SyllablePracticeScreen(unit: unit);
        return _UnitRouteLoader(
          unitId: state.pathParameters['id'],
          builder: (resolved) => SyllablePracticeScreen(unit: resolved),
        );
      },
    ),
    GoRoute(
      path: '/unit/:id/reading',
      builder: (context, state) {
        final unit = state.extra as LessonUnit?;
        if (unit != null) return WordSentenceBuilderScreen(unit: unit);
        return _UnitRouteLoader(
          unitId: state.pathParameters['id'],
          builder: (resolved) => WordSentenceBuilderScreen(unit: resolved),
        );
      },
    ),
  ],
);

/// Safely resolves a [LessonUnit] from [curriculumProvider] when `state.extra`
/// is missing (for example after OS state restoration on Android/iOS).
class _UnitRouteLoader extends ConsumerWidget {
  final String? unitId;
  final Widget Function(LessonUnit unit) builder;

  const _UnitRouteLoader({
    required this.unitId,
    required this.builder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curriculumAsync = ref.watch(curriculumProvider);
    return curriculumAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const HomeScreen(),
      data: (curriculum) {
        final match =
            curriculum.units.where((u) => u.id == unitId).firstOrNull;
        if (match == null) return const HomeScreen();
        return builder(match);
      },
    );
  }
}

class FibelApp extends ConsumerWidget {
  const FibelApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(progressProvider).settings;

    return MaterialApp.router(
      title: AppInfo.appFullTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(highContrast: settings.highContrastMode),
      routerConfig: _router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(settings.textScaleFactor),
          ),
          child: BedtimePauseWrapper(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
