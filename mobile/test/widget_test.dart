import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kikoe_mobile/main.dart';
import 'package:kikoe_mobile/src/app_state.dart';

void main() {
  testWidgets('storage notice appears when the platform state arrives late',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState();
    await tester.pumpWidget(KikoeApp(state: state));
    await tester.pump();
    // Startup has not reported the storage state yet: no dialog.
    expect(find.text('Save transcripts to Downloads'), findsNothing);

    // The platform answers after the first frame; a state change must retry.
    state.legacyStorageState = 2; // legacy Android, permission still needed
    state.setInput('a.wav');
    await tester.pump();
    await tester.pump();

    expect(find.text('Save transcripts to Downloads'), findsOneWidget);
  });

  testWidgets('Kikoe home renders picker card and model section', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const KikoeApp());
    await tester.pump();

    expect(find.text('Kikoe'), findsOneWidget);
    expect(find.textContaining('Pick an audio or video file'), findsOneWidget);
    expect(find.text('MODEL'), findsOneWidget);
    expect(find.text('OPTIONS'), findsOneWidget);
    expect(find.text('Pick a file first'), findsOneWidget);
  });
}
