import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/models/diary_models.dart';
import 'package:dnevnik_plus/services/motif_suggestions.dart';

DiaryEntry entry(int id, String content) => DiaryEntry(
      id: id,
      title: 'Запись $id',
      content: content,
      mood: 2,
      createdAt: DateTime(2026, 12, id),
    );

void main() {
  test('repeated word in different entries is suggested', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'Дружба помогает. Дружба поддерживает.'),
      entry(2, 'Дружба важна.'),
    ]);
    expect(result.any((s) => s.word == 'дружба' && s.entryCount == 2), isTrue);
  });

  test('word repeated within a single entry is not suggested', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'экзамены экзамены экзамены'),
      entry(2, 'совсем другая тема'),
    ]);
    expect(result.any((s) => s.word == 'экзамены'), isFalse);
  });

  test('existing motifs are not proposed again', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'Прогулки по городу'),
      entry(2, 'Прогулки с друзьями'),
    ], existingMotifs: ['Прогулки']);
    expect(result.any((s) => s.word == 'прогулки'), isFalse);
  });

  test('basic noun forms count as one topic across entries', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'Приближается экзамен'),
      entry(2, 'Скоро экзамены'),
    ]);
    expect(result.any((s) => s.word == 'экзамен' && s.entryCount == 2), isTrue);
  });

  test('declined existing motif blocks a related suggestion', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'После прогулки стало лучше'),
      entry(2, 'Сегодня прогулка в парке'),
    ], existingMotifs: ['Прогулка']);
    expect(result.any((s) => s.word.startsWith('прогулк')), isFalse);
  });

  test('common English test words are not suggested', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'first attempt'),
      entry(2, 'first try'),
    ]);
    expect(result.any((s) => s.word == 'first'), isFalse);
  });

  test('one entry counts once even with two related forms', () {
    final result = MotifSuggestionService.analyze([
      entry(1, 'Экзамен и экзамены'),
      entry(2, 'Случилось другое событие'),
    ]);
    expect(result.any((s) => s.word.startsWith('экзамен')), isFalse);
  });
}
