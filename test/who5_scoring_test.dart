import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/services/who5_repository.dart';

void main() {
  test('WHO-5 raw 0 to 25 and normalization 0 to 100', () {
    expect(Who5Scoring.rawScore([0, 0, 0, 0, 0]), 0);
    expect(Who5Scoring.rawScore([5, 5, 5, 5, 5]), 25);
    expect(Who5Scoring.percentScore([5, 5, 5, 5, 5]), 100);
    expect(Who5Scoring.percentScore([1, 2, 3, 4, 5]), 60);
  });

  test('WHO-5 requires exactly five scores in range 0–5', () {
    expect(() => Who5Scoring.rawScore([1, 2]), throwsArgumentError);
    expect(() => Who5Scoring.rawScore([1, 2, 3, 4, 6]), throwsArgumentError);
    expect(() => Who5Scoring.rawScore([-1, 1, 1, 1, 1]), throwsArgumentError);
  });
}
