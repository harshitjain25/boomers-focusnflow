import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/chat_message.dart';
import 'package:focus_n_flow/services/group_chat_service.dart';
import 'package:focus_n_flow/screens/group_chat_screen.dart';

class FakeGroupChatService implements GroupChatService {
  final authController = StreamController<String?>.broadcast();

  final accessController = StreamController<ChatAccess>.broadcast();

  final messagesController = StreamController<ChatSnapshot>.broadcast();

  String? uid = 'student_001';

  String? lastSentText;
  String? lastSentId;
  String? lastDeletedId;

  int sendCalls = 0;

  Completer<void>? sendCompletion;

  @override
  String? get currentUserId => uid;

  @override
  Stream<String?> watchAuthUserId() {
    return authController.stream;
  }

  @override
  Stream<ChatAccess> watchAccess(String groupId) {
    return accessController.stream;
  }

  @override
  Stream<ChatSnapshot> watchMessages(
    String groupId, {
    int limit = GroupChatService.pageSize,
  }) {
    return messagesController.stream;
  }

  @override
  String newMessageId(String groupId) {
    return 'outgoing_${sendCalls + 1}';
  }

  @override
  Future<void> sendMessage({
    required String groupId,
    required String messageId,
    required String text,
  }) {
    sendCalls++;

    lastSentText = text;
    lastSentId = messageId;

    sendCompletion = Completer<void>();

    return sendCompletion!.future;
  }

  @override
  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
  }) async {
    lastDeletedId = messageId;
  }

  void emitMessages(List<ChatMessage> messages, {bool cached = false}) {
    messagesController.add(
      ChatSnapshot(
        messages: messages,
        isFromCache: cached,
        hasPendingWrites: messages.any((message) => message.hasPendingWrites),
      ),
    );
  }

  void changeUser(String? newUid) {
    uid = newUid;
    authController.add(newUid);
  }

  Future<void> close() async {
    await authController.close();
    await accessController.close();
    await messagesController.close();
  }
}

