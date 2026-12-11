import 'chat_attachment.dart';

enum MessageDeliveryStatus { pending, sent }

class ChatMessage {
  final String id;
  final String senderId;
  final String text;

  final DateTime? createdAt;
  final DateTime clientCreatedAt;
  final ChatAttachment? attachment;

  final bool isDeleted;
  final DateTime? deletedAt;
  final bool hasPendingWrites;

  static const int maximumLength = 1000;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.clientCreatedAt,
    this.isDeleted = false,
    this.deletedAt,
    this.hasPendingWrites = false,
    this.attachment,
  });

  // Validate message content before sending.
  static bool isValidText(String text) {
    final cleanText = text.trim();

    return cleanText.isNotEmpty && cleanText.length <= maximumLength;
  }

  bool get hasImage => !isDeleted && attachment != null;
  bool get isValid {
    if (id.trim().isEmpty || senderId.trim().isEmpty) {
      return false;
    }

    if (createdAt == null && !hasPendingWrites) {
      return false;
    }

    if (isDeleted) {
      return text.isEmpty && (deletedAt != null || hasPendingWrites);
    }

    return isValidText(text) && deletedAt == null;
  }

  // Deleted content is replaced with a placeholder.
  String get displayText {
    return isDeleted ? 'This message was deleted.' : text;
  }

  MessageDeliveryStatus get deliveryStatus {
    return hasPendingWrites
        ? MessageDeliveryStatus.pending
        : MessageDeliveryStatus.sent;
  }

  bool isMine(String uid) {
    return senderId == uid;
  }

  bool canDelete(String uid) {
    return isValid && isMine(uid) && !isDeleted && !hasPendingWrites;
  }

  // Pending outgoing messages appear after confirmed history.
  // A pending deletion keeps its original position.
  bool get isPendingSend => hasPendingWrites && !isDeleted;

  DateTime get displayTime {
    return isPendingSend ? clientCreatedAt : createdAt ?? clientCreatedAt;
  }

  // Oldest messages first.
  static int compareChronologically(ChatMessage a, ChatMessage b) {
    if (a.isPendingSend != b.isPendingSend) {
      return a.isPendingSend ? 1 : -1;
    }

    final timeComparison = a.displayTime.compareTo(b.displayTime);

    if (timeComparison != 0) {
      return timeComparison;
    }

    // Deterministic ordering for identical timestamps.
    return a.id.compareTo(b.id);
  }
}
