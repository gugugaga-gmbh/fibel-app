import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/audio/audio_service.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/i18n/daz_word_bridge.dart';
import '../../core/storage/progress_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/mascot_widget.dart';
import '../../core/widgets/syllable_text_widget.dart';

class WordSentenceBuilderScreen extends ConsumerStatefulWidget {
  final LessonUnit unit;

  const WordSentenceBuilderScreen({super.key, required this.unit});

  @override
  ConsumerState<WordSentenceBuilderScreen> createState() =>
      _WordSentenceBuilderScreenState();
}

class _WordSentenceBuilderScreenState
    extends ConsumerState<WordSentenceBuilderScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Timer? _flashTimer;

  int _wordIdx = 0;
  late List<String> _shuffledPool;
  final List<String> _chosenSyllables = [];
  bool _wordSolved = false;

  int _sentenceIdx = 0;
  int? _tappedSentenceWordIdx;

  // Satz-Rätsel (Satzbau + Sinn-Check) state
  late List<String> _shuffledSentenceWords;
  final List<String> _chosenSentenceWords = [];
  bool _sentenceOrderSolved = false;
  late List<String> _emojiChoices;
  bool? _comprehensionCorrect;
  bool _bonusAwarded = false;

  // Blitzlesen (Sichtwörter) state
  int _flashIdx = 0;
  bool _flashVisible = true;
  bool? _flashCorrect;
  bool _flashBonusAwarded = false;
  late List<String> _flashEmojiChoices;

  static const _fallbackDistractorEmojis = [
    '🎈',
    '⚽',
    '🍎',
    '🚂',
    '🌞',
    '🐟',
    '🚀',
    '👑',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    _setupPuzzle();
    _setupSentenceQuiz();
    _setupFlashWord(startTimer: false);
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    if (_tabController.index == 3 && _flashCorrect != true) {
      _triggerFlashCountdown(const Duration(milliseconds: 1800));
    } else {
      _flashTimer?.cancel();
    }
  }

  void _triggerFlashCountdown(Duration duration) {
    _flashTimer?.cancel();
    setState(() => _flashVisible = true);
    _flashTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() => _flashVisible = false);
    });
  }

  void _setupPuzzle() {
    final words = widget.unit.words;
    if (words.isEmpty) {
      _shuffledPool = [];
      return;
    }
    final target = words[_wordIdx];
    _shuffledPool =
        List<String>.from(target.syllables)..shuffle(Random(42 + _wordIdx));
    if (_shuffledPool.join() == target.fullWord &&
        _shuffledPool.length >= 2 &&
        _shuffledPool.toSet().length > 1) {
      final first = _shuffledPool.removeAt(0);
      _shuffledPool.add(first);
    }
    _chosenSyllables.clear();
    _wordSolved = false;
  }

  void _setupSentenceQuiz() {
    final sentences = widget.unit.sentences;
    if (sentences.isEmpty) {
      _shuffledSentenceWords = [];
      _emojiChoices = [];
      return;
    }
    final target = sentences[_sentenceIdx % sentences.length];
    _shuffledSentenceWords =
        target.words.map((w) => w.fullWord).toList()
          ..shuffle(Random(99 + _sentenceIdx));
    _chosenSentenceWords.clear();
    _sentenceOrderSolved = false;
    _comprehensionCorrect = null;
    _emojiChoices = [target.emoji, ...target.distractorEmojis]
      ..shuffle(Random(77 + _sentenceIdx));
  }

  void _setupFlashWord({bool startTimer = true}) {
    _flashTimer?.cancel();
    final words = widget.unit.words;
    if (words.isEmpty) {
      _flashEmojiChoices = [];
      return;
    }
    final target = words[_flashIdx % words.length];
    final otherEmojis = words
        .where((w) => w.emoji.isNotEmpty && w.emoji != target.emoji)
        .map((w) => w.emoji)
        .toList();
    for (final fb in _fallbackDistractorEmojis) {
      if (otherEmojis.length >= 2) break;
      if (fb != target.emoji && !otherEmojis.contains(fb)) {
        otherEmojis.add(fb);
      }
    }
    _flashEmojiChoices = [target.emoji, ...otherEmojis.take(2)]
      ..shuffle(Random(55 + _flashIdx));
    _flashVisible = true;
    _flashCorrect = null;
    if (startTimer) {
      _flashTimer = Timer(const Duration(milliseconds: 1800), () {
        if (!mounted) return;
        setState(() => _flashVisible = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    final progress = ref.watch(progressProvider);
    final targetWord = unit.words.isNotEmpty ? unit.words[_wordIdx] : null;
    final bonusDone = progress.isBonusCompleted('sentence_quiz:${unit.id}');
    final flashDone = progress.isBonusCompleted('flash_reading:${unit.id}');

    return Scaffold(
      appBar: AppBar(
        title: Text('Wörter & Sätze: ${unit.letter}'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            const Tab(
              icon: Icon(Icons.extension_rounded),
              text: 'Silben-Puzzle',
            ),
            const Tab(
              icon: Icon(Icons.menu_book_rounded),
              text: 'Erste Sätze',
            ),
            Tab(
              icon: Icon(
                bonusDone ? Icons.stars_rounded : Icons.quiz_rounded,
                color: bonusDone ? AppColors.starGold : null,
              ),
              text: 'Satz-Rätsel ⭐',
            ),
            Tab(
              icon: Icon(
                flashDone ? Icons.stars_rounded : Icons.bolt_rounded,
                color: flashDone ? AppColors.starGold : null,
              ),
              text: 'Blitzlesen ⚡',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPuzzleTab(unit, targetWord, progress.settings),
          _buildSentencesTab(unit, progress.settings),
          _buildSentenceQuizTab(unit, bonusDone),
          _buildFlashReadingTab(unit, progress.settings),
        ],
      ),
    );
  }

  Widget _buildPuzzleTab(
    LessonUnit unit,
    SyllableWord? targetWord,
    AppSettings settings,
  ) {
    if (targetWord == null) {
      return const Center(child: Text('Keine Wörter vorhanden.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          MascotBanner(
            character: MascotCharacter.fips,
            message: 'Baue das Wort aus den Silben zusammen!',
            onTap: () => ref
                .read(audioServiceProvider)
                .speakWord(targetWord.fullWord),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
              child: Column(
                children: [
                  Text(targetWord.emoji, style: const TextStyle(fontSize: 64)),
                  DazWordBridgeChip(germanWord: targetWord.fullWord),
                  const SizedBox(height: 12),
                  Container(
                    constraints: const BoxConstraints(minHeight: 60),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: _chosenSyllables.isEmpty
                          ? const Text(
                              'Tippe auf die Silben unten...',
                              style: TextStyle(color: Color(0xFF6B7280)),
                            )
                          : SyllableTextWidget(
                              syllables: _chosenSyllables,
                              fontSize: 34,
                              showArcs: settings.showSyllableArcs,
                              showVowelCrowns: settings.showVowelCrowns,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: _shuffledPool.map((syllable) {
              return ElevatedButton(
                onPressed: _wordSolved
                    ? null
                    : () => _onSelectSyllable(unit, targetWord, syllable),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.syllableBlue,
                  side: const BorderSide(
                    color: AppColors.syllableBlue,
                    width: 2,
                  ),
                ),
                child: Text(
                  syllable,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          if (_wordSolved) ...[
            const Text(
              'Richtig gebaut! ⭐',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.successGreen,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _wordIdx = (_wordIdx + 1) % unit.words.length;
                  _setupPuzzle();
                });
              },
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Nächstes Wort'),
            ),
          ] else if (_chosenSyllables.isNotEmpty)
            TextButton.icon(
              onPressed: () => setState(() => _chosenSyllables.clear()),
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Zurücksetzen'),
            ),
        ],
      ),
    );
  }

  Future<void> _onSelectSyllable(
    LessonUnit unit,
    SyllableWord target,
    String syllable,
  ) async {
    await ref.read(audioServiceProvider).speakSyllable(syllable);
    setState(() {
      _chosenSyllables.add(syllable);
    });

    if (_chosenSyllables.length == target.syllables.length) {
      final matches = _chosenSyllables.join() == target.fullWord;
      if (matches) {
        setState(() => _wordSolved = true);
        await ref.read(audioServiceProvider).playSuccessChime();
        await ref
            .read(audioServiceProvider)
            .speakWord('Super! ${target.fullWord}');
        await ref
            .read(progressProvider.notifier)
            .completeModule(unit.id, ModuleType.reading);
      } else {
        await ref.read(audioServiceProvider).playGentleHintChime();
        await ref.read(progressProvider.notifier).recordMistake(unit.id);
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          setState(() => _chosenSyllables.clear());
        });
      }
    }
  }

  Widget _buildSentencesTab(LessonUnit unit, AppSettings settings) {
    if (unit.sentences.isEmpty) {
      return const Center(child: Text('Noch keine Sätze für diese Lektion.'));
    }
    final sentence = unit.sentences[_sentenceIdx % unit.sentences.length];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          MascotBanner(
            character: MascotCharacter.fina,
            message: 'Tippe auf ein Wort, um es dir vorlesen zu lassen!',
            onTap: () =>
                ref.read(audioServiceProvider).speakWord(sentence.text),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(sentence.emoji, style: const TextStyle(fontSize: 54)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    alignment: WrapAlignment.center,
                    children: List.generate(sentence.words.length, (i) {
                      final word = sentence.words[i];
                      return GestureDetector(
                        onTap: () {
                          setState(() => _tappedSentenceWordIdx = i);
                          ref
                              .read(audioServiceProvider)
                              .speakWord(word.fullWord);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _tappedSentenceWordIdx == i
                                ? AppColors.starGold.withValues(alpha: 0.25)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: SyllableTextWidget(
                            syllables: word.syllables,
                            fontSize: 32,
                            showArcs: settings.showSyllableArcs,
                            showVowelCrowns: settings.showVowelCrowns,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () async {
                  await ref
                      .read(audioServiceProvider)
                      .speakWord(sentence.text);
                  await ref
                      .read(progressProvider.notifier)
                      .completeModule(unit.id, ModuleType.reading);
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Ganzen Satz vorlesen'),
              ),
              if (unit.sentences.length > 1)
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _sentenceIdx = (_sentenceIdx + 1) % unit.sentences.length;
                      _tappedSentenceWordIdx = null;
                      _setupSentenceQuiz();
                    });
                  },
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Nächster Satz'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSentenceQuizTab(LessonUnit unit, bool bonusDone) {
    if (unit.sentences.isEmpty) {
      return const Center(child: Text('Noch kein Satz-Rätsel vorhanden.'));
    }
    final sentence = unit.sentences[_sentenceIdx % unit.sentences.length];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          MascotBanner(
            character: MascotCharacter.fips,
            message: !_sentenceOrderSolved
                ? 'Schritt 1: Tippe die Wörter in der richtigen Satz-Reihenfolge an!'
                : 'Schritt 2: Welches Bild passt zum gelesenen Satz?',
            onTap: () =>
                ref.read(audioServiceProvider).speakWord(sentence.text),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 68),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: _chosenSentenceWords.isEmpty
                          ? const Text(
                              'Tippe unten auf das erste Wort des Satzes…',
                              style: TextStyle(color: Color(0xFF6B7280)),
                            )
                          : Text(
                              _chosenSentenceWords.join(' '),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.syllableBlue,
                              ),
                            ),
                    ),
                  ),
                  if (!_sentenceOrderSolved) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: _shuffledSentenceWords.map((wordText) {
                        return ElevatedButton(
                          onPressed: () =>
                              _onSelectSentenceWord(sentence, wordText),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1F2937),
                            side: const BorderSide(
                              color: AppColors.syllableBlue,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            wordText,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_chosenSentenceWords.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _chosenSentenceWords.clear()),
                        icon: const Icon(Icons.undo_rounded),
                        label: const Text('Satz zurücksetzen'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (_sentenceOrderSolved) ...[
            const SizedBox(height: 20),
            const Text(
              'Welches Bild passt zum Satz?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Row(
              children: _emojiChoices.map((emoji) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ElevatedButton(
                      onPressed: () =>
                          _onSelectComprehensionEmoji(unit, sentence, emoji),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        side: const BorderSide(
                          color: AppColors.foxOrange,
                          width: 2.5,
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 44)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (_comprehensionCorrect != null) ...[
            const SizedBox(height: 20),
            Text(
              _comprehensionCorrect!
                  ? (_bonusAwarded
                      ? 'Satz-Rätsel gelöst! +1 Bonus-Stern! 🌟'
                      : 'Richtig verstanden! Super gelesen! ⭐')
                  : 'Lies den Satz noch einmal genau!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _comprehensionCorrect!
                    ? AppColors.successGreen
                    : AppColors.syllableRed,
              ),
            ),
            if (_comprehensionCorrect! && unit.sentences.length > 1) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _sentenceIdx = (_sentenceIdx + 1) % unit.sentences.length;
                    _setupSentenceQuiz();
                  });
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Nächstes Satz-Rätsel'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildFlashReadingTab(LessonUnit unit, AppSettings settings) {
    if (unit.words.isEmpty) {
      return const Center(child: Text('Keine Wörter vorhanden.'));
    }
    final target = unit.words[_flashIdx % unit.words.length];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          MascotBanner(
            character: MascotCharacter.fina,
            message:
                'Blitzlesen: Schau genau hin! Das Wort blitzt kurz auf – welches Bild passt dazu?',
            onTap: () =>
                ref.read(audioServiceProvider).speakWord(target.fullWord),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 84),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: _flashVisible || _flashCorrect == true
                          ? SyllableTextWidget(
                              syllables: target.syllables,
                              fontSize: 40,
                              showArcs: settings.showSyllableArcs,
                              showVowelCrowns: settings.showVowelCrowns,
                            )
                          : const Text(
                              '⚡ Welches Wort hast du gesehen?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4B5563),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _triggerFlashCountdown(
                      const Duration(milliseconds: 1400),
                    ),
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text('Noch einmal kurz aufblitzen'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Tippe auf das passende Bild:',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Row(
            children: _flashEmojiChoices.map((emoji) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ElevatedButton(
                    onPressed: () => _onSelectFlashEmoji(unit, target, emoji),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      side: const BorderSide(
                        color: AppColors.syllableBlue,
                        width: 2.5,
                      ),
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 44)),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_flashCorrect != null) ...[
            const SizedBox(height: 18),
            Text(
              _flashCorrect!
                  ? (_flashBonusAwarded
                      ? 'Blitzschnell erkannt! +1 Bonus-Stern! ⚡🌟'
                      : 'Blitzschnell! Das war „${target.fullWord}“! ⭐')
                  : 'Lass das Wort noch einmal aufblitzen!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _flashCorrect!
                    ? AppColors.successGreen
                    : AppColors.syllableRed,
              ),
            ),
            if (_flashCorrect! && unit.words.length > 1) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _flashIdx = (_flashIdx + 1) % unit.words.length;
                    _setupFlashWord();
                  });
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Nächstes Blitz-Wort'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _onSelectFlashEmoji(
    LessonUnit unit,
    SyllableWord target,
    String chosenEmoji,
  ) async {
    final isRight = chosenEmoji == target.emoji;
    if (isRight) {
      await ref.read(audioServiceProvider).playSuccessChime();
      final newly = await ref
          .read(progressProvider.notifier)
          .awardBonusStar('flash_reading:${unit.id}');
      await ref.read(audioServiceProvider).speakWord('Super! ${target.fullWord}');
      if (mounted) {
        setState(() {
          _flashCorrect = true;
          _flashBonusAwarded = newly;
        });
      }
    } else {
      await ref.read(audioServiceProvider).playGentleHintChime();
      await ref.read(progressProvider.notifier).recordMistake(unit.id);
      if (mounted) {
        setState(() => _flashCorrect = false);
      }
    }
  }

  Future<void> _onSelectSentenceWord(
    SentenceItem sentence,
    String wordText,
  ) async {
    await ref.read(audioServiceProvider).speakWord(wordText);
    setState(() {
      _chosenSentenceWords.add(wordText);
    });

    if (_chosenSentenceWords.length == sentence.words.length) {
      final built = _chosenSentenceWords.join(' ');
      if (built == sentence.text) {
        setState(() => _sentenceOrderSolved = true);
        await ref.read(audioServiceProvider).playSuccessChime();
        await ref.read(audioServiceProvider).speakWord(sentence.text);
      } else {
        await ref.read(audioServiceProvider).playGentleHintChime();
        await ref.read(progressProvider.notifier).recordMistake(widget.unit.id);
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() => _chosenSentenceWords.clear());
        });
      }
    }
  }

  Future<void> _onSelectComprehensionEmoji(
    LessonUnit unit,
    SentenceItem sentence,
    String chosenEmoji,
  ) async {
    final isRight = chosenEmoji == sentence.emoji;
    if (isRight) {
      await ref.read(audioServiceProvider).playSuccessChime();
      final newlyAwarded = await ref
          .read(progressProvider.notifier)
          .awardBonusStar('sentence_quiz:${unit.id}');
      await ref
          .read(progressProvider.notifier)
          .completeModule(unit.id, ModuleType.reading);
      await ref
          .read(audioServiceProvider)
          .speakWord('Klasse! Du hast den Satz verstanden!');
      if (mounted) {
        setState(() {
          _comprehensionCorrect = true;
          _bonusAwarded = newlyAwarded;
        });
      }
    } else {
      await ref.read(audioServiceProvider).playGentleHintChime();
      await ref.read(progressProvider.notifier).recordMistake(unit.id);
      setState(() => _comprehensionCorrect = false);
      await ref.read(audioServiceProvider).speakWord(sentence.text);
    }
  }
}
