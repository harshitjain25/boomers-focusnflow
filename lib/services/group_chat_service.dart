import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/chat_attachment.dart';
import '../models/chat_message.dart';

enum ChatAccess { member, nonMember, unverified }

class ChatActionException implements Exception {
  final String message;

  const ChatActionException(this.message);

  @override
  String toString() => message;
}

class ChatSnapshot {
  final List<ChatMessage> messages;
  final bool isFromCache;
  final bool hasPendingWrites;

  ChatSnapshot({
    required List<ChatMessage> messages,
    required this.isFromCache,
    required this.hasPendingWrites,
  }) : messages = List.unmodifiable(messages);
}

class GroupChatService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const int pageSize = 50;
  String? get currentUserId => _auth.currentUser?.uid;

  Stream<String?> watchAuthUserId() {
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  GroupChatService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw const ChatActionException('Please sign in first.');
    }

    return user.uid;
  }

  void _validateId(String id) {
    if (id.trim().isEmpty || id.contains('/')) {
      throw const ChatActionException('Invalid document ID.');
    }
  }

  DocumentReference<Map<String, dynamic>> _group(String groupId) {
    _validateId(groupId);

    return _firestore.collection('groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _messages(String groupId) {
    return _group(groupId).collection('messages');
  }

  // ---------------------------------------
  // Verify current group membership.
  // ---------------------------------------

  Stream<ChatAccess> watchAccess(String groupId) {
    final uid = _uid;

    return _group(groupId)
        .collection('members')
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          if (_auth.currentUser?.uid != uid) {
            return ChatAccess.unverified;
          }

          if (snapshot.metadata.isFromCache ||
              snapshot.metadata.hasPendingWrites) {
            return ChatAccess.unverified;
          }

          if (!snapshot.exists) {
            return ChatAccess.nonMember;
          }

          final role = snapshot.data()?['role'];

          if (role == 'owner' || role == 'member') {
            return ChatAccess.member;
          }

          return ChatAccess.unverified;
        });
  }

  // ---------------------------------------
  // Listen for real-time messages.
  // ---------------------------------------

  Stream<ChatSnapshot> watchMessages(String groupId, {int limit = pageSize}) {
    final uid = _uid;
    final safeLimit = limit.clamp(1, 200).toInt();

    return _messages(groupId)
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(safeLimit)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          if (_auth.currentUser?.uid != uid) {
            throw const ChatActionException(
              'Your sign-in session has changed.',
            );
          }

          final messages = snapshot.docs
              .map(
                (doc) => parseMessage(
                  doc.id,
                  doc.data(),
                  hasPendingWrites: doc.metadata.hasPendingWrites,
                ),
              )
              .whereType<ChatMessage>()
              .toList();

          messages.sort(ChatMessage.compareChronologically);

          return ChatSnapshot(
            messages: messages,
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          );
        });
  }

  // Generate the ID before sending so the UI can track
  // a specific outgoing message.
  String newMessageId(String groupId) {
    return _messages(groupId).doc().id;
  }

  // ---------------------------------------
  // Send a message.
  // ---------------------------------------

  Future<void> sendMessage({
    required String groupId,
    required String messageId,
    required String text,
  }) async {
    final uid = _uid;
    final cleanText = text.trim();

    _validateId(messageId);

    if (!ChatMessage.isValidText(cleanText)) {
      throw const ChatActionException(
        'Enter a message between 1 and 1000 characters.',
      );
    }

    // Firebase queues this write locally if connectivity
    // is interrupted. The Future represents completion,
    // not merely the local pending state.
    await _messages(groupId).doc(messageId).set({
      'senderId': uid,
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
      'clientCreatedAt': Timestamp.fromDate(DateTime.now()),
      'isDeleted': false,
      'deletedAt': null,
    });
  }

  // ---------------------------------------
  // Soft-delete a message.
  // ---------------------------------------

  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
  }) async {
    _validateId(messageId);

    await _messages(groupId).doc(messageId).update({
      'text': '',
      'isDeleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------
  // Convert Firestore documents to models.
  // ---------------------------------------

  static ChatMessage? parseMessage(
    String id,
    Map<String, dynamic> data, {
    bool hasPendingWrites = false,
  }) {
    final senderId = data['senderId'];
    final text = data['text'];
    final createdAt = data['createdAt'];
    final clientCreatedAt = data['clientCreatedAt'];
    final isDeleted = data['isDeleted'];
    final deletedAt = data['deletedAt'];

    // Validate required Firestore fields.
    if (senderId is! String ||
        text is! String ||
        clientCreatedAt is! Timestamp ||
        isDeleted is! bool) {
      return null;
    }

    // Validate optional timestamp fields.
    if (createdAt != null && createdAt is! Timestamp) {
      return null;
    }

    if (deletedAt != null && deletedAt is! Timestamp) {
      return null;
    }

    // Normalize all timestamps to UTC.
    final message = ChatMessage(
      id: id,
      senderId: senderId,
      text: text,
      createdAt: createdAt is Timestamp ? createdAt.toDate().toUtc() : null,
      clientCreatedAt: clientCreatedAt.toDate().toUtc(),
      isDeleted: isDeleted,
      deletedAt: deletedAt is Timestamp ? deletedAt.toDate().toUtc() : null,
      hasPendingWrites: hasPendingWrites,
      attachment: ChatAttachment.fromMessageMap(data),
    );

    return message.isValid ? message : null;
  }
}
