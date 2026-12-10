import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_course.dart';
import '../models/study_group.dart';

enum MembershipResult { changed, alreadyMember, notMember }

class GroupActionException implements Exception {
  final String message;

  const GroupActionException(this.message);

  @override
  String toString() => message;
}

class CourseGroupService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  FirebaseFirestore get firestore => _firestore;

  FirebaseAuth get auth => _auth;

  CourseGroupService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _courses =>
      _firestore.collection('courses');

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw const GroupActionException('Please sign in first.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _member(String groupId, String uid) {
    return _groups.doc(groupId).collection('members').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _details(String groupId) {
    return _groups.doc(groupId).collection('private').doc('details');
  }

  DocumentReference<Map<String, dynamic>> _operation(String groupId) {
    return _groups.doc(groupId).collection('membershipOps').doc('current');
  }

  // ----------------------------------------
  // Course discovery
  // ----------------------------------------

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

  Stream<StudyGroup?> watchGroup(String groupId) {
    return _groups.doc(groupId).snapshots().map((snapshot) {
      final data = snapshot.data();

      if (data == null) return null;

      final group = StudyGroup.fromMap(snapshot.id, data);

      return group.isValid ? group : null;
    });
  }

  // ----------------------------------------
  // Create group
  // ----------------------------------------

  Future<String> createGroup({
    required String courseId,
    required String name,
    required String description,
    required int capacity,
  }) async {
    final uid = _uid;
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    final cleanCourseId = courseId.trim();

    if (!StudyGroup.isValidName(cleanName)) {
      throw const GroupActionException('Enter a valid group name.');
    }

    if (!StudyGroup.isValidCapacity(capacity)) {
      throw const GroupActionException(
        'Group capacity must be between 2 and 20.',
      );
    }

    if (cleanCourseId.isEmpty || cleanCourseId.contains('/')) {
      throw const GroupActionException('Select a valid course.');
    }

    if (cleanDescription.length > 500) {
      throw const GroupActionException(
        'Description cannot exceed 500 characters.',
      );
    }

    // Generate the group ID once, outside the transaction.
    final groupRef = _groups.doc();

    final ownerRef = _member(groupRef.id, uid);
    final detailsRef = _details(groupRef.id);
    final courseRef = _courses.doc(cleanCourseId);

    await _firestore.runTransaction<void>((transaction) async {
      final courseSnapshot = await transaction.get(courseRef);

      if (!courseSnapshot.exists) {
        throw const GroupActionException(
          'The selected course no longer exists.',
        );
      }

      // Discoverable group summary.
      transaction.set(groupRef, {
        'courseId': cleanCourseId,
        'name': cleanName,
        'capacity': capacity,
        'memberCount': 1,
        'membershipVersion': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Private group information.
      transaction.set(detailsRef, {
        'ownerId': uid,
        'description': cleanDescription,
      });

      // Creator becomes the first member and owner.
      transaction.set(ownerRef, {
        'role': 'owner',
        'joinedAt': FieldValue.serverTimestamp(),
      });
    });

    return groupRef.id;
  }

  // ----------------------------------------
  // Join group
  // ----------------------------------------

  Future<MembershipResult> joinGroup(String groupId) async {
    final uid = _uid;
    final groupRef = _groups.doc(groupId);
    final memberRef = _member(groupId, uid);
    final operationRef = _operation(groupId);

    return _firestore.runTransaction<MembershipResult>((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);
      final memberSnapshot = await transaction.get(memberRef);

      final data = groupSnapshot.data();

      if (data == null) {
        throw const GroupActionException('This group no longer exists.');
      }

      // Duplicate joins are harmless.
      if (memberSnapshot.exists) {
        return MembershipResult.alreadyMember;
      }

      final group = StudyGroup.fromMap(groupId, data);

      if (!group.isValid) {
        throw const GroupActionException('Invalid group information.');
      }

      if (group.isFull) {
        throw const GroupActionException('This group is full.');
      }

      final nextVersion = group.membershipVersion + 1;

      transaction.set(memberRef, {
        'role': 'member',
        'joinedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(groupRef, {
        'memberCount': group.memberCount + 1,
        'membershipVersion': nextVersion,
      });

      transaction.set(operationRef, {
        'targetUid': uid,
        'action': 'join',
        'version': nextVersion,
      });

      return MembershipResult.changed;
    });
  }

  // ----------------------------------------
  // Leave group
  // ----------------------------------------

  Future<MembershipResult> leaveGroup(String groupId) async {
    return _removeMembership(
      groupId: groupId,
      targetUid: _uid,
      ownerRemoval: false,
    );
  }

  // ----------------------------------------
  // Owner removes a member
  // ----------------------------------------

  Future<MembershipResult> removeMember({
    required String groupId,
    required String targetUid,
  }) async {
    if (targetUid.isEmpty || targetUid.contains('/')) {
      throw const GroupActionException('Invalid member ID.');
    }

    if (targetUid == _uid) {
      throw const GroupActionException('An owner cannot remove themselves.');
    }

    return _removeMembership(
      groupId: groupId,
      targetUid: targetUid,
      ownerRemoval: true,
    );
  }

  Future<MembershipResult> _removeMembership({
    required String groupId,
    required String targetUid,
    required bool ownerRemoval,
  }) async {
    final actorUid = _uid;

    final groupRef = _groups.doc(groupId);
    final actorRef = _member(groupId, actorUid);
    final targetRef = _member(groupId, targetUid);
    final operationRef = _operation(groupId);

    return _firestore.runTransaction<MembershipResult>((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);
      final actorSnapshot = await transaction.get(actorRef);

      final actorData = actorSnapshot.data();

      // Check permissions before reading another membership.
      if (ownerRemoval && actorData?['role'] != 'owner') {
        throw const GroupActionException(
          'Only the group owner can remove members.',
        );
      }

      if (!ownerRemoval && actorData == null) {
        return MembershipResult.notMember;
      }

      final targetSnapshot = actorUid == targetUid
          ? actorSnapshot
          : await transaction.get(targetRef);

      final groupData = groupSnapshot.data();
      final targetData = targetSnapshot.data();

      if (groupData == null) {
        throw const GroupActionException('This group no longer exists.');
      }

      if (targetData == null) {
        return MembershipResult.notMember;
      }

      if (targetData['role'] != 'member') {
        throw const GroupActionException(
          'The owner must transfer ownership before leaving.',
        );
      }

      final group = StudyGroup.fromMap(groupId, groupData);

      if (!group.isValid || group.memberCount <= 1) {
        throw const GroupActionException('Invalid membership count.');
      }

      final nextVersion = group.membershipVersion + 1;

      transaction.delete(targetRef);

      transaction.update(groupRef, {
        'memberCount': group.memberCount - 1,
        'membershipVersion': nextVersion,
      });

      transaction.set(operationRef, {
        'targetUid': targetUid,
        'action': 'remove',
        'version': nextVersion,
      });

      return MembershipResult.changed;
    });
  }

  // ----------------------------------------
  // Membership listeners
  // ----------------------------------------

  Stream<GroupMembership?> watchMyMembership(String groupId) {
    final uid = _uid;

    return _member(groupId, uid).snapshots().map((snapshot) {
      return _parseMembership(snapshot.id, snapshot.data());
    });
  }

  Stream<List<GroupMembership>> watchMembers(String groupId) {
    return _groups.doc(groupId).collection('members').limit(20).snapshots().map(
      (snapshot) {
        final members = snapshot.docs
            .map((doc) => _parseMembership(doc.id, doc.data()))
            .whereType<GroupMembership>()
            .toList();

        members.sort((a, b) {
          if (a.isOwner != b.isOwner) {
            return a.isOwner ? -1 : 1;
          }

          return a.userId.compareTo(b.userId);
        });

        return List.unmodifiable(members);
      },
    );
  }

  Stream<Map<String, dynamic>?> watchPrivateDetails(String groupId) {
    return _details(groupId).snapshots().map((snapshot) {
      final data = snapshot.data();

      return data == null ? null : Map<String, dynamic>.unmodifiable(data);
    });
  }

  static GroupMembership? _parseMembership(
    String uid,
    Map<String, dynamic>? data,
  ) {
    if (data == null) return null;

    final role = switch (data['role']) {
      'owner' => GroupRole.owner,
      'member' => GroupRole.member,
      _ => null,
    };

    if (role == null) return null;

    return GroupMembership(userId: uid, role: role);
  }
}
