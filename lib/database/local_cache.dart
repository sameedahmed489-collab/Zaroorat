/// Simple in-memory cache to avoid repeated Firebase calls
class LocalCache {
  static final Map<String, dynamic> _cache = {};
  
  /// Set a value in the cache
  static void set(String key, dynamic value) {
    _cache[key] = value;
  }
  
  /// Get a value from the cache
  static dynamic get(String key) {
    return _cache[key];
  }
  
  /// Clear all cache
  static void clear() {
    _cache.clear();
  }
  
  /// Check if a key exists in cache
  static bool has(String key) {
    return _cache.containsKey(key);
  }
  
  /// Remove a specific key from cache
  static void remove(String key) {
    _cache.remove(key);
  }
  
  /// Get all cache keys
  static List<String> getAllKeys() {
    return _cache.keys.toList();
  }
}
