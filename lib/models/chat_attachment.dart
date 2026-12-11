import 'dart:typed_data';

class ChatAttachment {
  static const int maximumSize = 5 * 1024 * 1024;

  static const List<String> allowedContentTypes = ['image/jpeg', 'image/png'];

  final String path;
  final String contentType;
  final int size;

  const ChatAttachment({
    required this.path,
    required this.contentType,
    required this.size,
  });

  double get sizeInKB => size / 1024;

  double get sizeInMB => size / (1024 * 1024);

  String get formattedSize {
    if (size < 1024 * 1024) {
      return '${sizeInKB.toStringAsFixed(1)} KB';
    }

    return '${sizeInMB.toStringAsFixed(1)} MB';
  }

  bool get isValid =>
      path.isNotEmpty &&
      allowedContentTypes.contains(contentType) &&
      isValidSize(size);

  static bool isValidSize(int size) {
    return size > 0 && size <= maximumSize;
  }

  static bool isValidId(String id) {
    return RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(id);
  }

  // Build a deterministic, group-specific path.
  static String buildPath({
    required String groupId,
    required String senderId,
    required String messageId,
  }) {
    if (!isValidId(groupId) || !isValidId(senderId) || !isValidId(messageId)) {
      throw ArgumentError('Invalid attachment identifier.');
    }

    return 'groups/$groupId/chatImages/'
        '$senderId/$messageId';
  }

  bool belongsTo({
    required String groupId,
    required String senderId,
    required String messageId,
  }) {
    if (!isValidId(groupId) || !isValidId(senderId) || !isValidId(messageId)) {
      return false;
    }

    return path ==
        buildPath(groupId: groupId, senderId: senderId, messageId: messageId);
  }

  // Inspect the file signature instead of
  // trusting its extension or declared MIME type.
  static String? detectContentType(Uint8List bytes) {
    if (!isValidSize(bytes.length)) {
      return null;
    }

    const pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

    if (bytes.length > pngSignature.length) {
      var isPng = true;

      for (var i = 0; i < pngSignature.length; i++) {
        if (bytes[i] != pngSignature[i]) {
          isPng = false;
          break;
        }
      }

      if (isPng) {
        return 'image/png';
      }
    }

    // JPEG start-of-image signature.
    if (bytes.length > 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }

    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'imagePath': path,
      'imageContentType': contentType,
      'imageSize': size,
    };
  }

  // Parse attachment metadata from a chat document.
  static ChatAttachment? fromMessageMap(Map<String, dynamic> data) {
    if (data['type'] != 'image' || data['isDeleted'] != false) {
      return null;
    }

    final path = data['imagePath'];
    final contentType = data['imageContentType'];
    final size = data['imageSize'];

    if (path is! String || contentType is! String || size is! int) {
      return null;
    }

    final attachment = ChatAttachment(
      path: path,
      contentType: contentType,
      size: size,
    );

    return attachment.isValid ? attachment : null;
  }
}
