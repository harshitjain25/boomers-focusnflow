import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseEnvironment {
  static const String demoProjectId = 'demo-focusnflow';
  static const String demoAppName = 'focusnflow-local';

  final FirebaseApp app;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  const FirebaseEnvironment({
    required this.app,
    required this.auth,
    required this.firestore,
  });

  static Future<FirebaseEnvironment> initializeDemo() async {
    const host = String.fromEnvironment(
      'EMULATOR_HOST',
      defaultValue: '10.0.2.2',
    );

    // Restrict the demo to local Android connections.
    if (host != '127.0.0.1' && host != '10.0.2.2') {
      throw StateError('Unsupported emulator host.');
    }

    // Fictional Firebase identifiers for local testing.
    // These are not production credentials.
    final app = await Firebase.initializeApp(
      name: demoAppName,
      options: const FirebaseOptions(
        apiKey: 'AIzaSy000000000000000000000000000000000',
        appId: '1:1234567890:android:0123456789abcdef',
        messagingSenderId: '1234567890',
        projectId: demoProjectId,
      ),
    );

    // Prevent accidental production project access.
    if (app.options.projectId != demoProjectId || app.name != demoAppName) {
      throw StateError('Incorrect Firebase demo configuration.');
    }

    final auth = FirebaseAuth.instanceFor(app: app);

    final firestore = FirebaseFirestore.instanceFor(app: app);

    // Connect authentication to the local emulator.
    await auth.useAuthEmulator(host, 9099, automaticHostMapping: false);

    // Disable persistent Firestore caching for the demo.
    firestore.settings = const Settings(persistenceEnabled: false);

    // Connect Firestore to the local emulator.
    firestore.useFirestoreEmulator(host, 8080, automaticHostMapping: false);
    // Configure Cloud Storage for the isolated demo app.
    final storage = FirebaseStorage.instanceFor(
      app: app,
      bucket: 'gs://demo-focusnflow.appspot.com',
    );

    await storage.useStorageEmulator(host, 9199, automaticHostMapping: false);
    return FirebaseEnvironment(app: app, auth: auth, firestore: firestore);
  }
}
