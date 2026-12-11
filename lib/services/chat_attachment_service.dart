import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/chat_attachment.dart';

class AttachmentActionException implements Exception {
  final String message;

  const AttachmentActionException(this.message);

  @override
  String toString() => message;
}

class ChatAttachmentService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;
  final ImagePicker _picker;

  ChatAttachmentService({
    required this._firestore,
    required this._auth,
    required this._storage,
    ImagePicker? picker,
  }) : _picker = picker ?? ImagePicker();

  String? get currentUserId => _auth.currentUser?.uid;

  // Keep attachment operations isolated from
  // the production Firebase project.
  bool get isAvailable =>
      _firestore.app.options.projectId == 'demo-focusnflow' &&
      _auth.app.name == _firestore.app.name &&
      _storage.app.name == _firestore.app.name &&
      _firestore.app.name == 'focusnflow-local';

  void _requireDemo() {
    if (!isAvailable) {
      throw const AttachmentActionException(
        'Image attachments are available only '
        'in the local emulator demo.',
      );
    }
  }

  String get _uid {
    final uid = currentUserId;

    if (uid == null) {
      throw const AttachmentActionException('Please sign in first.');
    }

    return uid;
  }

  DocumentReference<Map<String, dynamic>> _group(String groupId) {
    return _firestore.collection('groups').doc(groupId);
  }

  DocumentReference<Map<String, dynamic>> _membership(
    String groupId,
    String uid,
  ) {
    return _group(groupId).collection('members').doc(uid);
  }

  CollectionReference<Map<String, dynamic>> _messages(String groupId) {
    return _group(groupId).collection('messages');
  }

  bool _validMembership(Map<String, dynamic>? data) {
    final role = data?['role'];

    return role == 'owner' || role == 'member';
  }

  void _verifyAccount(String uid) {
    if (currentUserId != uid) {
      throw const AttachmentActionException(
        'Your sign-in session has changed.',
      );
    }
  }

  void _verifyActive(bool Function()? isActive) {
    if (isActive != null && !isActive()) {
      throw const AttachmentActionException(
        'The attachment operation is no longer active.',
      );
    }
  }

  // ============================================
  // Verify current membership using server data
  // ============================================

  Future<void> _verifyMembership(String groupId, String uid) async {
    _verifyAccount(uid);

    try {
      final snapshot = await _membership(groupId, uid)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));

      if (!snapshot.exists ||
          snapshot.metadata.isFromCache ||
          snapshot.metadata.hasPendingWrites ||
          !_validMembership(snapshot.data())) {
        throw const AttachmentActionException(
          'You must be a current group member.',
        );
      }

      _verifyAccount(uid);
    } on TimeoutException {
      throw const AttachmentActionException(
        'Unable to verify membership. '
        'Check your emulator connection.',
      );
    } on FirebaseException {
      throw const AttachmentActionException(
        'Unable to verify group membership.',
      );
    }
  }

  // ============================================
  // Select image from Android gallery
  // ============================================

  Future<XFile?> pickImage() async {
    _requireDemo();

    final uid = _uid;

    final image = await _picker.pickImage(source: ImageSource.gallery);

    _verifyAccount(uid);

    // Null means the user cancelled selection.
    return image;
  }

  // ============================================
  // Validate, upload and publish image message
  // ============================================

  Future<String> sendImage({
    required String groupId,
    required XFile file,
    String caption = '',
    void Function(double progress)? onProgress,
    bool Function()? isActive,
  }) async {
    _requireDemo();

    final uid = _uid;

    _verifyActive(isActive);

    if (!ChatAttachment.isValidId(groupId)) {
      throw const AttachmentActionException('Invalid group identifier.');
    }

    final cleanCaption = caption.trim();

    if (cleanCaption.length > 1000) {
      throw const AttachmentActionException(
        'Image captions must not exceed '
        '1000 characters.',
      );
    }

    // Check file length before loading it into memory.
    final fileSize = await file.length();

    if (!ChatAttachment.isValidSize(fileSize)) {
      throw const AttachmentActionException(
        'Choose an image between 1 byte and 5 MiB.',
      );
    }

    final bytes = await file.readAsBytes();

    if (!ChatAttachment.isValidSize(bytes.length)) {
      throw const AttachmentActionException(
        'The selected image exceeds the size limit.',
      );
    }

    final contentType = ChatAttachment.detectContentType(bytes);

    if (contentType == null) {
      throw const AttachmentActionException(
        'Only JPEG and PNG images are supported.',
      );
    }

    await _verifyMembership(groupId, uid);

    _verifyActive(isActive);

    // Use the same identifier for the Storage
    // object and its Firestore message.
    final messageRef = _messages(groupId).doc();

    final messageId = messageRef.id;

    final attachment = ChatAttachment(
      path: ChatAttachment.buildPath(
        groupId: groupId,
        senderId: uid,
        messageId: messageId,
      ),

      contentType: contentType,
      size: bytes.length,
    );

    final storageRef = _storage.ref(attachment.path);

    onProgress?.call(0);

    UploadTask? uploadTask;

    StreamSubscription<TaskSnapshot>? progressSubscription;

    var uploaded = false;

    try {
      // Upload image bytes with validated metadata.
      uploadTask = storageRef.putData(
        bytes,
        SettableMetadata(
          contentType: attachment.contentType,

          customMetadata: {
            'groupId': groupId,
            'senderId': uid,
            'messageId': messageId,
          },
        ),
      );

      final activeTask = uploadTask;

      // Report real upload progress.
      progressSubscription = activeTask.snapshotEvents.listen(
        (snapshot) {
          if (isActive != null && !isActive()) {
            unawaited(activeTask.cancel().catchError((Object _) => false));
            return;
          }

          final total = snapshot.totalBytes;

          if (total > 0) {
            final progress = snapshot.bytesTransferred / total;

            onProgress?.call(progress.clamp(0.0, 1.0).toDouble());
          }
        },

        onError: (Object error) {
          // The awaited upload task handles failure.
        },
      );

      await activeTask;

      uploaded = true;

      onProgress?.call(1.0);

      _verifyAccount(uid);

      _verifyActive(isActive);

      // Confirm membership again after upload.
      // The transaction also prevents overwriting
      // an existing chat message.
      await _firestore.runTransaction<void>((transaction) async {
        final membership = await transaction.get(_membership(groupId, uid));

        final existing = await transaction.get(messageRef);

        if (!membership.exists || !_validMembership(membership.data())) {
          throw const AttachmentActionException(
            'You are no longer a group member.',
          );
        }

        if (existing.exists) {
          throw const AttachmentActionException(
            'This attachment message already exists.',
          );
        }

        _verifyAccount(uid);

        _verifyActive(isActive);

        transaction.set(messageRef, {
          'senderId': uid,

          // Preserve a useful fallback for
          // existing text-message rendering.
          'text': cleanCaption.isEmpty ? 'Image attachment' : cleanCaption,

          'type': 'image',

          ...attachment.toMap(),

          'createdAt': FieldValue.serverTimestamp(),

          'clientCreatedAt': Timestamp.fromDate(DateTime.now().toUtc()),

          'isDeleted': false,

          'deletedAt': null,
        });
      });

      return messageId;
    } on AttachmentActionException {
      rethrow;
    } on FirebaseException catch (error) {
      if (error.code == 'unauthorized' || error.code == 'permission-denied') {
        throw const AttachmentActionException(
          'You do not have permission '
          'to share this image.',
        );
      }

      if (error.code == 'canceled') {
        throw const AttachmentActionException('Image upload cancelled.');
      }

      if (uploaded) {
        throw const AttachmentActionException(
          'Image uploaded, but the chat message '
          'could not be confirmed.',
        );
      }

      throw const AttachmentActionException(
        'Image upload failed. '
        'Check your connection and try again.',
      );
    } finally {
      await progressSubscription?.cancel();
    }
  }

  // ============================================
  // Verify attachment message from Firestore
  // ============================================

  Future<ChatAttachment> _readAttachment(
    String groupId,
    String messageId,
    String uid,
  ) async {
    _verifyAccount(uid);

    final snapshot = await _messages(groupId)
        .doc(messageId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 5));

    final data = snapshot.data();

    if (data == null ||
        snapshot.metadata.isFromCache ||
        snapshot.metadata.hasPendingWrites) {
      throw const AttachmentActionException('The attachment is unavailable.');
    }

    final senderId = data['senderId'];

    final attachment = ChatAttachment.fromMessageMap(data);

    if (senderId is! String ||
        attachment == null ||
        !attachment.belongsTo(
          groupId: groupId,
          senderId: senderId,
          messageId: messageId,
        )) {
      throw const AttachmentActionException(
        'The attachment is invalid or deleted.',
      );
    }

    return attachment;
  }

  // ============================================
  // Retrieve private image bytes
  // ============================================

  Future<Uint8List> downloadImage({
    required String groupId,
    required String messageId,
  }) async {
    _requireDemo();

    final uid = _uid;

    if (!ChatAttachment.isValidId(groupId) ||
        !ChatAttachment.isValidId(messageId)) {
      throw const AttachmentActionException('Invalid attachment identifier.');
    }

    try {
      await _verifyMembership(groupId, uid);

      final attachment = await _readAttachment(groupId, messageId, uid);

      final bytes = await _storage
          .ref(attachment.path)
          .getData(ChatAttachment.maximumSize);

      if (bytes == null ||
          bytes.length != attachment.size ||
          ChatAttachment.detectContentType(bytes) != attachment.contentType) {
        throw const AttachmentActionException(
          'The downloaded image is invalid.',
        );
      }

      // Recheck access before returning the bytes.
      await _verifyMembership(groupId, uid);

      await _readAttachment(groupId, messageId, uid);

      _verifyAccount(uid);

      return bytes;
    } on TimeoutException {
      throw const AttachmentActionException(
        'Unable to verify the attachment. '
        'Check your connection.',
      );
    } on FirebaseException {
      throw const AttachmentActionException(
        'Unable to access this image. '
        'Check your membership and connection.',
      );
    }
  }
}
