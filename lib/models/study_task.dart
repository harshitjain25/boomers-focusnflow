import 'package:cloud_firestore/cloud_firestore.dart';

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.dueAt,
    required this.durationMinutes,
    required this.completed,
  });

  final String id;
  final String title;
  final DateTime dueAt;
  final int durationMinutes;
  final bool completed;

  factory StudyTask.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    return StudyTask(
      id: snapshot.id,
      title: data['title'] as String,
      dueAt: (data['dueAt'] as Timestamp).toDate(),
      durationMinutes: data['durationMinutes'] as int,
      completed: data['completed'] as bool,
    );
  }
}
