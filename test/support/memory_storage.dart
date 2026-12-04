import 'package:just_storage/just_storage.dart';

/// Keeps values in memory: real files never finish in widget tests' fake
/// time.
class MemoryStorage extends JustKeyValueStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> clear() async => values.clear();

  @override
  Future<bool> containsKey(String key) async => values.containsKey(key);

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);

  @override
  Stream<String?> watch(String key) => const Stream.empty();

  @override
  Stream<StorageChange> get changes => const Stream.empty();
}
