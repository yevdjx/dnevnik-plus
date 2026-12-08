import '../models/diary_models.dart';

/// Local, explainable word-frequency suggestions. No text leaves the device.
class MotifSuggestion {
  const MotifSuggestion({required this.word, required this.entryCount});

  final String word;
  final int entryCount;
}

class MotifSuggestionService {
  static const _stopWords = <String>{
    'когда', 'после', 'перед', 'потом', 'сегодня', 'вчера', 'завтра',
    'сейчас', 'очень', 'просто', 'потому', 'поэтому', 'который',
    'которая', 'которые', 'которое', 'между', 'через', 'только',
    'будет', 'было', 'были', 'была', 'будто', 'можно', 'нужно',
    'снова', 'всегда', 'иногда', 'никогда', 'тогда', 'здесь',
    'чтобы', 'также', 'больше', 'меньше', 'самое', 'самый',
    'такой', 'такая', 'такие', 'своей', 'своими', 'своего',
    'меня', 'тебя', 'него', 'нами', 'ними', 'себя', 'вроде',
    'кажется', 'сказал', 'сказала', 'делать', 'сделать',
    'хотел', 'хотела', 'думал', 'думала', 'чувствовал',
    'чувствовала', 'рассказал', 'рассказала', 'время', 'запись', 'записи', 'новая', 'новый',
    'этого', 'этому', 'этими', 'теперь', 'таким', 'таких',
    'этот', 'этой', 'этом', 'ничего', 'что-то',
    'today', 'yesterday', 'tomorrow', 'because', 'about',
    'there', 'their', 'would', 'could', 'should', 'after',
    'before', 'again', 'really', 'think', 'thought',
  };

  /// A suggestion is shown only when a word appears in at least [minEntries]
  /// different entries. Existing motif names are excluded (case insensitive).
  static List<MotifSuggestion> analyze(
    List<DiaryEntry> entries, {
    Iterable<String> existingMotifs = const [],
    int minEntries = 2,
    int limit = 12,
  }) {
    final existing = existingMotifs.map((e) => e.trim().toLowerCase()).toSet();
    final frequency = <String, int>{};
    final tokenPattern = RegExp(r'[а-яёa-z]{5,}', caseSensitive: false);
    for (final entry in entries) {
      final words = <String>{};
      // Do not process titles separately from the body: one entry = one vote.
      final text = '${entry.title} ${entry.content}'.toLowerCase();
      for (final match in tokenPattern.allMatches(text)) {
        final word = match.group(0)!;
        if (_stopWords.contains(word) || existing.contains(word)) continue;
        words.add(word);
      }
      for (final word in words) {
        frequency.update(word, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final result = frequency.entries
        .where((e) => e.value >= minEntries)
        .map((e) => MotifSuggestion(word: e.key, entryCount: e.value))
        .toList()
      ..sort((a, b) {
        final comparison = b.entryCount.compareTo(a.entryCount);
        return comparison != 0 ? comparison : a.word.compareTo(b.word);
      });
    return result.take(limit).toList();
  }
}
