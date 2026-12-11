import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/chat_attachment.dart';

void main() {
  const path =
      'groups/group_001/chatImages/'
      'student_001/message_001';

  Map<String, dynamic> sampleData() {
    return {
      'type': 'image',
      'isDeleted': false,
      'imagePath': path,
      'imageContentType': 'image/png',
      'imageSize': 1024,
    };
  }

  test('Valid attachment metadata is parsed', () {
    final attachment = ChatAttachment.fromMessageMap(sampleData());

    expect(attachment, isNotNull);
    expect(attachment!.path, path);
    expect(attachment.contentType, 'image/png');
    expect(attachment.size, 1024);
    expect(attachment.formattedSize, '1.0 KB');
    expect(attachment.isValid, isTrue);
  });

  test('File size boundary is enforced', () {
    expect(ChatAttachment.isValidSize(0), isFalse);

    expect(ChatAttachment.isValidSize(-1), isFalse);

    expect(ChatAttachment.isValidSize(1), isTrue);

    expect(ChatAttachment.isValidSize(5 * 1024 * 1024), isTrue);

    expect(ChatAttachment.isValidSize(5 * 1024 * 1024 + 1), isFalse);
  });

  test('PNG signature is recognized', () {
    final bytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
    ]);

    expect(ChatAttachment.detectContentType(bytes), 'image/png');
  });

  test('JPEG signature is recognized', () {
    final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00]);

    expect(ChatAttachment.detectContentType(bytes), 'image/jpeg');
  });

  test('Unsupported file signatures are rejected', () {
    final pdf = Uint8List.fromList('%PDF-1.7'.codeUnits);

    expect(ChatAttachment.detectContentType(pdf), isNull);

    expect(ChatAttachment.detectContentType(Uint8List(0)), isNull);
  });

  test('Invalid attachment metadata is rejected', () {
    final invalidType = sampleData();

    invalidType['imageContentType'] = 'application/pdf';

    expect(ChatAttachment.fromMessageMap(invalidType), isNull);

    final oversized = sampleData();

    oversized['imageSize'] = ChatAttachment.maximumSize + 1;

    expect(ChatAttachment.fromMessageMap(oversized), isNull);

    final invalidSize = sampleData();

    invalidSize['imageSize'] = '1024';

    expect(ChatAttachment.fromMessageMap(invalidSize), isNull);
  });

  test('Deleted images and text messages have no attachment', () {
    final deleted = sampleData();

    deleted['isDeleted'] = true;

    expect(ChatAttachment.fromMessageMap(deleted), isNull);

    final text = sampleData();

    text['type'] = 'text';

    expect(ChatAttachment.fromMessageMap(text), isNull);

    expect(
      ChatAttachment.fromMessageMap({'text': 'Existing legacy message'}),
      isNull,
    );
  });

  test('Attachment paths cannot reference another message', () {
    final attachment = ChatAttachment.fromMessageMap(sampleData())!;

    expect(
      ChatAttachment.buildPath(
        groupId: 'group_001',
        senderId: 'student_001',
        messageId: 'message_001',
      ),
      path,
    );

    expect(
      attachment.belongsTo(
        groupId: 'group_001',
        senderId: 'student_001',
        messageId: 'message_001',
      ),
      isTrue,
    );

    expect(
      attachment.belongsTo(
        groupId: 'another_group',
        senderId: 'student_001',
        messageId: 'message_001',
      ),
      isFalse,
    );

    expect(
      attachment.belongsTo(
        groupId: 'group_001',
        senderId: 'another_student',
        messageId: 'message_001',
      ),
      isFalse,
    );

    expect(
      attachment.belongsTo(
        groupId: 'group_001',
        senderId: 'student_001',
        messageId: 'another_message',
      ),
      isFalse,
    );

    expect(
      () => ChatAttachment.buildPath(
        groupId: '../invalid',
        senderId: 'student_001',
        messageId: 'message_001',
      ),
      throwsArgumentError,
    );
  });
}
