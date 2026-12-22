import '../database/diary_database.dart';

/// One reusable context value, counted by distinct saved entries.
class ContextSuggestion {
  const ContextSuggestion({required this.value, required this.count});
  final String value;
  final int count;
}

/// Suggestions are derived from existing entry_context rows.
/// No extra personal data, plaintext cache, table or database migration.
class ContextSuggestions {
  static const allowedColumns = <String>{
    'place', 'time_of_day', 'people', 'atmosphere', 'life_period',
  };

  static String normalized(String text) =>
      text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  static String cleaned(String text) =>
      text.trim().replaceAll(RegExp(r'\s+'), ' ');

  static List<ContextSuggestion> rank(Iterable<String> values) {
    final chosen = <String, String>{};
    final counts = <String, int>{};
    for (final raw in values) {
      final value = cleaned(raw);
      if (value.isEmpty) continue;
      final key = normalized(value);
      chosen.putIfAbsent(key, () => value);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final result = <ContextSuggestion>[
      for (final item in counts.entries)
        ContextSuggestion(value: chosen[item.key]!, count: item.value),
    ];
    result.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      return normalized(a.value).compareTo(normalized(b.value));
    });
    return result;
  }

  static Future<List<ContextSuggestion>> load(String column) async {
    if (!allowedColumns.contains(column)) {
      throw ArgumentError.value(column, 'column', 'Unknown context field');
    }
    final db = await DiaryDatabase.instance.database;
    // column is from the fixed allow-list, not arbitrary user input.
    final rows = await db.rawQuery(
      'SELECT "$column" AS context_value FROM entry_context '
      'WHERE TRIM("$column") <> \'\'',
    );
    return rank(rows.map((row) => row['context_value'] as String? ?? ''));
  }
}
