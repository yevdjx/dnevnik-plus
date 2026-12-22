import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'study_v18.dart';

/// Aggregate counters only: never stores text, diary IDs or media.
class StudyStageMetrics {
  StudyStageMetrics({
    this.createdEntries = 0,
    this.oldEntryOpens = 0,
    this.promptUses = 0,
    this.arcLinksCreated = 0,
    Set<String>? activeDates,
  }) : activeDates = activeDates ?? <String>{};

  int createdEntries;
  int oldEntryOpens;
  int promptUses;
  int arcLinksCreated;
  final Set<String> activeDates;

  int get activeDays => activeDates.length;

  void track(String kind, DateTime localTime) {
    switch (kind) {
      case 'entryCreated':
        createdEntries++;
        break;
      case 'oldEntryOpened':
        oldEntryOpens++;
        break;
      case 'promptUsed':
        promptUses++;
        break;
      case 'arcLinkCreated':
        arcLinksCreated++;
        break;
      default:
        return;
    }
    final day = localTime.toLocal();
    activeDates.add('${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}');
  }

  Map<String, Object> toJson() => {
    'createdEntries': createdEntries,
    'oldEntryOpens': oldEntryOpens,
    'promptUses': promptUses,
    'arcLinksCreated': arcLinksCreated,
    'activeDates': activeDates.toList()..sort(),
  };

  factory StudyStageMetrics.fromJson(Map<String, dynamic> map) =>
      StudyStageMetrics(
        createdEntries: (map['createdEntries'] as num?)?.toInt() ?? 0,
        oldEntryOpens: (map['oldEntryOpens'] as num?)?.toInt() ?? 0,
        promptUses: (map['promptUses'] as num?)?.toInt() ?? 0,
        arcLinksCreated: (map['arcLinksCreated'] as num?)?.toInt() ?? 0,
        activeDates: ((map['activeDates'] as List<dynamic>?) ?? [])
            .cast<String>()
            .toSet(),
      );
}

class StudyAnalyticsSnapshot {
  StudyAnalyticsSnapshot({required this.studyId, StudyStageMetrics? first,
    StudyStageMetrics? second})
      : first = first ?? StudyStageMetrics(),
        second = second ?? StudyStageMetrics();

  final String studyId;
  final StudyStageMetrics first;
  final StudyStageMetrics second;

  StudyStageMetrics metricsForMode(StudyV18 study, {required bool arcs}) =>
      study.firstArcMode == arcs ? first : second;

  Map<String, Object> toJson() => {
    'studyId': studyId,
    'first': first.toJson(),
    'second': second.toJson(),
  };

  factory StudyAnalyticsSnapshot.fromJson(Map<String, dynamic> json) =>
      StudyAnalyticsSnapshot(
        studyId: json['studyId'] as String,
        first: StudyStageMetrics.fromJson(
            (json['first'] as Map<String, dynamic>?) ?? {}),
        second: StudyStageMetrics.fromJson(
            (json['second'] as Map<String, dynamic>?) ?? {}),
      );
}

class StudyAnalyticsV19 {
  static const _key = 'study_analytics_v19';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static Future<void> _pending = Future<void>.value();

  static String _id(StudyV18 study) =>
      study.firstStartedAt.toUtc().toIso8601String();

  static Future<StudyAnalyticsSnapshot> read({StudyV18? forStudy}) async {
    final study = forStudy ?? await StudyV18Store.read();
    final id = study == null ? '' : _id(study);
    final raw = await _storage.read(key: _key);
    if (raw == null) return StudyAnalyticsSnapshot(studyId: id);
    final loaded = StudyAnalyticsSnapshot.fromJson(
        jsonDecode(raw) as Map<String, dynamic>);
    return loaded.studyId == id
        ? loaded
        : StudyAnalyticsSnapshot(studyId: id);
  }

  /// Safe to invoke without awaiting in the UI. Events are serialised.
  /// Only events within an active 72-hour stage are counted.
  static Future<void> record(String kind) {
    _pending = _pending.then((_) async {
      try {
        final study = await StudyV18Store.read();
        if (study == null || study.completed) return;
        final now = DateTime.now();
        if (now.toUtc().isBefore(study.stageStart.toUtc()) ||
            study.isSurveyDue(now)) return;
        final stats = await read(forStudy: study);
        final stage = study.stage == 1 ? stats.first : stats.second;
        stage.track(kind, now);
        await _storage.write(key: _key, value: jsonEncode(stats.toJson()));
      } catch (_) {
        // Analytics is optional and must never block saving a diary entry.
      }
    });
    return _pending;
  }

  static Future<void> clear() async {
    await _pending;
    await _storage.delete(key: _key);
  }
}
