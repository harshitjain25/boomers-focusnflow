import 'package:cloud_firestore/cloud_firestore.dart';

enum SessionNotificationType { proposed, accepted, revised }

class SessionNotification {
  final String id;
  final String groupId;
  final String sessionId;
  final String recipientId;
  final String actorId;

  final SessionNotificationType type;

  final String title;
  final String body;
  final String sessionTitle;

  final int sessionVersion;

  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime? readAt;

  const SessionNotification({
    required this.id,
    required this.groupId,
    required this.sessionId,
    required this.recipientId,
    required this.actorId,
    required this.type,
    required this.title,
    required this.body,
    required this.sessionTitle,
    required this.sessionVersion,
    required this.occurredAt,
    required this.createdAt,
    this.readAt,
  });

  bool get isUnread => readAt == null;

  bool get isValid =>
      id.isNotEmpty &&
      groupId.isNotEmpty &&
      sessionId.isNotEmpty &&
      recipientId.isNotEmpty &&
      actorId.isNotEmpty &&
      recipientId != actorId &&
      title.trim().isNotEmpty &&
      body.trim().isNotEmpty &&
      sessionTitle.trim().isNotEmpty &&
      sessionVersion >= 1;

  // Convert the backend notification type.
  static SessionNotificationType? parseType(dynamic value) {
    switch (value) {
      case 'SESSION_PROPOSED':
        return SessionNotificationType.proposed;

      case 'SESSION_ACCEPTED':
        return SessionNotificationType.accepted;

      case 'SESSION_REVISED':
        return SessionNotificationType.revised;

      default:
        return null;
    }
  }

  // Parse and validate a server-generated notification.
  static SessionNotification? fromMap(String id, Map<String, dynamic> data) {
    final groupId = data['groupId'];
    final sessionId = data['sessionId'];
    final recipientId = data['recipientId'];
    final actorId = data['actorId'];

    final type = parseType(data['type']);

    final title = data['title'];
    final body = data['body'];
    final sessionTitle = data['sessionTitle'];
    final version = data['sessionVersion'];

    final occurredAt = data['occurredAt'];
    final createdAt = data['createdAt'];
    final readAt = data['readAt'];

    if (data['notificationId'] != id ||
        groupId is! String ||
        sessionId is! String ||
        recipientId is! String ||
        actorId is! String ||
        type == null ||
        title is! String ||
        body is! String ||
        sessionTitle is! String ||
        version is! int ||
        occurredAt is! Timestamp ||
        createdAt is! Timestamp ||
        (readAt != null && readAt is! Timestamp)) {
      return null;
    }

    final notification = SessionNotification(
      id: id,
      groupId: groupId,
      sessionId: sessionId,
      recipientId: recipientId,
      actorId: actorId,

      type: type,

      title: title,
      body: body,
      sessionTitle: sessionTitle,

      sessionVersion: version,

      // Keep internal timestamps in UTC.
      occurredAt: occurredAt.toDate().toUtc(),
      createdAt: createdAt.toDate().toUtc(),

      readAt: readAt is Timestamp ? readAt.toDate().toUtc() : null,
    );

    return notification.isValid ? notification : null;
  }

  // Sort newest event first.
  // Use the ID to resolve identical event times.
  static int compareNewestFirst(SessionNotification a, SessionNotification b) {
    final timeComparison = b.occurredAt.compareTo(a.occurredAt);

    if (timeComparison != 0) {
      return timeComparison;
    }

    return b.id.compareTo(a.id);
  }
}
