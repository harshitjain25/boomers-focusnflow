import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_session.dart';

enum SessionAccess { member, nonMember, unverified }

enum SessionRequestStatus { pending, applied, rejected }

// ============================================
// Session request result
// ============================================

class SessionRequestResult {
  final String requestId;
  final SessionRequestStatus status;
  final String resultCode;

  const SessionRequestResult({
    required this.requestId,
    required this.status,
    required this.resultCode,
  });

  bool get isPending => status == SessionRequestStatus.pending;

  String get message {
    switch (resultCode) {
      case 'SESSION_CREATED':
        return 'Study session proposed successfully.';

      case 'SESSION_ACCEPTED':
        return 'Session accepted. Your time is reserved.';

      case 'SESSION_REVISED':
        return 'Session revised. Members must accept again.';

      case 'ALREADY_ACCEPTED':
        return 'You have already accepted this session.';

      case 'TIME_CONFLICT':
        return 'This session conflicts with another '
            'accepted study session in your schedule.';

      case 'STALE_VERSION':
        return 'This session has changed. '
            'Review the latest version.';

      case 'NOT_A_MEMBER':
        return 'You are no longer a member of this group.';

      case 'NOT_PROPOSER':
        return 'Only the session proposer can revise it.';

      case 'SESSION_ALREADY_STARTED':
        return 'This session has already started.';

      case 'SESSION_FULL':
        return 'This session has reached its attendee limit.';

      case 'CALENDAR_LIMIT':
        return 'Your calendar has reached its reservation limit.';

      case 'INVALID_PROPOSAL':
      case 'INVALID_REVISION':
      case 'INVALID_REQUEST':
        return 'The session information is invalid.';

      case 'SESSION_NOT_FOUND':
        return 'This session is no longer available.';

      case 'PERMISSION_DENIED':
        return 'You do not have permission for this action.';

      case 'PENDING':
        return 'Request submitted or awaiting confirmation. '
            'Check its status before trying again.';

      default:
        return 'Request result: $resultCode';
    }
  }
}

// ============================================
// Session snapshot
// ============================================

class SessionSnapshot {
  final List<StudySession> sessions;
  final bool isFromCache;
  final bool hasPendingWrites;

  SessionSnapshot({
    required List<StudySession> sessions,
    required this.isFromCache,
    required this.hasPendingWrites,
  }) : sessions = List.unmodifiable(sessions);
}

// ============================================
// Custom exception
// ============================================

class SessionActionException implements Exception {
  final String message;

  const SessionActionException(this.message);

  @override
  String toString() => message;
}

// ============================================
// Study Session Service
// ============================================

