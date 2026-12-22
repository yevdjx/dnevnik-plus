import 'dart:convert';

import '../database/diary_database.dart';
import '../security/encrypted_database.dart';

/// The WHO-5 refers to the previous TWO weeks. Scores are not diagnoses.
class Who5Scoring {
  static int rawScore(List<int> answers) {
    if (answers.length != 5 || answers.any((value) => value < 0 || value > 5)) {
      throw ArgumentError('WHO-5 требует пять ответов от 0 до 5');
    }
    return answers.fold<int>(0, (total, value) => total + value);
  }

  static int percentScore(List<int> answers) => rawScore(answers) * 4;
}

class Who5Assessment {
  const Who5Assessment({
    required this.id,
    required this.completedAt,
    required this.answers,
    required this.rawScore,
    required this.percentScore,
  });

  final int id;
  final DateTime completedAt;
  final List<int> answers;
  final int rawScore;
  final int percentScore;

  factory Who5Assessment.fromRow(Map<String, Object?> row) {
    final answers = (jsonDecode(row['answers_json'] as String) as List<dynamic>)
        .map((value) => (value as num).toInt())
        .toList(growable: false);
    return Who5Assessment(
      id: row['id'] as int,
      completedAt: DateTime.parse(row['completed_at'] as String),
      answers: answers,
      rawScore: row['raw_score'] as int,
      percentScore: row['percent_score'] as int,
    );
  }
}

class Who5Repository {
  Who5Repository._();
  static final Who5Repository instance = Who5Repository._();

  Future<void> save(List<int> answers) async {
    final raw = Who5Scoring.rawScore(answers);
    // These are sensitive personal assessments. Refuse to store in plaintext.
    if (!await EncryptedDatabase.instance.enabled) {
      throw StateError('Для сохранения WHO-5 сначала включи шифрование SQLCipher.');
    }
    final db = await DiaryDatabase.instance.database;
    await db.insert('who5_assessments', {
      'completed_at': DateTime.now().toUtc().toIso8601String(),
      'answers_json': jsonEncode(answers),
      'raw_score': raw,
      'percent_score': raw * 4,
    });
  }

  Future<List<Who5Assessment>> all() async {
    if (!await EncryptedDatabase.instance.enabled) return [];
    final db = await DiaryDatabase.instance.database;
    final rows = await db.query('who5_assessments', orderBy: 'completed_at DESC');
    return rows.map(Who5Assessment.fromRow).toList(growable: false);
  }
}
