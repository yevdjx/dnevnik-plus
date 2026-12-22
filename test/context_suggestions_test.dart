import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/services/context_suggestions.dart';

void main() {
  test('popular contexts are ranked and case-insensitive duplicates merge', () {
    final sorted = ContextSuggestions.rank([
      ' Дом ', 'школа', '  Школа', 'школа ', 'дом', '', '  ', 'Кафе'
    ]);
    expect(sorted.length, 3);
    expect(ContextSuggestions.normalized(sorted[0].value), 'школа');
    expect(sorted[0].count, 3);
    expect(ContextSuggestions.normalized(sorted[1].value), 'дом');
    expect(sorted[1].count, 2);
    expect(sorted[2].count, 1);
  });

  test('spaces are collapsed when comparing freeform context values', () {
    expect(ContextSuggestions.normalized('  рядом   с  домом '), 'рядом с домом');
  });

  test('column allow-list blocks unexpected table column names', () {
    expect(ContextSuggestions.allowedColumns.contains('place'), isTrue);
    expect(ContextSuggestions.allowedColumns.contains('email'), isFalse);
  });
}
