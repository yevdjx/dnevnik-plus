import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/services/study_v18.dart';

void main() {
  final start = DateTime.utc(2026, 12, 8, 12);
  test('each study stage lasts 72 hours', () {
    final study = StudyV18.start(start, firstArcMode: true);
    expect(study.dayNumber(start), 1);
    expect(study.dayNumber(start.add(const Duration(hours: 48))), 3);
    expect(study.isSurveyDue(start.add(const Duration(hours: 71))), false);
    expect(study.isSurveyDue(start.add(const Duration(hours: 72))), true);
  });

  test('second stage uses opposite mode and another 72 hours', () {
    final first = StudyV18.start(start, firstArcMode: true);
    final second = first.submitSurvey([1, 2, 3, 4], start.add(const Duration(days: 3)));
    expect(second.stage, 2);
    expect(second.arcMode, false);
    expect(second.isSurveyDue(start.add(const Duration(days: 5))), false);
    final finished = second.submitSurvey([4, 3, 2, 1], start.add(const Duration(days: 6)));
    expect(finished.completed, true);
  });

  test('early or incomplete surveys are rejected', () {
    final study = StudyV18.start(start, firstArcMode: false);
    expect(() => study.submitSurvey([3, 3, 3, 3], start), throwsStateError);
    expect(() => study.submitSurvey([3, 3, 3], start.add(const Duration(days: 3))), throwsArgumentError);
  });

  test('state and survey answers survive json conversion', () {
    final original = StudyV18.start(start, firstArcMode: true)
        .submitSurvey([2, 3, 4, 5], start.add(const Duration(days: 3)));
    final copy = StudyV18.fromJson(original.toJson());
    expect(copy.firstAnswers, [2, 3, 4, 5]);
    expect(copy.secondStartedAt, start.add(const Duration(days: 3)));
  });
}
