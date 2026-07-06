import 'package:studyflow_ai/core/data_structures/custom_hash_map.dart';

/// An immutable view of one min-heap entry.
class MinHeapEntry<T> {
  /// Creates a heap entry view.
  const MinHeapEntry({
    required this.id,
    required this.value,
    required this.priority,
    required this.insertionSequence,
  });

  /// Stable identifier used for indexed updates.
  final String id;

  /// Payload stored in the heap.
  final T value;

  /// Comparable score where a lower number is more urgent.
  final double priority;

  /// Monotonic value used to resolve equal priorities fairly.
  final int insertionSequence;
}

/// A custom indexed min heap.
///
/// Storage grows through a manually managed array. A [CustomHashMap] tracks
/// `entry id → array index`, allowing priority updates without a linear scan.
/// Equal priorities are resolved by insertion order.
///
/// - Peek: O(1)
/// - Insert: O(log n) amortized
/// - Delete minimum: O(log n)
/// - Update priority: O(log n)
/// - Space: O(n)
class CustomMinHeap<T> {
  final _ResizableArray<_HeapNode<T>> _nodes = _ResizableArray();
  final CustomHashMap<String, int> _indices = CustomHashMap();
  int _nextSequence = 0;

  /// Number of entries in the heap.
  int get length => _nodes.length;

  /// Whether no entries are stored.
  bool get isEmpty => _nodes.isEmpty;

  /// Returns the minimum entry without removing it in O(1).
  MinHeapEntry<T>? peek() {
    if (_nodes.isEmpty) return null;
    return _view(_nodes[0]);
  }

  /// Inserts an entry and restores heap order with heapify-up.
  ///
  /// Amortized O(log n). Duplicate identifiers are rejected.
  void insert({
    required String id,
    required T value,
    required double priority,
  }) {
    if (_indices.containsKey(id)) {
      throw StateError('Heap entry "$id" already exists.');
    }
    final node = _HeapNode(
      id: id,
      value: value,
      priority: priority,
      insertionSequence: _nextSequence++,
    );
    _nodes.add(node);
    final index = _nodes.length - 1;
    _indices.put(id, index);
    _heapifyUp(index);
  }

  /// Removes and returns the minimum entry.
  ///
  /// O(log n), or O(1) when removing the final entry.
  MinHeapEntry<T>? deleteMinimum() {
    if (_nodes.isEmpty) return null;
    final minimum = _nodes[0];
    _indices.remove(minimum.id);
    if (_nodes.length == 1) {
      _nodes.removeLast();
      return _view(minimum);
    }

    final last = _nodes.removeLast();
    _nodes[0] = last;
    _indices.put(last.id, 0);
    _heapifyDown(0);
    return _view(minimum);
  }

  /// Changes an entry's score and optionally replaces its value.
  ///
  /// The index map locates the node in average O(1), followed by O(log n)
  /// heap restoration.
  void updatePriority(String id, double newPriority, {T? updatedValue}) {
    final index = _indices[id];
    if (index == null) throw StateError('Heap entry "$id" does not exist.');
    final node = _nodes[index];
    final oldPriority = node.priority;
    node.priority = newPriority;
    if (updatedValue != null) node.value = updatedValue;
    if (newPriority < oldPriority) {
      _heapifyUp(index);
    } else if (newPriority > oldPriority) {
      _heapifyDown(index);
    }
  }

  /// Returns the internal level-order representation for visualization.
  ///
  /// Copying the result is O(n); mutating it cannot affect the heap.
  List<MinHeapEntry<T>> levelOrderSnapshot() {
    return [
      for (var index = 0; index < _nodes.length; index++) _view(_nodes[index]),
    ];
  }

  /// Checks the heap-order and index-map invariants in O(n).
  bool validateInvariants() {
    for (var index = 0; index < _nodes.length; index++) {
      final node = _nodes[index];
      if (_indices[node.id] != index) return false;
      final left = _leftChild(index);
      final right = _rightChild(index);
      if (left < _nodes.length && _compare(_nodes[left], node) < 0) {
        return false;
      }
      if (right < _nodes.length && _compare(_nodes[right], node) < 0) {
        return false;
      }
    }
    return _indices.length == _nodes.length;
  }

  void _heapifyUp(int startIndex) {
    var index = startIndex;
    while (index > 0) {
      final parent = _parent(index);
      if (_compare(_nodes[index], _nodes[parent]) >= 0) return;
      _swap(index, parent);
      index = parent;
    }
  }

  void _heapifyDown(int startIndex) {
    var index = startIndex;
    while (true) {
      final left = _leftChild(index);
      final right = _rightChild(index);
      var smallest = index;
      if (left < _nodes.length &&
          _compare(_nodes[left], _nodes[smallest]) < 0) {
        smallest = left;
      }
      if (right < _nodes.length &&
          _compare(_nodes[right], _nodes[smallest]) < 0) {
        smallest = right;
      }
      if (smallest == index) return;
      _swap(index, smallest);
      index = smallest;
    }
  }

  void _swap(int first, int second) {
    final temporary = _nodes[first];
    _nodes[first] = _nodes[second];
    _nodes[second] = temporary;
    _indices.put(_nodes[first].id, first);
    _indices.put(_nodes[second].id, second);
  }

  int _compare(_HeapNode<T> first, _HeapNode<T> second) {
    final priorityComparison = first.priority.compareTo(second.priority);
    if (priorityComparison != 0) return priorityComparison;
    return first.insertionSequence.compareTo(second.insertionSequence);
  }

  int _parent(int index) => (index - 1) ~/ 2;

  int _leftChild(int index) => index * 2 + 1;

  int _rightChild(int index) => index * 2 + 2;

  MinHeapEntry<T> _view(_HeapNode<T> node) {
    return MinHeapEntry(
      id: node.id,
      value: node.value,
      priority: node.priority,
      insertionSequence: node.insertionSequence,
    );
  }
}

class _HeapNode<T> {
  _HeapNode({
    required this.id,
    required this.value,
    required this.priority,
    required this.insertionSequence,
  });

  final String id;
  T value;
  double priority;
  final int insertionSequence;
}

class _ResizableArray<T> {
  List<T?> _storage = List<T?>.filled(8, null);
  int _length = 0;

  int get length => _length;

  bool get isEmpty => _length == 0;

  T operator [](int index) {
    _checkIndex(index);
    return _storage[index] as T;
  }

  void operator []=(int index, T value) {
    _checkIndex(index);
    _storage[index] = value;
  }

  void add(T value) {
    if (_length == _storage.length) _grow();
    _storage[_length++] = value;
  }

  T removeLast() {
    if (_length == 0) throw StateError('Cannot remove from an empty array.');
    final index = --_length;
    final value = _storage[index] as T;
    _storage[index] = null;
    return value;
  }

  void _grow() {
    final expanded = List<T?>.filled(_storage.length * 2, null);
    for (var index = 0; index < _length; index++) {
      expanded[index] = _storage[index];
    }
    _storage = expanded;
  }

  void _checkIndex(int index) {
    if (index < 0 || index >= _length) {
      throw RangeError.index(index, this, 'index', null, _length);
    }
  }
}
