class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.durationMinutes,
    required this.completed,
    this.prerequisiteIds = const [],
  });

  final String id;
  final String title;
  final DateTime dueAt;
  final int durationMinutes;
  final bool completed;
  final List<String> prerequisiteIds;
}