void main() {
  final now = DateTime.utc(2026, 12, 9, 19);

  ChatMessage createMessage({
    String id = 'm1',
    String senderId = 'student_002',
    String text = 'Hello everyone!',
    bool deleted = false,
    bool pending = false,
  }) {
    return ChatMessage(
      id: id,
      senderId: senderId,
      text: deleted ? '' : text,
      createdAt: pending ? null : now,
      clientCreatedAt: now,
      isDeleted: deleted,
      deletedAt: deleted ? now : null,
      hasPendingWrites: pending,
    );
  }

  Future<void> loadScreen(
    WidgetTester tester,
    FakeGroupChatService service, {
    ChatAccess access = ChatAccess.member,
    List<ChatMessage> messages = const [],
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await service.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: GroupChatScreen(
          groupId: 'group_001',
          groupName: 'Computer Vision Study Group',
          service: service,
        ),
      ),
    );

    service.authController.add(service.uid);
    service.accessController.add(access);

    await tester.pump();

    if (access == ChatAccess.member) {
      service.emitMessages(messages);
      await tester.pump();
    }

    await tester.pumpAndSettle();
  }

  Future<void> enterAndSend(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);

    await tester.pump();

    await tester.tap(find.byTooltip('Send message'));

    await tester.pumpAndSettle();
  }

  group('Group Chat widget tests', () {
    // Test 1
    testWidgets('Verified member sees conversation', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(tester, service, messages: [createMessage()]);

      expect(find.text('Hello everyone!'), findsOneWidget);

      expect(find.text('Computer Vision Study Group'), findsOneWidget);

      expect(find.byType(TextField), findsOneWidget);
    });

    // Test 2
    testWidgets('Empty chat displays welcome message', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(tester, service);

      expect(
        find.text('No messages yet. Start the conversation!'),
        findsOneWidget,
      );
    });

    // Test 3
    testWidgets('Outgoing message is pending until confirmed', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(tester, service);

      await enterAndSend(tester, 'See you at the library.');

      expect(service.sendCalls, 1);

      expect(service.lastSentText, 'See you at the library.');

      expect(find.text('Pending'), findsOneWidget);

      // Simulate server acknowledgement.
      service.sendCompletion!.complete();

      service.emitMessages([
        createMessage(
          id: service.lastSentId!,
          senderId: 'student_001',
          text: 'See you at the library.',
        ),
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Pending'), findsNothing);
      expect(find.text('Sent'), findsOneWidget);

      // Ensure local and remote messages are not duplicated.
      expect(find.text('See you at the library.'), findsOneWidget);
    });

    // Test 4
    testWidgets('Rejected outgoing message displays Failed', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(tester, service);

      await enterAndSend(tester, 'This message will fail.');

      service.sendCompletion!.completeError(
        const ChatActionException('Permission denied'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Failed'), findsOneWidget);

      expect(find.text('Dismiss failed message'), findsOneWidget);

      await tester.tap(find.text('Dismiss failed message'));

      await tester.pumpAndSettle();

      expect(find.text('This message will fail.'), findsNothing);
    });

    // Test 5
    testWidgets('Deleted message displays placeholder', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(
        tester,
        service,
        messages: [createMessage(deleted: true)],
      );

      expect(find.text('This message was deleted.'), findsOneWidget);
    });

    // Test 6
    testWidgets('Only own confirmed message can be deleted', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(
        tester,
        service,
        messages: [
          createMessage(
            id: 'own_message',
            senderId: 'student_001',
            text: 'My message',
          ),
          createMessage(id: 'other_message', text: 'Another member message'),
        ],
      );

      expect(find.text('Delete message'), findsOneWidget);

      await tester.tap(find.text('Delete message'));

      await tester.pumpAndSettle();

      expect(find.text('Delete message?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(service.lastDeletedId, 'own_message');
    });

    // Test 7
    testWidgets('Previously verified member can queue offline message', (
      tester,
    ) async {
      final service = FakeGroupChatService();

      await loadScreen(
        tester,
        service,
        messages: [createMessage(text: 'Private chat history')],
      );

      service.accessController.add(ChatAccess.unverified);

      await tester.pumpAndSettle();

      expect(find.text('Private chat history'), findsNothing);

      await enterAndSend(tester, 'Offline message');

      expect(service.sendCalls, 1);

      expect(find.text('Offline message'), findsOneWidget);

      expect(find.text('Pending'), findsOneWidget);

      service.accessController.add(ChatAccess.member);

      await tester.pump();

      service.sendCompletion!.complete();

      service.emitMessages([
        createMessage(
          id: service.lastSentId!,
          senderId: 'student_001',
          text: 'Offline message',
        ),
      ]);

      await tester.pumpAndSettle();

      expect(find.text('Pending'), findsNothing);
      expect(find.text('Sent'), findsOneWidget);
    });

    // Test 8
    testWidgets('Initially unverified member cannot send', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(tester, service, access: ChatAccess.unverified);

      final field = tester.widget<TextField>(find.byType(TextField));

      expect(field.enabled, isFalse);

      expect(find.text('Connect to verify your membership.'), findsOneWidget);
    });

    // Test 9
    testWidgets('Membership removal hides history and composer', (
      tester,
    ) async {
      final service = FakeGroupChatService();

      await loadScreen(
        tester,
        service,
        messages: [createMessage(text: 'Private conversation')],
      );

      service.accessController.add(ChatAccess.nonMember);

      await tester.pumpAndSettle();

      expect(find.text('Private conversation'), findsNothing);

      expect(find.byType(TextField), findsNothing);

      expect(
        find.text('You no longer have access to this group chat.'),
        findsOneWidget,
      );
    });

    // Test 10
    testWidgets('Authentication change hides private chat', (tester) async {
      final service = FakeGroupChatService();

      await loadScreen(
        tester,
        service,
        messages: [createMessage(text: 'Private conversation')],
      );

      service.changeUser('different_user');

      await tester.pumpAndSettle();

      expect(find.text('Private conversation'), findsNothing);

      expect(find.byType(TextField), findsNothing);

      expect(find.text('Your sign-in session has changed.'), findsOneWidget);
    });
  });
}
