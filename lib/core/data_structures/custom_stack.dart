/// A custom linked last-in-first-out stack.
///
/// Push, pop, and peek are O(1). Space is O(n).
class CustomStack<T> {
  _StackNode<T>? _top;
  int _length = 0;

  /// Number of stored values.
  int get length => _length;

  /// Whether the stack contains no values.
  bool get isEmpty => _top == null;

  /// Adds [value] to the top in O(1).
  void push(T value) {
    _top = _StackNode(value, _top);
    _length++;
  }

  /// Removes and returns the top value in O(1), or null when empty.
  T? pop() {
    final node = _top;
    if (node == null) return null;
    _top = node.next;
    _length--;
    return node.value;
  }

  /// Returns the top value without removing it in O(1).
  T? peek() => _top?.value;

  /// Removes all values in O(1), allowing nodes to be reclaimed.
  void clear() {
    _top = null;
    _length = 0;
  }
}

class _StackNode<T> {
  _StackNode(this.value, this.next);

  final T value;
  final _StackNode<T>? next;
}
