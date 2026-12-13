/// Bounded undo/redo stack used by the transcript editor.
///
/// Generic and widget free so the behaviour (bounded depth, redo invalidation,
/// round trip) can be unit tested without Flutter.
library;

class UndoStack<T> {
  UndoStack({this.maxDepth = 30}) : assert(maxDepth > 0);

  final int maxDepth;
  final List<T> _past = [];
  final List<T> _future = [];

  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _future.isNotEmpty;
  int get undoDepth => _past.length;

  /// Records [snapshot] as the state before the next change and clears redo.
  void push(T snapshot) {
    _past.add(snapshot);
    if (_past.length > maxDepth) _past.removeAt(0);
    _future.clear();
  }

  /// Returns the previous snapshot and stores [current] for redo.
  T? undo(T current) {
    if (_past.isEmpty) return null;
    _future.add(current);
    return _past.removeLast();
  }

  /// Returns the next snapshot and stores [current] for undo.
  T? redo(T current) {
    if (_future.isEmpty) return null;
    _past.add(current);
    return _future.removeLast();
  }

  void clear() {
    _past.clear();
    _future.clear();
  }
}
