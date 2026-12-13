import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:kikoe_desktop/src/history_store.dart';
import 'package:kikoe_desktop/src/transcript.dart';

void main() {
  test('entry round-trips with confidence, speaker and words', () {
    final entry = HistoryEntry(
      id: 'abc',
      fileName: 'talk.wav',
      createdAt: 1234,
      segments: [
        RenderSegment(0, 1000, 'hello',
            confidence: 850,
            speaker: 2,
            words: const [RenderWord(0, 400, 'hel'), RenderWord(400, 1000, 'lo')]),
      ],
    );

    final map = jsonDecode(jsonEncode(historyEntryToMap(entry))) as Map<String, dynamic>;
    final back = historyEntryFromMap(map)!;

    expect(back.id, 'abc');
    expect(back.segments.single.confidence, 850);
    expect(back.segments.single.speaker, 2);
    expect(back.segments.single.words.length, 2);
    expect(back.segments.single.words.first.text, 'hel');
    expect(back.segments.single.words.last.endMs, 1000);
  });

  test('entries written before the metadata existed still decode', () {
    final back = historyEntryFromMap({
      'id': 'old',
      'file': 'a.wav',
      'created_at': 1,
      'segments': [
        {'start_ms': 0, 'end_ms': 100, 'text': 'hi'},
      ],
    })!;

    expect(back.segments.single.confidence, 0);
    expect(back.segments.single.speaker, 0);
    expect(back.segments.single.words, isEmpty);
  });

  test('metadata is omitted when empty to keep files small', () {
    final map = historyEntryToMap(HistoryEntry(
      id: 'x',
      fileName: 'b.wav',
      createdAt: 2,
      segments: [RenderSegment(0, 10, 'plain')],
    ));
    final segment = (map['segments'] as List<dynamic>).single as Map<String, dynamic>;
    expect(segment.containsKey('confidence'), isFalse);
    expect(segment.containsKey('words'), isFalse);
  });

  test('corrupt entries are rejected instead of throwing', () {
    expect(historyEntryFromMap({'id': 'x'}), isNull);
  });
}
