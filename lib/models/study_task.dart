class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.durationMinutes,
    required this.completed,
    this.prerequisiteIds = const [],
    this.importance = 2,
    this.difficulty = 2,
    this.actualMinutes,
    this.estimatedAtCompletion,
  });

  final String id;
  final String title;
  final DateTime dueAt;
  final int durationMinutes;
  final bool completed;
  final List<String> prerequisiteIds;
  final int importance;
  final int difficulty;
  final int? actualMinutes;
  final int? estimatedAtCompletion;

  int get priorityScore => importance * 3 + difficulty;

  String get importanceLabel => switch (importance) {
    1 => 'Low',
    3 => 'High',
    _ => 'Medium',
  };

  String get difficultyLabel => switch (difficulty) {
    1 => 'Easy',
    3 => 'Hard',
    _ => 'Medium',
  };
}
