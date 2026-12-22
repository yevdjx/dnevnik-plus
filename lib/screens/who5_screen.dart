import 'package:flutter/material.dart';

import '../security/encrypted_database.dart';
import '../services/who5_repository.dart';

class Who5Screen extends StatefulWidget {
  const Who5Screen({super.key});

  @override
  State<Who5Screen> createState() => _Who5ScreenState();
}

class _Who5ScreenState extends State<Who5Screen> {
  // Five items in the WHO-5 1998 version (source: WHO, past two weeks).
  static const _items = <String>[
    'Я чувствовал(а) себя бодро и в хорошем настроении.',
    'Я чувствовал(а) себя спокойно и расслабленно.',
    'Я чувствовал(а) себя активным(ой) и энергичным(ой).',
    'Я просыпался(ась) с ощущением свежести и отдыха.',
    'Моя повседневная жизнь была наполнена тем, что мне интересно.',
  ];
  static const _frequencies = <String>[
    'Никогда',
    'Иногда',
    'Менее половины времени',
    'Более половины времени',
    'Большую часть времени',
    'Всё время',
  ];

  final List<int?> _answers = List<int?>.filled(5, null);
  List<Who5Assessment> _history = [];
  bool _saving = false;
  bool _encrypted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final encrypted = await EncryptedDatabase.instance.enabled;
      final history = encrypted ? await Who5Repository.instance.all() : <Who5Assessment>[];
      if (!mounted) return;
      setState(() { _encrypted = encrypted; _history = history; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось получить результаты: $e');
    }
  }

  Future<void> _save() async {
    if (_saving || _answers.contains(null)) return;
    setState(() { _saving = true; _error = null; });
    try {
      await Who5Repository.instance.save(_answers.cast<int>());
      if (!mounted) return;
      setState(() { for (var i = 0; i < _answers.length; i++) { _answers[i] = null; } });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WHO-5 сохранён в зашифрованной базе')),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось сохранить: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _date(DateTime value) {
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Индекс самочувствия WHO-5')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('WHO-5 — последние две недели', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Выбери, как часто каждое утверждение соответствовало твоему самочувствию за последние 14 дней. Оценки: 0 — никогда, 5 — всё время.'),
        const SizedBox(height: 8),
        if (!_encrypted) const Card(child: Padding(
          padding: EdgeInsets.all(12),
          child: Text('Для защиты чувствительных ответов сохранение доступно только после включения SQLCipher в разделе «Безопасность». Существующий недельный опросник остаётся отдельной методикой.'),
        )),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        for (var i = 0; i < _items.length; i++) ...[
          const SizedBox(height: 15),
          Text('${i + 1}. ${_items[i]}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var value = 0; value <= 5; value++)
                ChoiceChip(
                  label: Text('$value'),
                  tooltip: _frequencies[value],
                  selected: _answers[i] == value,
                  onSelected: (_) => setState(() => _answers[i] = value),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        const Text('0 — никогда · 1 — иногда · 2 — менее половины времени · 3 — более половины времени · 4 — большую часть времени · 5 — всё время.'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: !_encrypted || _saving || _answers.contains(null) ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Сохранение…' : 'Сохранить WHO-5'),
        ),
        const SizedBox(height: 12),
        const Text('WHO-5 не является диагнозом. При беспокоящих результатах можно обсудить самочувствие со специалистом.'),
        const Divider(height: 32),
        Text('Предыдущие измерения', style: Theme.of(context).textTheme.titleMedium),
        if (_history.isEmpty) const Text('Пока нет сохранённых результатов.'),
        if (_history.length >= 2)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Изменение относительно предыдущего измерения: ${_history.first.percentScore - _history[1].percentScore > 0 ? '+' : ''}${_history.first.percentScore - _history[1].percentScore} пунктов из 100.'),
          ),
        for (final item in _history.take(10)) Card(
          child: ListTile(
            title: Text('${item.rawScore} из 25  •  ${item.percentScore} из 100'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_date(item.completedAt)),
                const SizedBox(height: 5),
                LinearProgressIndicator(value: item.percentScore / 100),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Источник: WHO-5 (1998), пять утверждений за предыдущие две недели; сумма 0–25, нормированный показатель = сумма × 4. Русскоязычные формулировки для исследовательского применения необходимо согласовать с психологом.'),
      ],
    ),
  );
}
