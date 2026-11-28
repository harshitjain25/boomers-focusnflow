import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserProfile?> getProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    final document = await _firestore.collection('users').doc(user.uid).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserProfile.fromMap(user.uid, document.data()!);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final user = _auth.currentUser;

    if (user == null || user.uid != profile.uid) {
      throw StateError('Unauthorized profile access.');
    }

    final reference = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(reference);

      final data = {
        ...profile.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      };

      transaction.set(reference, data, SetOptions(merge: true));
    });
  }
}
