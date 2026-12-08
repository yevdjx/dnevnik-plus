import 'package:flutter/material.dart';

import '../database/diary_database.dart';
import '../services/motif_suggestions.dart';

class MotifSuggestionsScreen extends StatefulWidget {
  const MotifSuggestionsScreen({super.key});

  @override
  State<MotifSuggestionsScreen> createState() => _MotifSuggestionsScreenState();
}

class _MotifSuggestionsScreenState extends State<MotifSuggestionsScreen> {
  static const _accent = Color(0xFF9D783B);
  static const _paper = Color(0xFFF9F4ED);

  final Set<String> _dismissed = {};
  List<MotifSuggestion> _suggestions = [];
  bool _loading = true;
  String? _error;
  String? _saving;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = DiaryDatabase.instance;
      final entries = await db.getEntries();
      final motifs = await db.getMotifs();
      final suggestions = MotifSuggestionService.analyze(
        entries,
        existingMotifs: motifs.map((m) => m.name),
      );
      if (!mounted) return;
      setState(() {
        _suggestions = suggestions
            .where((s) => !_dismissed.contains(s.word))
            .toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _add(MotifSuggestion suggestion) async {
    final name = suggestion.word[0].toUpperCase() + suggestion.word.substring(1);
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Создать мотив?'),
        content: Text('Добавить мотив «$name»? Он не будет автоматически '
            'привязан к прошлым записям. Связать их можно в редакторе записи.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _saving = suggestion.word);
    try {
      await DiaryDatabase.instance.createMotif(name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Мотив «$name» создан')),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось создать мотив: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Предложения мотивов'),
          actions: [
            IconButton(
              tooltip: 'Повторить анализ',
              onPressed: _loading || _saving != null ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Не удалось найти мотивы: $_error'),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      const Text(
                        'Повторяющиеся темы',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Приложение ищет слова, которые встречаются минимум '
                        'в двух разных доступных записях. Всё происходит '
                        'на устройстве, без интернета. Решение всегда за тобой.',
                      ),
                      const SizedBox(height: 14),
                      if (_suggestions.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'Пока нет новых предложений. Попробуй добавить '
                              'ещё несколько записей о повторяющихся темах.',
                            ),
                          ),
                        ),
                      for (final suggestion in _suggestions)
                        Card(
                          color: _paper,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  suggestion.word,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text('Встречается в ${suggestion.entryCount} записях'),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _saving != null
                                          ? null
                                          : () => _add(suggestion),
                                      icon: const Icon(Icons.add, size: 18),
                                      label: const Text('Добавить мотив'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _accent,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _saving != null
                                          ? null
                                          : () => setState(() {
                                                _dismissed.add(suggestion.word);
                                                _suggestions.removeWhere(
                                                  (s) => s.word == suggestion.word,
                                                );
                                              }),
                                      child: const Text('Пропустить'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
      );
}
