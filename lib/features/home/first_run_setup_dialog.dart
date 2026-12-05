import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/audio/audio_service.dart';
import '../../core/i18n/app_localizations.dart';
import '../../core/storage/progress_repository.dart';
import '../../core/theme/app_theme.dart';

/// Friendly 2-step first-run onboarding dialog for parents & first-graders.
/// Configures the child's name, animal avatar, favorite color, optional DaZ
/// bridge language, and lets them test offline audio right away.
class FirstRunSetupDialog extends ConsumerStatefulWidget {
  const FirstRunSetupDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const FirstRunSetupDialog(),
    );
  }

  @override
  ConsumerState<FirstRunSetupDialog> createState() =>
      _FirstRunSetupDialogState();
}

class _FirstRunSetupDialogState extends ConsumerState<FirstRunSetupDialog> {
  static const _avatars = [
    '🦊',
    '🦉',
    '🦁',
    '🐼',
    '🦄',
    '🐸',
    '🐯',
    '🐰',
    '🐬',
    '🦋',
    '🦖',
    '🐧',
  ];

  static const _colors = [
    ('#1E88E5', 'Blau'),
    ('#E53935', 'Rot'),
    ('#00897B', 'Türkis'),
    ('#FB8C00', 'Orange'),
    ('#7E57C2', 'Lila'),
    ('#43A047', 'Grün'),
  ];

  late final TextEditingController _nameController;
  int _step = 0;
  String _avatar = '🦊';
  String _colorHex = '#1E88E5';
  BridgeLanguage _bridge = BridgeLanguage.none;

  @override
  void initState() {
    super.initState();
    final progress = ref.read(progressProvider);
    final initialName =
        progress.childName == 'Lese-Entdecker' ? '' : progress.childName;
    _nameController = TextEditingController(text: initialName);
    _avatar = progress.avatarEmoji;
    _colorHex = progress.themeColorHex;
    _bridge = progress.effectiveBridgeLanguage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final enteredName = _nameController.text.trim();
    await ref.read(progressProvider.notifier).completeOnboarding(
          childName: enteredName.isEmpty ? 'Lese-Entdecker' : enteredName,
          avatarEmoji: _avatar,
          themeColorHex: _colorHex,
          bridgeLanguage: _bridge,
        );
    final greetingName = enteredName.isEmpty ? 'Lese-Entdecker' : enteredName;
    await ref.read(audioServiceProvider).playSuccessChime();
    await ref.read(audioServiceProvider).speakWord(
          'Hallo $greetingName! Schön, dass du da bist. Los geht es!',
        );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Text('🦊🦉', style: TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _step == 0
                  ? 'Willkommen bei Fips & Fina!'
                  : 'Ton-Check & Sprache',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: _step == 0 ? _buildProfileStep() : _buildAudioAndBridgeStep(),
      ),
      actions: [
        if (_step == 0)
          TextButton(
            onPressed: () async {
              await ref.read(progressProvider.notifier).completeOnboarding();
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Später'),
          )
        else
          TextButton(
            onPressed: () => setState(() => _step = 0),
            child: const Text('Zurück'),
          ),
        ElevatedButton(
          onPressed: () {
            if (_step == 0) {
              setState(() => _step = 1);
            } else {
              _finish();
            }
          },
          child: Text(_step == 0 ? 'Weiter' : 'Los geht’s! 🎉'),
        ),
      ],
    );
  }

  Widget _buildProfileStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Wer lernt heute lesen und schreiben? Du kannst später im Elternbereich jederzeit weitere Kinder-Profile anlegen.',
          style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Vorname oder Spitzname',
            hintText: 'z. B. Mia oder Noah',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Wähle deinen Tier-Freund:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _avatars.map((emoji) {
            return ChoiceChip(
              label: Text(emoji, style: const TextStyle(fontSize: 22)),
              selected: _avatar == emoji,
              onSelected: (_) => setState(() => _avatar = emoji),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text(
          'Lieblingsfarbe:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _colors.map((pair) {
            return ChoiceChip(
              label: Text(pair.$2),
              selected: _colorHex == pair.$1,
              onSelected: (_) => setState(() => _colorHex = pair.$1),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAudioAndBridgeStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.owlTeal.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.owlTeal.withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_rounded, color: AppColors.owlTeal),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '100 % offline & sicher: Alle Daten bleiben nur auf diesem Gerät. Keine Werbung, keine Konten, Elternbereich per Rechenaufgabe geschützt.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Sprachausgabe kurz testen:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final audio = ref.read(audioServiceProvider);
            await audio.playSuccessChime();
            await audio.speakWord('Hallo! Ich bin Fips. Mmm wie Maus!');
          },
          icon: const Icon(Icons.volume_up_rounded),
          label: const Text('Ton & Stimme testen 🔊'),
        ),
        const SizedBox(height: 14),
        const Text(
          'Optional: DaZ-Wort-Brücke (Herkunftssprache):',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        const Text(
          'Zeigt zu deutschen Übungswörtern eine Übersetzung & Vorlesehilfe an.',
          style: TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: BridgeLanguage.values.map((lang) {
            return ChoiceChip(
              label: Text('${lang.flagEmoji} ${lang.nativeName}'),
              selected: _bridge == lang,
              onSelected: (_) => setState(() => _bridge = lang),
            );
          }).toList(),
        ),
      ],
    );
  }
}
