import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/study_course.dart';
import 'package:focus_n_flow/models/study_group.dart';

void main() {
  StudyGroup createGroup({
    String id = 'group_001',
    String courseId = 'csc_8830',
    String name = 'Computer Vision Study Group',
    int capacity = 5,
    int memberCount = 1,
    int membershipVersion = 0,
  }) {
    return StudyGroup(
      id: id,
      courseId: courseId,
      name: name,
      capacity: capacity,
      memberCount: memberCount,
      membershipVersion: membershipVersion,
    );
  }

  group('Study course tests', () {
    const course = StudyCourse(
      id: 'csc_8830',
      code: 'CSC 8830',
      name: 'Computer Vision',
      semester: 'Fall 2026',
    );

    test('Valid course passes validation', () {
      expect(course.isValid, isTrue);
    });

    test('Course search supports course code', () {
      expect(course.matchesSearch('8830'), isTrue);
    });

    test('Course search is case insensitive', () {
      expect(course.matchesSearch('computer vision'), isTrue);
    });

    test('Nonmatching course is excluded', () {
      expect(course.matchesSearch('Database'), isFalse);
    });

    test('Missing course data is invalid', () {
      final invalidCourse = StudyCourse.fromMap('invalid', {});

      expect(invalidCourse.isValid, isFalse);
    });

    test('Course map conversion preserves data', () {
      final restored = StudyCourse.fromMap(course.id, course.toMap());

      expect(restored.code, course.code);
      expect(restored.name, course.name);
      expect(restored.semester, course.semester);
    });
  });

  group('Study group validation tests', () {
    test('Valid study group passes validation', () {
      expect(createGroup().isValid, isTrue);
    });

    test('Empty group name is rejected', () {
      expect(createGroup(name: '   ').isValid, isFalse);
    });

    test('Excessively long group name is rejected', () {
      final longName = List.filled(81, 'A').join();

      expect(StudyGroup.isValidName(longName), isFalse);
    });

    test('Capacity below minimum is rejected', () {
      expect(createGroup(capacity: 1).isValid, isFalse);
    });

    test('Capacity above maximum is rejected', () {
      expect(createGroup(capacity: 21).isValid, isFalse);
    });

    test('Group without an owner membership is invalid', () {
      expect(createGroup(memberCount: 0).isValid, isFalse);
    });

    test('Member count cannot exceed capacity', () {
      expect(createGroup(capacity: 5, memberCount: 6).isValid, isFalse);
    });

    test('Invalid membership version is rejected', () {
      expect(createGroup(membershipVersion: -1).isValid, isFalse);
    });

    test('Malformed Firestore document is invalid', () {
      final group = StudyGroup.fromMap('group_001', {
        'capacity': 'five',
        'memberCount': 'one',
      });

      expect(group.isValid, isFalse);
      expect(group.availableSpots, 0);
    });

    test('Group map conversion preserves data', () {
      final original = createGroup(memberCount: 3, membershipVersion: 2);

      final restored = StudyGroup.fromMap(original.id, original.toMap());

      expect(restored.isValid, isTrue);
      expect(restored.memberCount, 3);
      expect(restored.membershipVersion, 2);
      expect(restored.courseId, original.courseId);
    });
  });

  group('Group capacity and discovery tests', () {
    test('Calculates available spots correctly', () {
      final group = createGroup(capacity: 5, memberCount: 3);

      expect(group.availableSpots, 2);
    });

    test('Group at capacity is full', () {
      final group = createGroup(capacity: 5, memberCount: 5);

      expect(group.isFull, isTrue);
      expect(group.availableSpots, 0);
    });

    test('Nonmember can join an available group', () {
      expect(createGroup().canJoin(isAlreadyMember: false), isTrue);
    });

    test('Existing member cannot join twice', () {
      expect(createGroup().canJoin(isAlreadyMember: true), isFalse);
    });

    test('Full group cannot be joined', () {
      final group = createGroup(capacity: 5, memberCount: 5);

      expect(group.canJoin(isAlreadyMember: false), isFalse);
    });

    test('Group belongs to selected course', () {
      expect(createGroup().belongsToCourse('csc_8830'), isTrue);
    });

    test('Group from another course is excluded', () {
      expect(createGroup().belongsToCourse('other_course'), isFalse);
    });

    test('Group search is case insensitive', () {
      expect(createGroup().matchesSearch('COMPUTER'), isTrue);
    });
  });

  group('Group membership permission tests', () {
    const owner = GroupMembership(userId: 'owner_001', role: GroupRole.owner);

    const member = GroupMembership(
      userId: 'member_001',
      role: GroupRole.member,
    );

    const anotherMember = GroupMembership(
      userId: 'member_002',
      role: GroupRole.member,
    );

    test('Owner role is recognized', () {
      expect(owner.isOwner, isTrue);
      expect(member.isOwner, isFalse);
    });

    test('Owner can remove an ordinary member', () {
      expect(owner.canRemove(member), isTrue);
    });

    test('Ordinary member cannot remove another member', () {
      expect(member.canRemove(anotherMember), isFalse);
    });

    test('Owner cannot remove themselves', () {
      expect(owner.canRemove(owner), isFalse);
    });

    test('Ordinary member cannot remove owner', () {
      expect(member.canRemove(owner), isFalse);
    });
  });
}
