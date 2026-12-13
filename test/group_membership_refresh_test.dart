import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_group.dart';
import 'package:focus_n_flow/screens/group_details_screen.dart';
import 'package:focus_n_flow/services/course_group_service.dart';

typedef Json = Map<String, dynamic>;

class _User implements User {
  @override
  String get uid => 'test-member';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth implements FirebaseAuth {
  final _user = _User();
  @override
  User get currentUser => _user;
  @override
  Stream<User?> authStateChanges() => Stream.value(_user);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _App implements FirebaseApp {
  @override
  FirebaseOptions get options => const FirebaseOptions(
    apiKey: 'test',
    appId: 'test',
    messagingSenderId: 'test',
    projectId: 'test',
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Metadata implements SnapshotMetadata {
  const _Metadata(this.isFromCache);
  @override
  final bool isFromCache;
  @override
  bool get hasPendingWrites => false;
}

// Test double for the plugin surface; never used in production.
// ignore: subtype_of_sealed_class
class _DocumentSnapshot implements DocumentSnapshot<Json> {
  _DocumentSnapshot(this.value, {this.cached = false});
  final Json? value;
  final bool cached;
  @override
  bool get exists => value != null;
  @override
  SnapshotMetadata get metadata => _Metadata(cached);
  @override
  Json? data() => value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _QuerySnapshot implements QuerySnapshot<Json> {
  @override
  List<QueryDocumentSnapshot<Json>> get docs => [];
  @override
  SnapshotMetadata get metadata => const _Metadata(false);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Backend {
  bool member = false;
  bool cached = false;
  int membershipSubscriptions = 0;
  int privateSubscriptions = 0;
}

class _Firestore implements FirebaseFirestore {
  _Firestore(this.backend);
  final _Backend backend;
  @override
  FirebaseApp get app => _App();
  @override
  CollectionReference<Json> collection(String collectionPath) =>
      _Collection(backend, collectionPath);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Json> {
  _Collection(this.backend, this.path);
  final _Backend backend;
  @override
  final String path;
  @override
  DocumentReference<Json> doc([String? path]) =>
      _Document(backend, '${this.path}/$path');
  @override
  Query<Json> limit(int limit) => this;
  @override
  Stream<QuerySnapshot<Json>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) => Stream.value(_QuerySnapshot());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Document implements DocumentReference<Json> {
  _Document(this.backend, this.path);
  final _Backend backend;
  @override
  final String path;
  @override
  CollectionReference<Json> collection(String collectionPath) =>
      _Collection(backend, '$path/$collectionPath');
  @override
  Stream<DocumentSnapshot<Json>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    if (path.endsWith('/members/test-member')) {
      backend.membershipSubscriptions++;
      return Stream.value(
        _DocumentSnapshot(
          backend.member ? {'role': 'member'} : null,
          cached: backend.cached,
        ),
      );
    }
    backend.privateSubscriptions++;
    return Stream.value(
      _DocumentSnapshot({'description': 'Private study group'}),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Service implements CourseGroupService {
  _Service(this.backend) : firestore = _Firestore(backend);
  final _Backend backend;
  @override
  final FirebaseFirestore firestore;
  @override
  final FirebaseAuth auth = _Auth();
  @override
  Stream<StudyGroup?> watchGroup(String groupId) => Stream.value(
    const StudyGroup(
      id: 'group',
      courseId: 'course',
      name: 'Test group',
      capacity: 5,
      memberCount: 1,
    ),
  );
  @override
  Future<MembershipResult> joinGroup(String groupId) async {
    backend.member = true;
    return MembershipResult.changed;
  }

  @override
  Future<MembershipResult> leaveGroup(String groupId) async {
    backend.member = false;
    return MembershipResult.changed;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'join, leave and rejoin use fresh membership and private streams',
    (tester) async {
      final backend = _Backend();
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: GroupDetailsScreen(
            groupId: 'group',
            service: _Service(backend),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join Group'), findsOneWidget);
      expect(find.text('Private study group'), findsNothing);
      await tester.tap(find.text('Join Group'));
      await tester.pumpAndSettle();
      expect(find.text('Private study group'), findsOneWidget);
      await tester.ensureVisible(find.text('Leave Group'));
      await tester.tap(find.text('Leave Group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Private study group'), findsNothing);
      expect(find.text('Join Group'), findsOneWidget);
      await tester.tap(find.text('Join Group'));
      await tester.pumpAndSettle();
      expect(find.text('Private study group'), findsOneWidget);
      expect(backend.membershipSubscriptions, 4);
      expect(backend.privateSubscriptions, 4);
    },
  );

  testWidgets('cached membership remains denied until server confirmation', (
    tester,
  ) async {
    final backend = _Backend()
      ..member = true
      ..cached = true;
    await tester.pumpWidget(
      MaterialApp(
        home: GroupDetailsScreen(groupId: 'group', service: _Service(backend)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Private study group'), findsNothing);
    expect(
      find.text('Connect to the server to verify your membership.'),
      findsOneWidget,
    );
  });
}
