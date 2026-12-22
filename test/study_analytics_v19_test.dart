import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/services/study_analytics_v19.dart';
import 'package:dnevnik_plus/services/study_v18.dart';

void main() {
  test('counts several events on the same day as one active day', () {
    final stats = StudyStageMetrics();
    stats.track('entryCreated', DateTime.utc(2026, 12, 8, 10));
    stats.track('entryCreated', DateTime.utc(2026, 12, 8, 11));
    expect(stats.createdEntries, 2);
    expect(stats.activeDays, 1);
  });

  test('counters survive JSON round trip', () {
    final stats = StudyStageMetrics();
    stats.track('promptUsed', DateTime(2026, 12, 8));
    stats.track('oldEntryOpened', DateTime(2026, 12, 9));
    stats.track('arcLinkCreated', DateTime(2026, 12, 9));
    final restored = StudyStageMetrics.fromJson(stats.toJson());
    expect(restored.promptUses, 1);
    expect(restored.oldEntryOpens, 1);
    expect(restored.arcLinksCreated, 1);
    expect(restored.activeDays, 2);
  });

  test('maps first and second stages to correct journal modes', () {
    final study = StudyV18.start(DateTime.utc(2026, 12, 8), firstArcMode: false);
    final snapshot = StudyAnalyticsSnapshot(studyId: 'test');
    snapshot.first.track('entryCreated', DateTime(2026, 12, 8));
    snapshot.second.track('promptUsed', DateTime(2026, 12, 12));
    expect(snapshot.metricsForMode(study, arcs: false).createdEntries, 1);
    expect(snapshot.metricsForMode(study, arcs: true).promptUses, 1);
  });
}
