import '../models/study_task.dart';
import '../models/user_profile.dart';
import 'earliest_deadline_scheduler.dart';

typedef PlannerRequest = ({
  List<StudyTask> tasks,
  List<StudyWindow> availability,
  DateTime now,
  int maxDailyStudyMinutes,
  int breakAfterMinutes,
});

typedef PlannerComputation = ({
  StudySchedule baseline,
  StudySchedule? slack,
  StudySchedule prerequisiteAware,
  ({StudySchedule schedule, bool hitLimit, int elapsedMicroseconds})
  boundedSearch,
  List<SensitivityScenario> sensitivityResults,
});

/// Pure worker entry point: safe to run off the UI isolate.
PlannerComputation computePlanningSchedules(PlannerRequest request) {
  StudySchedule greedy({bool slack = false, bool prerequisites = false}) =>
      scheduleByEarliestDeadline(
        tasks: request.tasks,
        availability: request.availability,
        now: request.now,
        maxDailyStudyMinutes: request.maxDailyStudyMinutes,
        prioritizeBySlack: slack,
        respectPrerequisites: prerequisites,
      );
  final baseline = greedy();
  final slack =
      request.tasks.any((task) => !task.completed && task.durationMinutes <= 0)
      ? null
      : greedy(slack: true);
  final prerequisiteAware = greedy(prerequisites: true);
  final boundedSearch = scheduleWithBoundedSearch(
    tasks: request.tasks,
    availability: request.availability,
    now: request.now,
    maxDailyStudyMinutes: request.maxDailyStudyMinutes,
    breakAfterMinutes: request.breakAfterMinutes,
  );
  final sensitivityResults = runSensitivityAnalysis(
    tasks: request.tasks,
    availability: request.availability,
    now: request.now,
    maxDailyStudyMinutes: request.maxDailyStudyMinutes,
    breakAfterMinutes: request.breakAfterMinutes,
  );
  return (
    baseline: baseline,
    slack: slack,
    prerequisiteAware: prerequisiteAware,
    boundedSearch: boundedSearch,
    sensitivityResults: sensitivityResults,
  );
}
