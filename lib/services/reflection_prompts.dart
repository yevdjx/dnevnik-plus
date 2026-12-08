import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Preferences and local, rule-based prompts. Diary text never leaves the device.
class ReflectionPreferences {
  static const _storage = FlutterSecureStorage();
  static const _key = 'reflection_prompts_enabled_v14';

  static Future<bool> isEnabled() async {
    try {
      return (await _storage.read(key: _key)) != 'false';
    } catch (_) {
      return true;
    }
  }

  static Future<void> setEnabled(bool value) =>
      _storage.write(key: _key, value: value.toString());
}

class ReflectionPromptCard extends StatefulWidget {
  const ReflectionPromptCard({super.key, required this.mood, required this.onInsert});

  /// Mood is the existing 0..4 scale in EntryEditor.
  final int mood;
  final ValueChanged<String> onInsert;

  @override
  State<ReflectionPromptCard> createState() => _ReflectionPromptCardState();
}

class _ReflectionPromptCardState extends State<ReflectionPromptCard> {
  int _index = 0;
  bool _dismissed = false;

  static const _questions = <String>[
    'Какое событие сегодня было для тебя самым важным?',
    'Что помогло тебе справиться с этим днём?',
    'Какие мысли возвращались к тебе сегодня?',
    'Что хорошего ты хотела бы запомнить?',
    'Что в сегодняшнем дне тебя порадовало?',
    'Что ты поняла о себе благодаря этому событию?',
    'Напоминает ли это событие что-то из прошлого?',
  ];

  String get _question {
    final moodIndex = widget.mood.clamp(0, 4);
    return _questions[(moodIndex + _index) % _questions.length];
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    return Card(
      color: const Color(0xFFF2E7D9),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.lightbulb_outline, color: Color(0xFF9F7A3D)),
              SizedBox(width: 8),
              Expanded(child: Text('Вопрос для размышления',
                  style: TextStyle(fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 8),
            Text(_question),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: [
              TextButton(
                onPressed: () => setState(() => _dismissed = true),
                child: const Text('Пропустить'),
              ),
              TextButton(
                onPressed: () => setState(() => _index++),
                child: const Text('Другой вопрос'),
              ),
              FilledButton.tonal(
                onPressed: () {
                  widget.onInsert(_question);
                  setState(() => _dismissed = true);
                },
                child: const Text('Ответить в записи'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
