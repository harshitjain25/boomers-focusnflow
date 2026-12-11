import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/widgets/session_link_button.dart';

void main() {
  Widget buildButton(Future<void> Function(BuildContext) onOpen) {
    return MaterialApp(
      home: Scaffold(body: SessionLinkButton(onOpen: onOpen)),
    );
  }

  testWidgets('Notification link starts authorization', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      buildButton((_) async {
        calls++;
      }),
    );

    await tester.tap(find.text('Open Study Session'));

    await tester.pumpAndSettle();

    expect(calls, 1);
  });

  testWidgets('Repeated taps are blocked while verifying access', (
    tester,
  ) async {
    final completer = Completer<void>();

    var calls = 0;

    await tester.pumpWidget(
      buildButton((_) {
        calls++;

        return completer.future;
      }),
    );

    await tester.tap(find.text('Open Study Session'));

    await tester.pump();

    expect(find.text('Verifying access...'), findsOneWidget);

    final button = tester.widget<OutlinedButton>(
      find.byWidgetPredicate((widget) => widget is OutlinedButton),
    );

    expect(button.onPressed, isNull);

    expect(calls, 1);

    completer.complete();

    await tester.pumpAndSettle();

    expect(find.text('Open Study Session'), findsOneWidget);
  });

  testWidgets('Failed navigation allows retry', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      buildButton((_) async {
        calls++;

        throw Exception('Connection unavailable');
      }),
    );

    await tester.tap(find.text('Open Study Session'));

    await tester.pumpAndSettle();

    expect(find.text('Unable to open study session.'), findsOneWidget);

    expect(find.text('Open Study Session'), findsOneWidget);

    await tester.tap(find.text('Open Study Session'));

    await tester.pumpAndSettle();

    expect(calls, 2);
  });
}
