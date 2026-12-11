import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/widgets/chat_image_view.dart';

void main() {
  // Test 1: No automatic downloads.
  testWidgets('Image is downloaded only when requested', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatImageView(
            loadImage: () async {
              calls++;

              throw StateError('Test download failure');
            },
          ),
        ),
      ),
    );

    expect(calls, 0);

    expect(find.text('View Image'), findsOneWidget);

    await tester.tap(find.text('View Image'));

    await tester.pumpAndSettle();

    expect(calls, 1);
  });

  // Test 2: Download failure and retry.
  testWidgets('Failed image download can be retried', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatImageView(
            loadImage: () async {
              calls++;

              throw StateError('Connection unavailable');
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('View Image'));

    await tester.pumpAndSettle();

    expect(find.textContaining('Unable to load image'), findsOneWidget);

    expect(find.text('Retry Image'), findsOneWidget);

    await tester.tap(find.text('Retry Image'));

    await tester.pumpAndSettle();

    expect(calls, 2);
  });

  // Test 3: Ignore late download results when
  // the image widget is removed.
  testWidgets('Late download completion after disposal is safe', (
    tester,
  ) async {
    final completer = Completer<Uint8List>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChatImageView(loadImage: () => completer.future)),
      ),
    );

    await tester.tap(find.text('View Image'));

    await tester.pump();

    expect(find.text('Loading image...'), findsOneWidget);

    // Simulate removal of the image widget,
    // for example after membership is revoked.
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Access removed'))),
    );

    completer.complete(Uint8List.fromList([1, 2, 3]));

    await tester.pumpAndSettle();

    expect(find.text('Access removed'), findsOneWidget);

    expect(find.byType(ChatImageView), findsNothing);

    expect(tester.takeException(), isNull);
  });
}
