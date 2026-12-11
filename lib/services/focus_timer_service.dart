import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/focus_timer.dart';

enum FocusTimerAction { start, pause, resume, reset }

class FocusTimerService {
  FocusTimerService(FirebaseFirestore firestore, String groupId)
    : _ref = firestore
          .collection('groups')
          .doc(groupId)
          .collection('timers')
          .doc('focus'),
      _firestore = firestore;

  final DocumentReference<Map<String, dynamic>> _ref;
  final FirebaseFirestore _firestore;

  FocusTimer read(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) return const FocusTimer();
    return FocusTimer(
      status: FocusTimerStatus.values.byName(data['status'] as String),
      durationSeconds: data['durationSeconds'] as int,
      remainingSeconds: data['remainingSeconds'] as int,
      version: data['version'] as int,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watch() =>
      _ref.snapshots(includeMetadataChanges: true);

  Future<void> change(
    FocusTimerAction action,
    int expectedVersion, {
    int? durationMinutes,
  }) async {
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(_ref);
      final current = read(snapshot);
      if (current.version != expectedVersion) {
        throw StateError('Timer changed. Wait for the latest state.');
      }

      var duration = current.durationSeconds;
      var remaining = current.remainingSeconds;
      var status = current.status;
      final now = DateTime.now();
      final expired =
          status == FocusTimerStatus.running && current.remainingAt(now) == 0;

      switch (action) {
        case FocusTimerAction.start:
          if (status != FocusTimerStatus.idle && !expired) {
            throw StateError('Timer is already active.');
          }
          remaining = duration;
          status = FocusTimerStatus.running;
        case FocusTimerAction.pause:
          if (status != FocusTimerStatus.running || expired) {
            throw StateError('Timer is not running.');
          }
          remaining = current.remainingAt(now);
          status = FocusTimerStatus.paused;
        case FocusTimerAction.resume:
          if (status != FocusTimerStatus.paused || remaining == 0) {
            throw StateError('Timer is not paused.');
          }
          status = FocusTimerStatus.running;
        case FocusTimerAction.reset:
          if (durationMinutes != null) {
            if (durationMinutes < 1 || durationMinutes > 180) {
              throw ArgumentError('Choose 1 to 180 minutes.');
            }
            duration = durationMinutes * 60;
          }
          remaining = duration;
          status = FocusTimerStatus.idle;
      }

      transaction.set(_ref, {
        'status': status.name,
        'durationSeconds': duration,
        'remainingSeconds': remaining,
        'version': current.version + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
