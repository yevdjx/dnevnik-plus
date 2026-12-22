import 'package:flutter/material.dart';

import '../services/study_v18.dart';
import '../services/study_analytics_v19.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  static const _accent = Color(0xFF9D783B);
  StudyV18? _study;
  bool _loading = true;
  bool _busy = false;
  bool _consent = false;
  bool _under18 = false;
  bool _parentConsent = false;
  String? _error;
  List<int> _answers = List.filled(StudyV18.surveyQuestions.length, 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await StudyV18Store.read();
      if (!mounted) return;
      setState(() { _study = value; _loading = false; _error = null; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Не удалось прочитать данные исследования: $e'; });
    }
  }

  Future<void> _start() async {
    if (!_consent || (_under18 && !_parentConsent)) return;
    setState(() => _busy = true);
    try {
      final value = StudyV18.start(DateTime.now());
      await StudyAnalyticsV19.clear();
      await StudyV18Store.save(value);
      if (!mounted) return;
      setState(() => _study = value);
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_answers.any((x) => x == 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ответь на все четыре вопроса')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = _study!.submitSurvey(_answers, DateTime.now());
      await StudyV18Store.save(updated);
      if (!mounted) return;
      setState(() {
        _study = updated;
        _answers = List.filled(StudyV18.surveyQuestions.length, 0);
      });
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Ошибка: $error')),
  );

  Future<void> _withdraw() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Прекратить участие?'),
        content: const Text('Данные этапов и ответы на исследовательские анкеты будут удалены с этого устройства. Записи дневника сохранятся.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Удалить данные исследования')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await StudyV18Store.delete();
      await StudyAnalyticsV19.clear();
      if (!mounted) return;
      setState(() { _study = null; _consent = false; _parentConsent = false; });
    } catch (e) {
      if (!mounted) return;
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Исследование · 6 дней')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const Text('Лента или арки?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('Два режима по 3 календарных дня (72 часа каждый). Порядок выбирается случайно. После каждого этапа — четыре вопроса об удобстве и восприятии дневника.'),
                  const SizedBox(height: 12),
                  const Card(child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('Приватность: тексты, фотографии и аудио не собираются. Даты этапов и ответы хранятся только на устройстве. Передача исследователям и экспорт данных в этой версии отсутствуют.'),
                  )),
                  const SizedBox(height: 10),
                  if (_study == null) _welcome() else _progress(_study!),
                ],
              ),
  );

  Widget _welcome() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Участие добровольное. Можно отказаться в любой момент без удаления дневника.'),
      CheckboxListTile(
        value: _under18,
        onChanged: _busy ? null : (value) => setState(() => _under18 = value ?? false),
        title: const Text('Мне ещё нет 18 лет'),
        contentPadding: EdgeInsets.zero,
      ),
      if (_under18) ...[
        const Text('Для участия несовершеннолетних требуется отдельное оформленное согласие родителей по процедуре исследования. Эта галочка его не заменяет.'),
        CheckboxListTile(
          value: _parentConsent,
          onChanged: _busy ? null : (value) => setState(() => _parentConsent = value ?? false),
          title: const Text('Согласие родителя оформлено вне приложения'),
          contentPadding: EdgeInsets.zero,
        ),
      ],
      CheckboxListTile(
        value: _consent,
        onChanged: _busy ? null : (value) => setState(() => _consent = value ?? false),
        title: const Text('Я добровольно согласен(на) участвовать'),
        contentPadding: EdgeInsets.zero,
      ),
      FilledButton(
        onPressed: _busy || !_consent || (_under18 && !_parentConsent) ? null : _start,
        style: FilledButton.styleFrom(backgroundColor: _accent),
        child: const Text('Начать исследование'),
      ),
    ],
  );

  Widget _progress(StudyV18 study) {
    final now = DateTime.now();
    final due = study.isSurveyDue(now);
    final remaining = study.remaining(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (study.completed) ...[
          const Text('Исследование завершено!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Оба режима пройдены, ответы сохранены только на устройстве.'),
          const SizedBox(height: 14),
          _results(study),
        ] else ...[
          Text('Этап ${study.stage} из 2 · Режим «${study.modeName}»',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: due ? 1 : (1 - remaining.inSeconds / StudyV18.duration.inSeconds).clamp(0.0, 1.0).toDouble(),
            color: _accent,
            minHeight: 8,
          ),
          const SizedBox(height: 8),
          Text(due ? 'Три дня завершены — заполни анкету.' :
              'День ${study.dayNumber(now)} из 3. До анкеты: ${remaining.inHours} ч ${remaining.inMinutes.remainder(60)} мин.'),
          const SizedBox(height: 12),
          const Text('Во время этапа режим дневника закреплён. Пиши записи как обычно. Переключение на следующий режим произойдёт после анкеты.'),
          if (due) ...[
            const Divider(height: 28),
            _survey(),
          ],
        ],
        const SizedBox(height: 18),
        _analytics(study),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _busy ? null : _withdraw,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Прекратить участие и удалить данные исследования'),
        ),
      ],
    );
  }

  Widget _analytics(StudyV18 study) => FutureBuilder<StudyAnalyticsSnapshot>(
    future: StudyAnalyticsV19.read(forStudy: study),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text('Статистика пока недоступна.');
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final stats = snapshot.data!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Статистика использования',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Считаются только действия во время исследования. '
              'Тексты записей не анализируются. Данные не отправляются.'),
          const SizedBox(height: 10),
          _metricCard('Лента', stats.metricsForMode(study, arcs: false)),
          _metricCard('Арки', stats.metricsForMode(study, arcs: true)),
          const SizedBox(height: 5),
          const Text('Активный день — день с хотя бы одним учтённым действием. '
              'Открытие старой записи — просмотр записи старше 24 часов.'),
          TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            label: const Text('Обновить статистику'),
          ),
        ],
      );
    },
  );

  Widget _metricCard(String mode, StudyStageMetrics metrics) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mode, style: const TextStyle(fontSize: 17,
              fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Создано записей: ${metrics.createdEntries}'),
          Text('Активных дней: ${metrics.activeDays}'),
          Text('Открытий старых записей: ${metrics.oldEntryOpens}'),
          Text('Использовано подсказок: ${metrics.promptUses}'),
          Text('Создано связей арок: ${metrics.arcLinksCreated}'),
        ],
      ),
    ),
  );

  Widget _survey() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Анкета после этапа', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      const Text('Оцени каждое утверждение от 1 (не согласен/на) до 5 (полностью согласен/на). Это пользовательская анкета, не медицинский тест.'),
      for (var i = 0; i < StudyV18.surveyQuestions.length; i++) ...[
        const SizedBox(height: 12),
        Text('${i + 1}. ${StudyV18.surveyQuestions[i]}'),
        Wrap(spacing: 4, children: [
          for (var score = 1; score <= 5; score++)
            ChoiceChip(
              label: Text('$score'),
              selected: _answers[i] == score,
              onSelected: _busy ? null : (_) => setState(() => _answers[i] = score),
            ),
        ]),
      ],
      const SizedBox(height: 14),
      FilledButton(
        onPressed: _busy ? null : _submit,
        style: FilledButton.styleFrom(backgroundColor: _accent),
        child: Text(_study!.stage == 1 ? 'Завершить этап 1 и перейти к этапу 2' : 'Завершить исследование'),
      ),
    ],
  );

  Widget _results(StudyV18 study) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Твои ответы по двум режимам', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (var i = 0; i < StudyV18.surveyQuestions.length; i++) ...[
            Text(StudyV18.surveyQuestions[i]),
            Text('Этап 1 (${study.firstArcMode ? 'Арки' : 'Лента'}): ${study.firstAnswers![i]}/5'),
            Text('Этап 2 (${study.firstArcMode ? 'Лента' : 'Арки'}): ${study.secondAnswers![i]}/5'),
            const SizedBox(height: 8),
          ],
        ],
      ),
    ),
  );
}
