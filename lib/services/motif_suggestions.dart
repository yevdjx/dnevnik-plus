import '../models/diary_models.dart';

/// A suggestion generated locally from the titles and texts of accessible entries.
/// No diary text is sent anywhere and no motifs are created automatically.
class MotifSuggestion {
  const MotifSuggestion({required this.word, required this.entryCount});

  final String word;
  final int entryCount;
}

class MotifSuggestionService {
  // Frequent function words and generic diary/test words should not become topics.
  // This is an editable, explainable filter, not an AI classifier.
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
    'чувствовала', 'рассказал', 'рассказала', 'время',
    'запись', 'записи', 'новая', 'новый', 'этого', 'этому',
    'этими', 'теперь', 'таким', 'таких', 'этот', 'этой',
    'этом', 'ничего', 'первый', 'первая', 'первые',
    'второй', 'вторая', 'вторые', 'третий', 'третья',
    'привет', 'текст', 'теста', 'тесты',
    'today', 'yesterday', 'tomorrow', 'because', 'about',
    'there', 'their', 'would', 'could', 'should', 'after',
    'before', 'again', 'really', 'think', 'thought',
    'first', 'second', 'third', 'hello', 'world',
  };

  static final _tokenPattern = RegExp(r'[а-яёa-z]{5,}', caseSensitive: false);
  static final _russianPattern = RegExp(r'^[а-яё]+$');

  /// A conservative suffix key for *some* Russian noun forms.
  /// E.g. экзамен/экзамены and прогулка/прогулки share a key.
  /// This deliberately does not pretend to be a full morphological analyzer.
  static String _key(String word) {
    final normalized = word.toLowerCase().replaceAll('ё', 'е');
    if (!_russianPattern.hasMatch(normalized)) return normalized;
    for (final suffix in const [
      'ами', 'ями', 'ах', 'ях', 'ам', 'ям', 'ом', 'ем',
      'ой', 'ей', 'ов', 'ев', 'ы', 'и', 'а', 'я', 'у', 'ю', 'е',
    ]) {
      if (normalized.endsWith(suffix) &&
          normalized.length - suffix.length >= 4) {
        return normalized.substring(0, normalized.length - suffix.length);
      }
    }
    return normalized;
  }

  /// Prefer a nominative-like representative when it appears in the source.
  /// Otherwise keep the original spelling, rather than inventing a word form.
  static int _formRank(String word) {
    final normalized = word.replaceAll('ё', 'е');
    if (!_russianPattern.hasMatch(normalized)) return 0;
    if (normalized.endsWith('а') || normalized.endsWith('я')) return 0;
    if (!'ыиеую'.contains(normalized.substring(normalized.length - 1))) return 0;
    return 1;
  }

  /// A word/stem must occur in distinct entries, not just repeat in one entry.
  /// Existing motifs are excluded using the same conservative normalization.
  static List<MotifSuggestion> analyze(
    List<DiaryEntry> entries, {
    Iterable<String> existingMotifs = const [],
    int minEntries = 2,
    int limit = 12,
  }) {
    if (limit <= 0 || minEntries <= 0) return [];

    final existingKeys = existingMotifs
        .map((name) => _key(name.trim().toLowerCase()))
        .toSet();
    final frequency = <String, int>{};
    final forms = <String, Map<String, int>>{};

    for (final entry in entries) {
      final entryKeys = <String>{};
      final text = '${entry.title} ${entry.content}'.toLowerCase();
      for (final match in _tokenPattern.allMatches(text)) {
        final word = match.group(0)!;
        if (_stopWords.contains(word)) continue;
        final key = _key(word);
        if (existingKeys.contains(key)) continue;
        entryKeys.add(key);
        final occurrences = forms.putIfAbsent(key, () => <String, int>{});
        occurrences.update(word, (count) => count + 1, ifAbsent: () => 1);
      }
      for (final key in entryKeys) {
        frequency.update(key, (count) => count + 1, ifAbsent: () => 1);
      }
    }

    final suggestions = <MotifSuggestion>[];
    for (final entry in frequency.entries) {
      if (entry.value < minEntries) continue;
      final variants = forms[entry.key]!.entries.toList()
        ..sort((a, b) {
          final rank = _formRank(a.key).compareTo(_formRank(b.key));
          if (rank != 0) return rank;
          final frequencyOrder = b.value.compareTo(a.value);
          if (frequencyOrder != 0) return frequencyOrder;
          return a.key.compareTo(b.key);
        });
      suggestions.add(MotifSuggestion(
        word: variants.first.key,
        entryCount: entry.value,
      ));
    }
    suggestions.sort((a, b) {
      final countComparison = b.entryCount.compareTo(a.entryCount);
      return countComparison != 0 ? countComparison : a.word.compareTo(b.word);
    });
    return suggestions.take(limit).toList();
  }
}
