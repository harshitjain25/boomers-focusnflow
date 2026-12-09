import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_course.dart';
import '../models/study_group.dart';

class CourseGroupService {
  final FirebaseFirestore _firestore;

  CourseGroupService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _courses =>
      _firestore.collection('courses');

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  // Listen for changes to the available courses.
  Stream<List<StudyCourse>> watchCourses() {
    return _courses.limit(50).snapshots().map((snapshot) {
      final courses = snapshot.docs
          .map((doc) => StudyCourse.fromMap(doc.id, doc.data()))
          .where((course) => course.isValid)
          .toList();

      courses.sort((a, b) => a.code.compareTo(b.code));

      return List.unmodifiable(courses);
    });
  }

  // Only retrieve groups belonging to the selected course.
  Stream<List<StudyGroup>> watchGroupsByCourse(String courseId) {
    final selectedCourseId = courseId.trim();

    if (selectedCourseId.isEmpty) {
      return Stream.value(const <StudyGroup>[]);
    }

    return _groups
        .where('courseId', isEqualTo: selectedCourseId)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final groups = snapshot.docs
              .map((doc) => StudyGroup.fromMap(doc.id, doc.data()))
              .where((group) => group.isValid)
              .toList();

          groups.sort((a, b) => a.name.compareTo(b.name));

          return List.unmodifiable(groups);
        });
  }
}
