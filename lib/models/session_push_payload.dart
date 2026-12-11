enum SessionPushType { proposed, accepted, revised }

class SessionPushPayload {
  final SessionPushType type;
  final String eventId;
  final String groupId;
  final String sessionId;
  final int sessionVersion;

  const SessionPushPayload({
    required this.type,
    required this.eventId,
    required this.groupId,
    required this.sessionId,
    required this.sessionVersion,
  });

  static bool isValidId(String value) {
    return RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(value);
  }

  bool get isValid =>
      isValidId(eventId) &&
      isValidId(groupId) &&
      isValidId(sessionId) &&
      sessionVersion >= 1 &&
      sessionVersion <= 2147483647;

  String get typeCode {
    return switch (type) {
      SessionPushType.proposed => 'SESSION_PROPOSED',

      SessionPushType.accepted => 'SESSION_ACCEPTED',

      SessionPushType.revised => 'SESSION_REVISED',
    };
  }

  // Use generic text instead of exposing
  // private group information.
  String get displayTitle {
    return switch (type) {
      SessionPushType.proposed => 'New study session',

      SessionPushType.accepted => 'Study session accepted',

      SessionPushType.revised => 'Study session updated',
    };
  }

  // Parse incoming FCM custom data.
  // Never assume the payload is trustworthy.
  static SessionPushPayload? fromData(Map<String, dynamic> data) {
    final type = switch (data['type']) {
      'SESSION_PROPOSED' => SessionPushType.proposed,

      'SESSION_ACCEPTED' => SessionPushType.accepted,

      'SESSION_REVISED' => SessionPushType.revised,

      _ => null,
    };

    final eventId = data['eventId'];
    final groupId = data['groupId'];
    final sessionId = data['sessionId'];
    final rawVersion = data['sessionVersion'];

    if (type == null ||
        eventId is! String ||
        groupId is! String ||
        sessionId is! String ||
        rawVersion is! String) {
      return null;
    }

    if (!RegExp(r'^[1-9][0-9]{0,9}$').hasMatch(rawVersion)) {
      return null;
    }

    final version = int.tryParse(rawVersion);

    if (version == null) {
      return null;
    }

    final payload = SessionPushPayload(
      type: type,
      eventId: eventId,
      groupId: groupId,
      sessionId: sessionId,
      sessionVersion: version,
    );

    return payload.isValid ? payload : null;
  }

  // Convert the payload into FCM-compatible data.
  Map<String, String> toData() {
    return {
      'type': typeCode,
      'eventId': eventId,
      'groupId': groupId,
      'sessionId': sessionId,
      'sessionVersion': sessionVersion.toString(),
    };
  }
}
