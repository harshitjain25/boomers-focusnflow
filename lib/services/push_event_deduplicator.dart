import 'dart:collection';

import '../models/session_push_payload.dart';

enum PushInteraction { received, opened }

class PushEventDeduplicator {
  final int maximumEvents;

  final LinkedHashSet<String> _processed = LinkedHashSet<String>();

  PushEventDeduplicator({this.maximumEvents = 200}) {
    if (maximumEvents < 1) {
      throw ArgumentError('maximumEvents must be positive.');
    }
  }

  int get processedCount => _processed.length;

  // Return true only when this interaction
  // has not already been handled.
  bool accept(SessionPushPayload payload, PushInteraction interaction) {
    if (!payload.isValid) {
      return false;
    }

    final key = '${interaction.name}:${payload.eventId}';

    if (!_processed.add(key)) {
      return false;
    }

    // Keep memory usage bounded.
    while (_processed.length > maximumEvents) {
      _processed.remove(_processed.first);
    }

    return true;
  }

  bool hasProcessed(SessionPushPayload payload, PushInteraction interaction) {
    return _processed.contains('${interaction.name}:${payload.eventId}');
  }

  // Call when changing the authenticated user.
  void clear() {
    _processed.clear();
  }
}
