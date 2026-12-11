import '../models/study_task.dart';

/// Uses the median ratio of real to originally estimated study time
/// for completed tasks of the same difficulty. Requires three samples.
List<StudyTask> adjustFromHistory(List<StudyTask> tasks) {
  return [
    for (final task in tasks)
      if (task.completed || task.durationMinutes <= 0)
        task
      else
        _adjust(task, tasks),
  ];
}

int historySampleCount(StudyTask task, List<StudyTask> tasks) =>
    _ratios(task, tasks).length;

List<double> _ratios(StudyTask task, List<StudyTask> tasks) => [
  for (final previous in tasks)
    if (previous.completed &&
        previous.difficulty == task.difficulty &&
        (previous.actualMinutes ?? 0) > 0 &&
        (previous.estimatedAtCompletion ?? 0) > 0)
      previous.actualMinutes! / previous.estimatedAtCompletion!,
]..sort();

StudyTask _adjust(StudyTask task, List<StudyTask> all) {
  final ratios = _ratios(task, all);
  if (ratios.length < 3) return task;
  final middle = ratios.length ~/ 2;
  final median = ratios.length.isOdd
      ? ratios[middle]
      : (ratios[middle - 1] + ratios[middle]) / 2;
  final minutes = (task.durationMinutes * median.clamp(0.5, 2.0)).ceil();
  return StudyTask(
    id: task.id,
    title: task.title,
    dueAt: task.dueAt,
    durationMinutes: minutes,
    completed: task.completed,
    prerequisiteIds: task.prerequisiteIds,
    importance: task.importance,
    difficulty: task.difficulty,
  );
}
