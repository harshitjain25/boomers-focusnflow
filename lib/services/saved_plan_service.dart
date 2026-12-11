import 'package:cloud_firestore/cloud_firestore.dart';

import 'earliest_deadline_scheduler.dart';

/// Only the current plan is stored; generating a new draft does not overwrite it.
class SavedPlanService {
  SavedPlanService(String userId)
    : _plan = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('studyPlans')
          .doc('current');

  final DocumentReference<Map<String, dynamic>> _plan;

  Future<void> save({
    required StudySchedule schedule,
    required Map<String, String> explanations,
    required DateTime generatedAt,
    required bool historyAdjusted,
  }) {
    return _plan.set({
      'algorithm': 'bounded_search',
      'generatedAt': Timestamp.fromDate(generatedAt),
      'savedAt': FieldValue.serverTimestamp(),
      'historyAdjusted': historyAdjusted,
      'blocks': [
        for (final block in schedule.blocks)
          encodeSavedStudyBlock(block, explanations[block.task.id]!),
      ],
      'unscheduled': [
        for (final task in schedule.unscheduled)
          {
            'taskId': task.id,
            'title': task.title,
            'durationMinutes': task.durationMinutes,
            'reason': schedule.unscheduledReasons[task.id] ?? 'Not scheduled',
          },
      ],
      'riskWarnings': deadlineRiskWarnings(schedule, generatedAt),
    });
  }

  Future<Map<String, dynamic>?> load() async => (await _plan.get()).data();
}

Map<String, dynamic> encodeSavedStudyBlock(
  ScheduledStudyBlock block,
  String explanation,
) {
  return {
    'taskId': block.task.id,
    'title': block.task.title,
    'start': Timestamp.fromDate(block.start),
    'end': Timestamp.fromDate(block.end),
    'deadline': Timestamp.fromDate(block.task.dueAt),
    'explanation': explanation,
  };
}

String? savedStudyBlockExplanation(Map<String, dynamic> block) {
  final explanation = block['explanation'];
  return explanation is String && explanation.trim().isNotEmpty
      ? explanation
      : null;
}
