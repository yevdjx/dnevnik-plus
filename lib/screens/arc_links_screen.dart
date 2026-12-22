import 'package:flutter/material.dart';
import '../services/study_analytics_v19.dart';

import '../database/diary_database.dart';
import '../models/diary_models.dart';

/// Управление смысловыми связями между арками. Не изменяет привязки записей.
class ArcLinksScreen extends StatefulWidget {
  const ArcLinksScreen({super.key});

  @override
  State<ArcLinksScreen> createState() => _ArcLinksScreenState();
}

class _ArcLinksScreenState extends State<ArcLinksScreen> {
  static const _accent = Color(0xFF9D783B);
  List<DiaryArc> _arcs = [];
  List<ArcLink> _links = [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final db = DiaryDatabase.instance;
      final arcs = await db.getArcs();
      final links = await db.getArcLinks();
      if (!mounted) return;
      setState(() {
        _arcs = arcs;
        _links = links;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notify('Не удалось загрузить связи: $error');
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addLink() async {
    if (_arcs.length < 2 || _busy) return;
    int? first;
    int? second;
    final pair = await showDialog<List<int>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, change) => AlertDialog(
          title: const Text('Связать две арки'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Первая арка'),
                initialValue: first,
                isExpanded: true,
                items: _arcs.map((a) => DropdownMenuItem(
                  value: a.id, child: Text(a.name),
                )).toList(),
                onChanged: (id) => change(() {
                  first = id;
                  if (second == id) second = null;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Вторая арка'),
                initialValue: second,
                isExpanded: true,
                items: _arcs.where((a) => a.id != first).map((a) => DropdownMenuItem(
                  value: a.id, child: Text(a.name),
                )).toList(),
                onChanged: (id) => change(() => second = id),
              ),
              const SizedBox(height: 12),
              const Text('Связь двусторонняя. Записи не перемещаются и не дублируются.'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
            FilledButton(
              onPressed: first == null || second == null || first == second
                  ? null
                  : () => Navigator.pop(dialogContext, [first!, second!]),
              child: const Text('Связать'),
            ),
          ],
        ),
      ),
    );
    if (pair == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final added = await DiaryDatabase.instance.addArcLink(pair[0], pair[1]);
      if (added) StudyAnalyticsV19.record('arcLinkCreated');
      await _reload();
      if (mounted) _notify(added ? 'Арки связаны' : 'Такая связь уже существует');
    } catch (error) {
      if (mounted) _notify('Не удалось добавить связь: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(ArcLink link) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить связь?'),
        content: Text('«${link.firstName}» и «${link.secondName}» перестанут быть связаны. Записи сохранятся.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await DiaryDatabase.instance.removeArcLink(link.firstId, link.secondId);
      await _reload();
    } catch (error) {
      if (mounted) _notify('Не удалось удалить связь: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Связи арок')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Соединяй истории, которые пересекаются в твоей жизни.',
                style: TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _arcs.length < 2 || _busy ? null : _addLink,
              icon: const Icon(Icons.add_link),
              label: const Text('Добавить связь'),
              style: FilledButton.styleFrom(backgroundColor: _accent),
            ),
            const SizedBox(height: 16),
            if (_arcs.length < 2)
              const Text('Для связи нужно создать хотя бы две арки.')
            else if (_links.isEmpty)
              const Text('Связей пока нет. Нажми «Добавить связь».')
            else
              for (final link in _links)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.hub_outlined, color: _accent),
                    title: Text('${link.firstName} ↔ ${link.secondName}'),
                    subtitle: const Text('Смысловая связь между арками'),
                    trailing: IconButton(
                      tooltip: 'Удалить связь',
                      onPressed: _busy ? null : () => _remove(link),
                      icon: const Icon(Icons.link_off),
                    ),
                  ),
                ),
          ],
        ),
  );
}