class StudySessionService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StudySessionService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // Scheduling is available only in the demo environment.
  bool get isAvailable =>
      _firestore.app.options.projectId == 'demo-focusnflow' &&
      _auth.app.name == _firestore.app.name;

  String get _uid {
    final uid = currentUserId;

    if (uid == null) {
      throw const SessionActionException('Please sign in first.');
    }

    return uid;
  }

  void _requireDemo() {
    if (!isAvailable) {
      throw const SessionActionException(
        'Study session scheduling is available '
        'only in the local emulator demo.',
      );
    }
  }

  Stream<String?> watchAuthUserId() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  // ============================================
  // Firestore references
  // ============================================

  DocumentReference<Map<String, dynamic>> _group(String groupId) {
    return _firestore.collection('groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _requests(String groupId) {
    return _group(groupId).collection('sessionRequests');
  }

  DocumentReference<Map<String, dynamic>> _membership(
    String groupId,
    String uid,
  ) {
    return _group(groupId).collection('members').doc(uid);
  }

  bool _validRole(Map<String, dynamic>? data) {
    return data?['role'] == 'owner' || data?['role'] == 'member';
  }

  // ============================================
  // Verify group membership
  // ============================================

  Stream<SessionAccess> watchAccess(String groupId) {
    _requireDemo();

    final uid = _uid;

    return _membership(
      groupId,
      uid,
    ).snapshots(includeMetadataChanges: true).map((snapshot) {
      // Never trust cached or pending membership data.
      if (currentUserId != uid ||
          snapshot.metadata.isFromCache ||
          snapshot.metadata.hasPendingWrites) {
        return SessionAccess.unverified;
      }

      if (!snapshot.exists) {
        return SessionAccess.nonMember;
      }

      return _validRole(snapshot.data())
          ? SessionAccess.member
          : SessionAccess.unverified;
    });
  }

  // ============================================
  // Watch upcoming study sessions
  // ============================================

  Stream<SessionSnapshot> watchSessions(String groupId) {
    _requireDemo();

    final uid = _uid;

    return _group(groupId)
        .collection('sessions')
        .where(
          'startAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime.now().toUtc()),
        )
        .orderBy('startAt')
        .limit(100)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          if (currentUserId != uid) {
            throw const SessionActionException(
              'Your sign-in session has changed.',
            );
          }

          final sessions = snapshot.docs
              .map((doc) => parseSession(doc.id, groupId, doc.data()))
              .whereType<StudySession>()
              .toList();

          // Stable ordering for identical start times.
          sessions.sort((a, b) {
            final result = a.startAt.compareTo(b.startAt);

            return result == 0 ? a.id.compareTo(b.id) : result;
          });

          return SessionSnapshot(
            sessions: sessions,
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          );
        });
  }

  // ============================================
  // Generate unique request ID
  // ============================================

  String newRequestId(String groupId) {
    _requireDemo();

    return _requests(groupId).doc().id;
  }

  // ============================================
  // Submit session scheduling request
  // ============================================

  Future<SessionRequestResult> submitRequest({
    required String groupId,
    required String requestId,
    required String action,
    required String sessionId,
    required int expectedVersion,
    String title = '',
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    _requireDemo();

    final uid = _uid;

    // Validate the operation.
    if (!['propose', 'accept', 'revise'].contains(action)) {
      throw const SessionActionException('Invalid scheduling action.');
    }

    // Validate request and session identifiers.
    final idPattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

    if (!idPattern.hasMatch(requestId) || !idPattern.hasMatch(sessionId)) {
      throw const SessionActionException(
        'Invalid request or session identifier.',
      );
    }

    // Validate session version.
    if (action == 'propose') {
      if (requestId != sessionId || expectedVersion != 0) {
        throw const SessionActionException('Invalid proposal version.');
      }
    } else if (expectedVersion < 1) {
      throw const SessionActionException('Invalid session version.');
    }

    final cleanTitle = title.trim();

    // Proposal and revision require title and times.
    if (action != 'accept') {
      if (!StudySession.isValidTitle(cleanTitle)) {
        throw const SessionActionException('Enter a valid session title.');
      }

      if (startAt == null ||
          endAt == null ||
          !StudySession.isValidTimeRange(startAt, endAt)) {
        throw const SessionActionException(
          'Session duration must be 15 minutes to 3 hours.',
        );
      }

      final now = DateTime.now().toUtc();

      if (!startAt.isAfter(now) ||
          endAt.isAfter(now.add(const Duration(days: 30)))) {
        throw const SessionActionException(
          'Choose a future session within the next 30 days.',
        );
      }
    }

    // ==========================================
    // Corrected membership verification
    // ==========================================
    // This declaration belongs inside the method
    // body, not inside the named parameters.

    late final DocumentSnapshot<Map<String, dynamic>> membership;

    try {
      membership = await _membership(groupId, uid)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      throw const SessionActionException(
        'Unable to verify membership. '
        'Check your connection.',
      );
    } on FirebaseException {
      throw const SessionActionException(
        'Unable to verify your group membership.',
      );
    }

    // Require verified server data.
    if (membership.metadata.isFromCache ||
        membership.metadata.hasPendingWrites) {
      throw const SessionActionException(
        'Your membership could not be confirmed.',
      );
    }

    // Verify that the user remains a member.
    if (!membership.exists || !_validRole(membership.data())) {
      throw const SessionActionException('You must be a current group member.');
    }

    // Ensure the signed-in account has not changed.
    if (currentUserId != uid) {
      throw const SessionActionException('Your sign-in session has changed.');
    }

    final ref = _requests(groupId).doc(requestId);

    // ==========================================
    // Create the request document
    // ==========================================

    try {
      await ref
          .set({
            'actorId': uid,
            'action': action,
            'sessionId': sessionId,
            'expectedVersion': expectedVersion,

            'title': action == 'accept' ? '' : cleanTitle,

            'startAt': action == 'accept'
                ? null
                : Timestamp.fromDate(startAt!.toUtc()),

            'endAt': action == 'accept'
                ? null
                : Timestamp.fromDate(endAt!.toUtc()),

            'status': 'pending',

            'requestedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 8));
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        return SessionRequestResult(
          requestId: requestId,
          status: SessionRequestStatus.rejected,
          resultCode: 'PERMISSION_DENIED',
        );
      }

      return pendingResult(requestId);
    } catch (_) {
      // A timed-out write may still complete later.
      // Preserve the original request ID.
      return pendingResult(requestId);
    }

    // ==========================================
    // Poll Cloud Function processing result
    // ==========================================

    for (var attempt = 0; attempt < 15; attempt++) {
      if (currentUserId != uid) {
        return pendingResult(requestId);
      }

      final result = await checkRequest(groupId: groupId, requestId: requestId);

      if (!result.isPending) {
        return result;
      }

      await Future<void>.delayed(const Duration(milliseconds: 400));
    }

    return pendingResult(requestId);
  }

  // ============================================
  // Check existing request status
  // ============================================

  Future<SessionRequestResult> checkRequest({
    required String groupId,
    required String requestId,
  }) async {
    _requireDemo();

    final uid = _uid;

    try {
      final snapshot = await _requests(groupId)
          .doc(requestId)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 2));

      final data = snapshot.data();

      if (currentUserId != uid ||
          snapshot.metadata.isFromCache ||
          snapshot.metadata.hasPendingWrites ||
          data == null ||
          data['actorId'] != uid) {
        return pendingResult(requestId);
      }

      return parseResult(requestId, data);
    } catch (_) {
      return pendingResult(requestId);
    }
  }

  // ============================================
  // Create pending result
  // ============================================

  static SessionRequestResult pendingResult(String id) {
    return SessionRequestResult(
      requestId: id,
      status: SessionRequestStatus.pending,
      resultCode: 'PENDING',
    );
  }

  // ============================================
  // Parse Cloud Function result
  // ============================================

  static SessionRequestResult parseResult(
    String id,
    Map<String, dynamic> data,
  ) {
    final code = data['resultCode'];

    if (code is! String) {
      return pendingResult(id);
    }

    if (data['status'] == 'applied') {
      return SessionRequestResult(
        requestId: id,
        status: SessionRequestStatus.applied,
        resultCode: code,
      );
    }

    if (data['status'] == 'rejected') {
      return SessionRequestResult(
        requestId: id,
        status: SessionRequestStatus.rejected,
        resultCode: code,
      );
    }

    return pendingResult(id);
  }

  // ============================================
  // Parse Firestore session document
  // ============================================

  static StudySession? parseSession(
    String id,
    String groupId,
    Map<String, dynamic> data,
  ) {
    final proposerId = data['proposerId'];
    final title = data['title'];
    final startAt = data['startAt'];
    final endAt = data['endAt'];
    final version = data['version'];
    final acceptedIds = data['acceptedIds'];

    // Validate Firestore field types.
    if (data['groupId'] != groupId ||
        proposerId is! String ||
        title is! String ||
        startAt is! Timestamp ||
        endAt is! Timestamp ||
        version is! int ||
        acceptedIds is! List ||
        acceptedIds.any((value) => value is! String)) {
      return null;
    }

    final session = StudySession(
      id: id,
      groupId: groupId,
      proposerId: proposerId,
      title: title,

      // Normalize timestamps to UTC.
      startAt: startAt.toDate().toUtc(),
      endAt: endAt.toDate().toUtc(),

      version: version,
      acceptedIds: acceptedIds.cast<String>(),
    );

    return session.isValid ? session : null;
  }
}
