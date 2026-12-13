import 'package:flutter_test/flutter_test.dart';

import 'package:kikoe_desktop/src/undo_stack.dart';

void main() {
  test('undo and redo round trip', () {
    final stack = UndoStack<int>();
    stack.push(1);
    stack.push(2);
    expect(stack.undo(3), 2);
    expect(stack.undo(2), 1);
    expect(stack.canUndo, isFalse);
    expect(stack.redo(1), 2);
    expect(stack.redo(2), 3);
    expect(stack.canRedo, isFalse);
  });

  test('a new change clears the redo history', () {
    final stack = UndoStack<int>();
    stack.push(1);
    stack.undo(2);
    expect(stack.canRedo, isTrue);
    stack.push(9);
    expect(stack.canRedo, isFalse);
  });

  test('depth is bounded to the newest snapshots', () {
    final stack = UndoStack<int>(maxDepth: 2);
    stack.push(1);
    stack.push(2);
    stack.push(3);
    expect(stack.undoDepth, 2);
    expect(stack.undo(4), 3);
    expect(stack.undo(3), 2);
    expect(stack.canUndo, isFalse);
  });

  test('undo on an empty stack returns null', () {
    expect(UndoStack<int>().undo(1), isNull);
    expect(UndoStack<int>().redo(1), isNull);
  });
}
