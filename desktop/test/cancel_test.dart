import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:kikoe_desktop/src/app_state.dart';
import 'package:kikoe_desktop/src/transcriber.dart';

class FakeTranscriber extends Transcriber {
  final controller = StreamController<TranscriberEvent>.broadcast();
  int cancelCalls = 0;

  @override
  Stream<TranscriberEvent> get events => controller.stream;

  @override
  Future<void> start() async {}

  @override
  void transcribe({
    required String id,
    required String mediaPath,
    required String modelPath,
    String language = 'auto',
    bool translate = false,
    String initialPrompt = '',
    int nThreads = 0,
    bool useGpu = false,
    String? vadModelPath,
    int quality = 0,
    bool wordTimestamps = false,
    bool diarize = false,
  }) {}

  @override
  void cancel() => cancelCalls++;

  @override
  void dispose() {}
}

class CancelRecordingState extends AppState {
  CancelRecordingState({required super.transcriber});

  final List<int> nativeCancels = [];

  @override
  void cancelNativeEngine(int address) => nativeCancels.add(address);
}

void main() {
  test('cancel while a job runs reaches the native engine directly', () async {
    final transcriber = FakeTranscriber();
    final state = CancelRecordingState(transcriber: transcriber);

    transcriber.controller.add(const EngineReady(4242));
    await pumpEventQueue();

    state.cancelCurrent();

    expect(state.nativeCancels, [4242],
        reason: 'the blocked worker cannot process a cancel message');
    expect(transcriber.cancelCalls, 0);
  });

  test('cancel without an engine falls back to the worker message', () {
    final transcriber = FakeTranscriber();
    final state = CancelRecordingState(transcriber: transcriber);

    state.cancelCurrent();

    expect(state.nativeCancels, isEmpty);
    expect(transcriber.cancelCalls, 1);
  });
}
