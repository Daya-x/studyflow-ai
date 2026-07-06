import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/algorithms/custom_merge_sort.dart';
import 'package:studyflow_ai/core/algorithms/study_priority_score.dart';
import 'package:studyflow_ai/core/data_structures/custom_hash_map.dart';
import 'package:studyflow_ai/core/data_structures/custom_min_heap.dart';
import 'package:studyflow_ai/core/data_structures/custom_stack.dart';
import 'package:studyflow_ai/core/data_structures/directed_graph.dart';

void main() {
  group('CustomHashMap', () {
    test('inserts, updates, resizes, and removes values', () {
      final map = CustomHashMap<String, int>(initialCapacity: 4);
      for (var index = 0; index < 40; index++) {
        map.put('key-$index', index);
      }

      expect(map.length, 40);
      expect(map['key-31'], 31);
      map.put('key-31', 99);
      expect(map['key-31'], 99);
      expect(map.remove('key-31'), 99);
      expect(map.containsKey('key-31'), isFalse);
      expect(map.length, 39);
    });
  });

  group('DirectedGraph', () {
    late DirectedGraph graph;

    setUp(() {
      graph = DirectedGraph()
        ..addVertex('fundamentals')
        ..addVertex('oop')
        ..addVertex('inheritance')
        ..addVertex('polymorphism')
        ..addEdge('fundamentals', 'oop')
        ..addEdge('oop', 'inheritance')
        ..addEdge('inheritance', 'polymorphism');
    });

    test('performs BFS and DFS across adjacency lists', () {
      expect(graph.breadthFirst('fundamentals'), [
        'fundamentals',
        'oop',
        'inheritance',
        'polymorphism',
      ]);
      expect(graph.depthFirst('fundamentals'), [
        'fundamentals',
        'oop',
        'inheritance',
        'polymorphism',
      ]);
    });

    test('generates a prerequisite-safe topological order', () {
      final order = graph.topologicalOrder();
      expect(order.indexOf('fundamentals'), lessThan(order.indexOf('oop')));
      expect(order.indexOf('oop'), lessThan(order.indexOf('inheritance')));
      expect(
        order.indexOf('inheritance'),
        lessThan(order.indexOf('polymorphism')),
      );
    });

    test('detects and rejects a cycle', () {
      graph.addEdge('polymorphism', 'fundamentals');
      expect(graph.hasCycle(), isTrue);
      expect(graph.topologicalOrder, throwsA(isA<GraphCycleException>()));
    });
  });

  group('CustomMinHeap', () {
    test('maintains minimum order through inserts and deletions', () {
      final heap = CustomMinHeap<String>()
        ..insert(id: 'a', value: 'A', priority: 40)
        ..insert(id: 'b', value: 'B', priority: 10)
        ..insert(id: 'c', value: 'C', priority: 25)
        ..insert(id: 'd', value: 'D', priority: 5);

      expect(heap.peek()?.id, 'd');
      expect(heap.validateInvariants(), isTrue);
      expect(
        [
          heap.deleteMinimum()?.id,
          heap.deleteMinimum()?.id,
          heap.deleteMinimum()?.id,
          heap.deleteMinimum()?.id,
        ],
        ['d', 'b', 'c', 'a'],
      );
      expect(heap.isEmpty, isTrue);
    });

    test('updates priority in both heap directions with stable ties', () {
      final heap = CustomMinHeap<String>()
        ..insert(id: 'first', value: 'First', priority: 20)
        ..insert(id: 'second', value: 'Second', priority: 20)
        ..insert(id: 'third', value: 'Third', priority: 30);

      expect(heap.deleteMinimum()?.id, 'first');
      heap.updatePriority('third', 5);
      expect(heap.peek()?.id, 'third');
      heap.updatePriority('third', 50);
      expect(heap.peek()?.id, 'second');
      expect(heap.validateInvariants(), isTrue);
    });
  });

  test(
    'study priority score favors urgent, difficult, low-confidence work',
    () {
      const urgent = StudyPriorityFactors(
        daysUntilExam: 2,
        daysUntilDeadline: 1,
        difficulty: 5,
        confidence: 20,
        subjectImportance: 5,
        estimatedMinutes: 45,
      );
      const relaxed = StudyPriorityFactors(
        daysUntilExam: 30,
        daysUntilDeadline: 14,
        difficulty: 2,
        confidence: 80,
        subjectImportance: 2,
        estimatedMinutes: 45,
      );

      expect(
        StudyPriorityScore.calculate(urgent).total,
        lessThan(StudyPriorityScore.calculate(relaxed).total),
      );
    },
  );

  test('custom merge sort is stable and does not mutate its input', () {
    final input = [
      (score: 2, label: 'first-two'),
      (score: 1, label: 'one'),
      (score: 2, label: 'second-two'),
    ];
    final sorted = customMergeSort(
      input,
      (first, second) => first.score.compareTo(second.score),
    );

    expect(sorted.map((item) => item.label), [
      'one',
      'first-two',
      'second-two',
    ]);
    expect(input.first.label, 'first-two');
  });

  test('custom stack provides LIFO push, peek, pop, and clear', () {
    final stack = CustomStack<int>()
      ..push(1)
      ..push(2)
      ..push(3);
    expect(stack.peek(), 3);
    expect(stack.pop(), 3);
    expect(stack.pop(), 2);
    expect(stack.length, 1);
    stack.clear();
    expect(stack.isEmpty, isTrue);
    expect(stack.pop(), isNull);
  });
}
