/// Stable custom merge sort.
///
/// The input is copied and never mutated. Elements considered equal by
/// [compare] preserve their original order.
///
/// Time: O(n log n) in best, average, and worst cases.
/// Auxiliary space: O(n).
List<T> customMergeSort<T>(
  List<T> values,
  int Function(T first, T second) compare,
) {
  if (values.length < 2) return List<T>.of(values);
  final working = List<T>.of(values);
  final buffer = List<T>.of(values);
  _splitAndMerge(working, buffer, 0, working.length, compare);
  return working;
}

void _splitAndMerge<T>(
  List<T> values,
  List<T> buffer,
  int start,
  int end,
  int Function(T first, T second) compare,
) {
  if (end - start < 2) return;
  final middle = start + (end - start) ~/ 2;
  _splitAndMerge(values, buffer, start, middle, compare);
  _splitAndMerge(values, buffer, middle, end, compare);

  var left = start;
  var right = middle;
  var destination = start;
  while (left < middle && right < end) {
    if (compare(values[left], values[right]) <= 0) {
      buffer[destination++] = values[left++];
    } else {
      buffer[destination++] = values[right++];
    }
  }
  while (left < middle) {
    buffer[destination++] = values[left++];
  }
  while (right < end) {
    buffer[destination++] = values[right++];
  }
  for (var index = start; index < end; index++) {
    values[index] = buffer[index];
  }
}
