import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/study_course.dart';
import 'package:focus_n_flow/models/study_group.dart';
import 'package:focus_n_flow/services/course_group_service.dart';
import 'package:focus_n_flow/screens/course_groups_screen.dart';

// Sample courses used only during testing.
const sampleCourses = [
  StudyCourse(
    id: 'cv',
    code: 'CSC 8830',
    name: 'Computer Vision',
    semester: 'Fall 2026',
  ),
  StudyCourse(
    id: 'mad',
    code: 'MAD',
    name: 'Mobile Application Development',
    semester: 'Fall 2026',
  ),
];

// Sample study groups.
const sampleGroups = [
  StudyGroup(
    id: 'g1',
    courseId: 'cv',
    name: 'Computer Vision Study Group',
    capacity: 5,
    memberCount: 2,
  ),
  StudyGroup(
    id: 'g2',
    courseId: 'cv',
    name: 'Final Exam Preparation',
    capacity: 4,
    memberCount: 4,
  ),
  StudyGroup(
    id: 'g3',
    courseId: 'mad',
    name: 'Flutter Developers',
    capacity: 6,
    memberCount: 3,
  ),
];

// Fake service avoids contacting live Firebase.
class FakeCourseGroupService implements CourseGroupService {
  final List<StudyCourse> courses;
  final List<StudyGroup> groups;
  final bool failCreation;

  String? createdName;
  String? createdCourseId;
  int? createdCapacity;

  int createCalls = 0;

  FakeCourseGroupService({
    this.courses = sampleCourses,
    this.groups = sampleGroups,
    this.failCreation = false,
  });

  @override
  Stream<List<StudyCourse>> watchCourses() {
    return Stream.value(courses);
  }

  @override
  Stream<List<StudyGroup>> watchGroupsByCourse(String courseId) {
    return Stream.value(
      groups.where((group) => group.courseId == courseId).toList(),
    );
  }

  @override
  Future<String> createGroup({
    required String courseId,
    required String name,
    required String description,
    required int capacity,
  }) async {
    createCalls++;

    if (failCreation) {
      throw const GroupActionException('Unable to create the group.');
    }

    createdCourseId = courseId;
    createdName = name;
    createdCapacity = capacity;

    return 'new_group_001';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

void main() {
  Future<void> loadScreen(
    WidgetTester tester,
    FakeCourseGroupService service,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CourseGroupsScreen(service: service)),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('Course Groups widget tests', () {
    // Test 1
    testWidgets('Displays study groups for the initial course', (tester) async {
      await loadScreen(tester, FakeCourseGroupService());

      expect(find.text('Study Groups'), findsOneWidget);

      expect(find.text('Computer Vision Study Group'), findsOneWidget);

      expect(find.text('Final Exam Preparation'), findsOneWidget);

      expect(find.text('Flutter Developers'), findsNothing);

      expect(find.text('2 groups found'), findsOneWidget);
    });

    // Test 2
    testWidgets('Changing course displays matching groups', (tester) async {
      await loadScreen(tester, FakeCourseGroupService());

      await tester.tap(find.byType(DropdownButton<String>));

      await tester.pumpAndSettle();

      await tester.tap(find.text('MAD - Mobile Application Development').last);

      await tester.pumpAndSettle();

      expect(find.text('Flutter Developers'), findsOneWidget);

      expect(find.text('Computer Vision Study Group'), findsNothing);

      expect(find.text('1 groups found'), findsOneWidget);
    });

    // Test 3
    testWidgets('Search filters groups by name', (tester) async {
      await loadScreen(tester, FakeCourseGroupService());

      await tester.enterText(find.byType(TextField), 'final exam');

      await tester.pumpAndSettle();

      expect(find.text('Final Exam Preparation'), findsOneWidget);

      expect(find.text('Computer Vision Study Group'), findsNothing);
    });

    // Test 4
    testWidgets('Displays full group status', (tester) async {
      await loadScreen(tester, FakeCourseGroupService());

      expect(find.text('Group is full'), findsOneWidget);

      expect(find.text('4 / 4 members'), findsOneWidget);
    });

    // Test 5
    testWidgets('Displays empty course state', (tester) async {
      await loadScreen(tester, FakeCourseGroupService(courses: []));

      expect(find.text('No courses available yet.'), findsOneWidget);

      expect(find.text('Create Group'), findsNothing);
    });

    // Test 6
    testWidgets('Displays empty group state', (tester) async {
      await loadScreen(tester, FakeCourseGroupService(groups: []));

      expect(find.text('No study groups for this course yet.'), findsOneWidget);
    });

    // Test 7
    testWidgets('Create group form rejects empty name', (tester) async {
      final service = FakeCourseGroupService();

      await loadScreen(tester, service);

      await tester.tap(find.text('Create Group'));
      await tester.pumpAndSettle();

      expect(find.text('Create Study Group'), findsOneWidget);

      final createButton = find.text('Create Group');

      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid group name.'), findsOneWidget);

      expect(service.createCalls, 0);
    });

    // Test 8
    testWidgets('Valid group form submits expected information', (
      tester,
    ) async {
      final service = FakeCourseGroupService();

      await loadScreen(tester, service);

      await tester.tap(find.text('Create Group'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'New Demo Group',
      );

      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Preparing for the final examination.',
      );

      final createButton = find.text('Create Group');

      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(service.createCalls, 1);
      expect(service.createdName, 'New Demo Group');
      expect(service.createdCourseId, 'cv');
      expect(service.createdCapacity, 5);

      expect(find.text('Study group created successfully.'), findsOneWidget);
    });

    // Test 9
    testWidgets('Failed creation displays an error', (tester) async {
      final service = FakeCourseGroupService(failCreation: true);

      await loadScreen(tester, service);

      await tester.tap(find.text('Create Group'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Demo Group');

      final createButton = find.text('Create Group');

      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(find.text('Unable to create the group.'), findsOneWidget);

      expect(find.text('Create Study Group'), findsOneWidget);
    });
  });
}
