import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_task.dart';

class StudyTaskService {
  StudyTaskService(String userId)
    : _tasks = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  Stream<List<StudyTask>> watchTasks() {
    return _tasks
        .orderBy('dueAt')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_readTask).toList());
  }

  StudyTask _readTask(QueryDocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    return StudyTask(
      id: snapshot.id,
      title: data['title'] as String,
      dueAt: (data['dueAt'] as Timestamp).toDate(),
      durationMinutes: data['durationMinutes'] as int? ?? 0,
      completed: data['completed'] as bool,
      prerequisiteIds: (data['prerequisiteIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
    );
  }

  Future<void> saveTask({
    String? taskId,
    required String title,
    required DateTime dueAt,
    required int durationMinutes,
    required List<String> prerequisiteIds,
  }) async {
    final data = {
      'title': title,
      'dueAt': Timestamp.fromDate(dueAt),
      'durationMinutes': durationMinutes,
      'prerequisiteIds': prerequisiteIds,
    };

    if (taskId == null) {
      await _tasks.add({...data, 'completed': false});
    } else {
      await _tasks.doc(taskId).update(data);
    }
  }

  Future<void> setCompleted(String taskId, bool completed) {
    return _tasks.doc(taskId).update({'completed': completed});
  }
}
