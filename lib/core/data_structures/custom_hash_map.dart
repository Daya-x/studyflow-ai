/// A custom separate-chaining hash map.
///
/// Buckets are fixed-size arrays and collisions are handled with linked nodes.
/// The table doubles when its load factor exceeds 0.75.
///
/// Average time: lookup, insert, and remove are O(1).
/// Worst-case time: lookup, insert, and remove are O(n).
/// Space: O(n).
class CustomHashMap<K, V> {
  /// Creates a hash map with at least four buckets.
  CustomHashMap({int initialCapacity = 8})
    : _buckets = List<_HashEntry<K, V>?>.filled(
        _normalizedCapacity(initialCapacity),
        null,
      );

  List<_HashEntry<K, V>?> _buckets;
  int _length = 0;

  /// Number of stored key-value pairs.
  int get length => _length;

  /// Whether the map contains no entries.
  bool get isEmpty => _length == 0;

  /// Returns the value for [key], or null when absent.
  ///
  /// Average O(1), worst-case O(n).
  V? operator [](K key) {
    var entry = _buckets[_bucketIndex(key, _buckets.length)];
    while (entry != null) {
      if (entry.key == key) return entry.value;
      entry = entry.next;
    }
    return null;
  }

  /// Whether [key] exists in the map.
  ///
  /// Average O(1), worst-case O(n).
  bool containsKey(K key) {
    var entry = _buckets[_bucketIndex(key, _buckets.length)];
    while (entry != null) {
      if (entry.key == key) return true;
      entry = entry.next;
    }
    return false;
  }

  /// Inserts a new value or replaces the value associated with [key].
  ///
  /// Amortized O(1), worst-case O(n) during collision or resize.
  void put(K key, V value) {
    final index = _bucketIndex(key, _buckets.length);
    var entry = _buckets[index];
    while (entry != null) {
      if (entry.key == key) {
        entry.value = value;
        return;
      }
      entry = entry.next;
    }

    _buckets[index] = _HashEntry(key, value, _buckets[index]);
    _length++;
    if (_length * 4 > _buckets.length * 3) {
      _resize(_buckets.length * 2);
    }
  }

  /// Removes [key] and returns its previous value, or null when absent.
  ///
  /// Average O(1), worst-case O(n).
  V? remove(K key) {
    final index = _bucketIndex(key, _buckets.length);
    _HashEntry<K, V>? previous;
    var entry = _buckets[index];
    while (entry != null) {
      if (entry.key == key) {
        if (previous == null) {
          _buckets[index] = entry.next;
        } else {
          previous.next = entry.next;
        }
        _length--;
        return entry.value;
      }
      previous = entry;
      entry = entry.next;
    }
    return null;
  }

  /// Visits each entry exactly once in O(n + capacity) time.
  void forEachEntry(void Function(K key, V value) visitor) {
    for (final bucket in _buckets) {
      var entry = bucket;
      while (entry != null) {
        visitor(entry.key, entry.value);
        entry = entry.next;
      }
    }
  }

  void _resize(int newCapacity) {
    final oldBuckets = _buckets;
    _buckets = List<_HashEntry<K, V>?>.filled(newCapacity, null);
    _length = 0;
    for (final bucket in oldBuckets) {
      var entry = bucket;
      while (entry != null) {
        put(entry.key, entry.value);
        entry = entry.next;
      }
    }
  }

  int _bucketIndex(K key, int capacity) {
    return (key.hashCode & 0x7fffffff) % capacity;
  }

  static int _normalizedCapacity(int requested) {
    var capacity = 4;
    while (capacity < requested) {
      capacity *= 2;
    }
    return capacity;
  }
}

class _HashEntry<K, V> {
  _HashEntry(this.key, this.value, this.next);

  final K key;
  V value;
  _HashEntry<K, V>? next;
}
