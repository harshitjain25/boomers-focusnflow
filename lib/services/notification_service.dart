import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/session_notification.dart';
import 'study_session_service.dart';

class NotificationSnapshot {
  final List<SessionNotification> notifications;
  final bool isFromCache;
  final bool hasPendingWrites;

  NotificationSnapshot({
    required List<SessionNotification> notifications,
    required this.isFromCache,
    required this.hasPendingWrites,
  }) : notifications = List.unmodifiable(notifications);

  int get unreadCount =>
      notifications.where((notification) => notification.isUnread).length;
}

class NotificationActionException implements Exception {
  final String message;

  const NotificationActionException(this.message);

  @override
  String toString() => message;
}

class NotificationService {
  static const int pageSize = 100;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  NotificationService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // Notifications currently run only in the demo.
  bool get isAvailable =>
      _firestore.app.options.projectId == 'demo-focusnflow' &&
      _auth.app.name == _firestore.app.name;

  String get _uid {
    final uid = currentUserId;

    if (uid == null) {
      throw const NotificationActionException('Please sign in first.');
    }

    return uid;
  }

  void _requireDemo() {
    if (!isAvailable) {
      throw const NotificationActionException(
        'Notifications are available only '
        'in the local emulator demo.',
      );
    }
  }

  // Watch account changes.
  Stream<String?> watchAuthUserId() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  // Reuse the existing membership verification.
  Stream<SessionAccess> watchAccess(String groupId) {
    _requireDemo();

    return StudySessionService(
      firestore: _firestore,
      auth: _auth,
    ).watchAccess(groupId);
  }

  DocumentReference<Map<String, dynamic>> _group(String groupId) {
    return _firestore.collection('groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _inbox(String groupId, String uid) {
    return _group(groupId)
        .collection('sessionInboxes')
        .doc(uid)
        .collection('items');
  }

  // ============================================
  // Real-time notification inbox
  // ============================================

  Stream<NotificationSnapshot> watchInbox(String groupId) {
    _requireDemo();

    final uid = _uid;

    return _inbox(groupId, uid)
        .orderBy('occurredAt', descending: true)
        .limit(pageSize)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          if (currentUserId != uid) {
            throw const NotificationActionException(
              'Your sign-in session has changed.',
            );
          }

          final notifications = snapshot.docs
              .map(
                (document) =>
                    SessionNotification.fromMap(document.id, document.data()),
              )
              .whereType<SessionNotification>()
              .where(
                (notification) =>
                    notification.recipientId == uid &&
                    notification.groupId == groupId,
              )
              .toList();

          notifications.sort(SessionNotification.compareNewestFirst);

          return NotificationSnapshot(
            notifications: notifications,

            isFromCache: snapshot.metadata.isFromCache,

            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          );
        });
  }

  // ============================================
  // Mark one notification as read
  // ============================================

  Future<void> markRead({
    required String groupId,
    required String notificationId,
  }) async {
    _requireDemo();

    final uid = _uid;

    if (notificationId.isEmpty || notificationId.contains('/')) {
      throw const NotificationActionException(
        'Invalid notification identifier.',
      );
    }

    final membershipRef = _group(groupId).collection('members').doc(uid);

    final notificationRef = _inbox(groupId, uid).doc(notificationId);

    try {
      await _firestore.runTransaction<void>((transaction) async {
        // Verify membership in the same transaction.
        final membership = await transaction.get(membershipRef);

        final role = membership.data()?['role'];

        if (!membership.exists || (role != 'owner' && role != 'member')) {
          throw const NotificationActionException(
            'You are no longer a group member.',
          );
        }

        final notification = await transaction.get(notificationRef);

        final data = notification.data();

        if (data == null ||
            data['recipientId'] != uid ||
            data['groupId'] != groupId) {
          throw const NotificationActionException(
            'Notification is unavailable.',
          );
        }

        if (currentUserId != uid) {
          throw const NotificationActionException(
            'Your sign-in session has changed.',
          );
        }

        // Already read: treat as successful.
        if (data['readAt'] != null) return;

        // Modify only the permitted readAt field.
        transaction.update(notificationRef, {
          'readAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw const NotificationActionException(
          'You no longer have permission '
          'to update this notification.',
        );
      }

      throw const NotificationActionException(
        'Unable to mark the notification as read. '
        'Check your connection.',
      );
    }
  }
}
