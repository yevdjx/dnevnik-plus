import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The study collects questionnaire answers and stage timestamps only.
/// No journal text, entry IDs, or media are copied into study data.
class StudyV18 {
  const StudyV18({
    required this.firstArcMode,
    required this.firstStartedAt,
    this.secondStartedAt,
    this.firstAnswers,
    this.secondAnswers,
  });

  static const storageKey = 'study_v18_state';
  static const duration = Duration(days: 3);
  static const surveyQuestions = <String>[
    'Мне было легко находить нужные воспоминания.',
    'Я замечал(а) связи между событиями своей жизни.',
    'Ведение дневника помогало мне осмыслять произошедшее.',
    'Мне было удобно пользоваться этим режимом.',
  ];

  final bool firstArcMode;
  final DateTime firstStartedAt;
  final DateTime? secondStartedAt;
  final List<int>? firstAnswers;
  final List<int>? secondAnswers;

  static StudyV18 start(DateTime now, {bool? firstArcMode}) => StudyV18(
    firstArcMode: firstArcMode ?? Random.secure().nextBool(),
    firstStartedAt: now.toUtc(),
  );

  int get stage => firstAnswers == null ? 1 : (secondAnswers == null ? 2 : 3);
  bool get completed => stage == 3;
  bool get arcMode => stage == 1 ? firstArcMode : !firstArcMode;
  String get modeName => arcMode ? 'Арки' : 'Лента';
  DateTime get stageStart => stage == 1 ? firstStartedAt : (secondStartedAt ?? firstStartedAt);

  Duration remaining(DateTime now) {
    if (completed) return Duration.zero;
    final left = duration - now.toUtc().difference(stageStart.toUtc());
    return left.isNegative ? Duration.zero : left;
  }

  bool isSurveyDue(DateTime now) => !completed && remaining(now) == Duration.zero;
  int dayNumber(DateTime now) {
    if (completed) return 3;
    final elapsed = now.toUtc().difference(stageStart.toUtc());
    if (elapsed.isNegative) return 1;
    return (elapsed.inHours ~/ 24 + 1).clamp(1, 3).toInt();
  }

  StudyV18 submitSurvey(List<int> answers, DateTime now) {
    if (!isSurveyDue(now)) throw StateError('Three days have not passed yet');
    if (answers.length != surveyQuestions.length || answers.any((x) => x < 1 || x > 5)) {
      throw ArgumentError('Complete every answer from 1 to 5');
    }
    if (stage == 1) {
      return StudyV18(
        firstArcMode: firstArcMode,
        firstStartedAt: firstStartedAt,
        firstAnswers: List.unmodifiable(answers),
        secondStartedAt: now.toUtc(),
      );
    }
    if (stage == 2) {
      return StudyV18(
        firstArcMode: firstArcMode,
        firstStartedAt: firstStartedAt,
        firstAnswers: firstAnswers,
        secondStartedAt: secondStartedAt,
        secondAnswers: List.unmodifiable(answers),
      );
    }
    throw StateError('Study already completed');
  }

  Map<String, Object?> toJson() => {
    'firstArcMode': firstArcMode,
    'firstStartedAt': firstStartedAt.toUtc().toIso8601String(),
    'secondStartedAt': secondStartedAt?.toUtc().toIso8601String(),
    'firstAnswers': firstAnswers,
    'secondAnswers': secondAnswers,
  };

  factory StudyV18.fromJson(Map<String, dynamic> json) => StudyV18(
    firstArcMode: json['firstArcMode'] as bool,
    firstStartedAt: DateTime.parse(json['firstStartedAt'] as String),
    secondStartedAt: json['secondStartedAt'] == null
        ? null : DateTime.parse(json['secondStartedAt'] as String),
    firstAnswers: (json['firstAnswers'] as List<dynamic>?)?.cast<int>(),
    secondAnswers: (json['secondAnswers'] as List<dynamic>?)?.cast<int>(),
  );
}

class StudyV18Store {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<StudyV18?> read() async {
    final raw = await _storage.read(key: StudyV18.storageKey);
    if (raw == null) return null;
    return StudyV18.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> save(StudyV18 state) =>
      _storage.write(key: StudyV18.storageKey, value: jsonEncode(state.toJson()));

  static Future<void> delete() => _storage.delete(key: StudyV18.storageKey);
}
