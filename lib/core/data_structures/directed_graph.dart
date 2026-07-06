import 'package:studyflow_ai/core/data_structures/custom_hash_map.dart';

/// Thrown when a learning path is requested from a cyclic graph.
class GraphCycleException implements Exception {
  /// Creates a graph cycle exception.
  const GraphCycleException();

  @override
  String toString() => 'The prerequisite graph contains a cycle.';
}

/// A custom directed graph backed by adjacency linked lists.
///
/// Vertices live in [CustomHashMap] and each vertex owns a linked list of
/// outgoing edges. No built-in `Map`, `Set`, or graph package performs the
/// graph operations.
///
/// Space: O(V + E).
class DirectedGraph {
  final CustomHashMap<String, _GraphVertex> _vertices = CustomHashMap();

  /// Number of vertices in the graph.
  int get vertexCount => _vertices.length;

  /// Adds [id] when it is not already present.
  ///
  /// Average O(1), worst-case O(V).
  void addVertex(String id) {
    if (!_vertices.containsKey(id)) {
      _vertices.put(id, _GraphVertex(id));
    }
  }

  /// Adds a directed edge from [from] to [to].
  ///
  /// Both vertices must exist. Duplicate edges are ignored.
  /// Average O(out-degree), worst-case O(V + E).
  void addEdge(String from, String to) {
    final source = _vertices[from];
    final target = _vertices[to];
    if (source == null || target == null) {
      throw ArgumentError(
        'Both graph vertices must exist before adding an edge.',
      );
    }
    var edge = source.firstEdge;
    while (edge != null) {
      if (edge.targetId == to) return;
      edge = edge.next;
    }
    source.firstEdge = _AdjacencyNode(to, source.firstEdge);
  }

  /// Whether a direct edge exists from [from] to [to].
  bool hasEdge(String from, String to) {
    var edge = _vertices[from]?.firstEdge;
    while (edge != null) {
      if (edge.targetId == to) return true;
      edge = edge.next;
    }
    return false;
  }

  /// Traverses reachable vertices breadth-first.
  ///
  /// Time: O(V + E). Space: O(V).
  List<String> breadthFirst(String startId) {
    if (!_vertices.containsKey(startId)) return const [];
    final visited = CustomHashMap<String, bool>();
    final queue = _LinkedQueue<String>();
    final order = <String>[];
    visited.put(startId, true);
    queue.add(startId);

    while (!queue.isEmpty) {
      final current = queue.removeFirst();
      order.add(current);
      var edge = _vertices[current]!.firstEdge;
      while (edge != null) {
        if (!visited.containsKey(edge.targetId)) {
          visited.put(edge.targetId, true);
          queue.add(edge.targetId);
        }
        edge = edge.next;
      }
    }
    return order;
  }

  /// Traverses reachable vertices depth-first.
  ///
  /// Time: O(V + E). Space: O(V).
  List<String> depthFirst(String startId) {
    if (!_vertices.containsKey(startId)) return const [];
    final visited = CustomHashMap<String, bool>();
    final order = <String>[];
    _visitDepthFirst(startId, visited, order);
    return order;
  }

  /// Detects a directed cycle using white, gray, and black vertex states.
  ///
  /// Time: O(V + E). Space: O(V).
  bool hasCycle() {
    final colors = CustomHashMap<String, int>();
    var cyclic = false;
    _vertices.forEachEntry((id, vertex) {
      if (!cyclic && (colors[id] ?? 0) == 0) {
        cyclic = _visitForCycle(id, colors);
      }
    });
    return cyclic;
  }

  /// Generates a prerequisite-safe order using Kahn's algorithm.
  ///
  /// Time: O(V + E). Space: O(V). Throws [GraphCycleException] when no valid
  /// learning path exists.
  List<String> topologicalOrder() {
    final inDegree = CustomHashMap<String, int>();
    _vertices.forEachEntry((id, vertex) => inDegree.put(id, 0));
    _vertices.forEachEntry((id, vertex) {
      var edge = vertex.firstEdge;
      while (edge != null) {
        inDegree.put(edge.targetId, (inDegree[edge.targetId] ?? 0) + 1);
        edge = edge.next;
      }
    });

    final queue = _LinkedQueue<String>();
    inDegree.forEachEntry((id, degree) {
      if (degree == 0) queue.add(id);
    });

    final order = <String>[];
    while (!queue.isEmpty) {
      final current = queue.removeFirst();
      order.add(current);
      var edge = _vertices[current]!.firstEdge;
      while (edge != null) {
        final nextDegree = (inDegree[edge.targetId] ?? 0) - 1;
        inDegree.put(edge.targetId, nextDegree);
        if (nextDegree == 0) queue.add(edge.targetId);
        edge = edge.next;
      }
    }

    if (order.length != vertexCount) throw const GraphCycleException();
    return order;
  }

  void _visitDepthFirst(
    String id,
    CustomHashMap<String, bool> visited,
    List<String> order,
  ) {
    visited.put(id, true);
    order.add(id);
    var edge = _vertices[id]!.firstEdge;
    while (edge != null) {
      if (!visited.containsKey(edge.targetId)) {
        _visitDepthFirst(edge.targetId, visited, order);
      }
      edge = edge.next;
    }
  }

  bool _visitForCycle(String id, CustomHashMap<String, int> colors) {
    colors.put(id, 1);
    var edge = _vertices[id]!.firstEdge;
    while (edge != null) {
      final targetColor = colors[edge.targetId] ?? 0;
      if (targetColor == 1) return true;
      if (targetColor == 0 && _visitForCycle(edge.targetId, colors)) {
        return true;
      }
      edge = edge.next;
    }
    colors.put(id, 2);
    return false;
  }
}

class _GraphVertex {
  _GraphVertex(this.id);

  final String id;
  _AdjacencyNode? firstEdge;
}

class _AdjacencyNode {
  _AdjacencyNode(this.targetId, this.next);

  final String targetId;
  _AdjacencyNode? next;
}

class _LinkedQueue<T> {
  _QueueNode<T>? _head;
  _QueueNode<T>? _tail;

  bool get isEmpty => _head == null;

  void add(T value) {
    final node = _QueueNode(value);
    if (_tail == null) {
      _head = node;
      _tail = node;
      return;
    }
    _tail!.next = node;
    _tail = node;
  }

  T removeFirst() {
    final node = _head;
    if (node == null) throw StateError('Cannot remove from an empty queue.');
    _head = node.next;
    if (_head == null) _tail = null;
    return node.value;
  }
}

class _QueueNode<T> {
  _QueueNode(this.value);

  final T value;
  _QueueNode<T>? next;
}
