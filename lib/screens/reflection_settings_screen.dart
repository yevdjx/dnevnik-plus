import 'package:flutter/material.dart';
import '../services/reflection_prompts.dart';

class ReflectionSettingsScreen extends StatefulWidget {
  const ReflectionSettingsScreen({super.key});

  @override
  State<ReflectionSettingsScreen> createState() => _ReflectionSettingsScreenState();
}

class _ReflectionSettingsScreenState extends State<ReflectionSettingsScreen> {
  bool _enabled = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await ReflectionPreferences.isEnabled();
    if (mounted) setState(() { _enabled = value; _loading = false; });
  }

  Future<void> _save(bool value) async {
    setState(() => _enabled = value);
    try {
      await ReflectionPreferences.setEnabled(value);
    } catch (error) {
      if (!mounted) return;
      setState(() => _enabled = !value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить настройку: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Вопросы для рефлексии')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(padding: const EdgeInsets.all(16), children: [
            Card(child: SwitchListTile(
              title: const Text('Показывать вопросы'),
              subtitle: const Text('Подсказки появляются в редакторе записи. '
                  'Они работают офлайн, их можно пропустить.'),
              value: _enabled,
              onChanged: _save,
            )),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Вопросы выбираются по отмеченному настроению. '
                  'Текст дневника не отправляется в интернет. '
                  'При выключении ранее созданные записи не меняются.'),
            ),
          ]),
  );
}
