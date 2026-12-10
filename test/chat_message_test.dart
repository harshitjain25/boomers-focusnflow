import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/chat_message.dart';
import 'package:focus_n_flow/services/group_chat_service.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 19);

  ChatMessage createMessage({
    String id = 'message_001',
    String senderId = 'student_001',
    String text = 'Hello everyone!',
    DateTime? createdAt,
    bool pending = false,
    bool deleted = false,
    DateTime? deletedAt,
  }) {
    return ChatMessage(
      id: id,
      senderId: senderId,
      text: text,
      createdAt: createdAt,
      clientCreatedAt: now,
      hasPendingWrites: pending,
      isDeleted: deleted,
      deletedAt: deletedAt,
    );
  }

  group('Chat message tests', () {
    // Test 1
    test('Valid message passes validation', () {
      final message = createMessage(createdAt: now);

      expect(message.isValid, isTrue);
      expect(message.deliveryStatus, MessageDeliveryStatus.sent);
    });

    // Test 2
    test('Empty and whitespace messages are rejected', () {
      expect(ChatMessage.isValidText(''), isFalse);
      expect(ChatMessage.isValidText('   '), isFalse);
      expect(ChatMessage.isValidText('\n\t'), isFalse);
    });

    // Test 3
    test('Maximum message length is accepted', () {
      final text = List.filled(1000, 'A').join();

      expect(ChatMessage.isValidText(text), isTrue);
    });

    // Test 4
    test('Oversized message is rejected', () {
      final text = List.filled(1001, 'A').join();

      expect(ChatMessage.isValidText(text), isFalse);
    });

    // Test 5
    test('Pending message can have no server timestamp', () {
      final message = createMessage(pending: true);

      expect(message.isValid, isTrue);

      expect(message.deliveryStatus, MessageDeliveryStatus.pending);

      expect(message.displayTime, now);
    });

    // Test 6
    test('Confirmed message requires server timestamp', () {
      final message = createMessage();

      expect(message.isValid, isFalse);
    });

    // Test 7
    test('Deleted message displays placeholder', () {
      final message = createMessage(
        text: '',
        createdAt: now,
        deleted: true,
        deletedAt: now,
      );

      expect(message.isValid, isTrue);
      expect(message.displayText, 'This message was deleted.');

      expect(message.canDelete('student_001'), isFalse);
    });

    // Test 8
    test('Only sender can delete confirmed message', () {
      final message = createMessage(createdAt: now);

      expect(message.canDelete('student_001'), isTrue);

      expect(message.canDelete('student_002'), isFalse);
    });

    // Test 9
    test('Same timestamps are ordered by message ID', () {
      final messages = [
        createMessage(id: 'message_b', createdAt: now),
        createMessage(id: 'message_a', createdAt: now),
      ];

      messages.sort(ChatMessage.compareChronologically);

      expect(messages.first.id, 'message_a');
      expect(messages.last.id, 'message_b');
    });

    // Test 10
    test('Pending messages appear after confirmed history', () {
      final messages = [
        createMessage(id: 'pending', pending: true),
        createMessage(id: 'confirmed', createdAt: now),
      ];

      messages.sort(ChatMessage.compareChronologically);

      expect(messages.first.id, 'confirmed');
      expect(messages.last.id, 'pending');
    });
  });

  group('Firestore message parsing tests', () {
    // Test 11
    test('Valid Firestore document is parsed correctly', () {
      final message = GroupChatService.parseMessage('message_001', {
        'senderId': 'student_001',
        'text': 'Hello!',
        'createdAt': Timestamp.fromDate(now),
        'clientCreatedAt': Timestamp.fromDate(now),
        'isDeleted': false,
        'deletedAt': null,
      });

      expect(message, isNotNull);
      expect(message!.senderId, 'student_001');
      expect(message.text, 'Hello!');
      expect(message.createdAt, now);
    });

    // Test 12
    test('Malformed Firestore message is rejected', () {
      final message = GroupChatService.parseMessage('message_001', {
        'senderId': 'student_001',
        'text': 123,
        'createdAt': 'invalid',
      });

      expect(message, isNull);
    });
  });
}
