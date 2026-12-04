import 'dart:convert';
import 'dart:developer' as developer;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:just_signals/just_signals.dart';
import 'package:just_storage/just_storage.dart';

/// The avatars kept on the device, newest first, and the one last open in
/// the editor, in a just_storage key-value storage.
final class AvatarLibrary {
  AvatarLibrary({required this._storage});

  static const avatarsKey = 'avatars';
  static const currentKey = 'current';

  final JustKeyValueStorage _storage;

  /// The saved avatars, the most recently saved first.
  final Signal<List<Avatar>> avatars = Signal<List<Avatar>>(const []);

  var _idCount = 0;

  /// Reads the saved avatars. One that can't be read is left out; a whole
  /// list that can't be read leaves the library empty.
  Future<void> load() async {
    try {
      final text = await _storage.read(avatarsKey);
      if (text == null) return;
      final list = jsonDecode(text);
      if (list is! List) return;
      avatars.value = [
        for (final item in list)
          if (item is Map<String, Object?>) Avatar.fromJson(item),
      ];
    } catch (error, stackTrace) {
      developer.log(
        'Could not read the saved avatars',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Keeps [avatar], giving it an id if it has none, and returns it as kept.
  /// One with the same id is replaced. Either way it moves to the front.
  Future<Avatar> save(Avatar avatar) async {
    final kept = avatar.id.isEmpty ? avatar.copyWith(id: _newId()) : avatar;
    avatars.value = [
      kept,
      for (final other in avatars.value)
        if (other.id != kept.id) other,
    ];
    await _write();
    return kept;
  }

  /// Forgets the avatar with [id].
  Future<void> delete(String id) async {
    avatars.value = [
      for (final other in avatars.value)
        if (other.id != id) other,
    ];
    await _write();
  }

  /// The avatar with [id], if it is kept.
  Avatar? find(String id) {
    if (id.isEmpty) return null;
    for (final avatar in avatars.value) {
      if (avatar.id == id) return avatar;
    }
    return null;
  }

  /// The avatar last open in the editor, saved or not.
  Future<Avatar?> readCurrent() async {
    try {
      final text = await _storage.read(currentKey);
      if (text == null) return null;
      final json = jsonDecode(text);
      return json is Map<String, Object?> ? Avatar.fromJson(json) : null;
    } catch (error, stackTrace) {
      developer.log(
        'Could not read the open avatar',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Remembers [avatar] as the one open in the editor.
  Future<void> writeCurrent(Avatar avatar) =>
      _storage.write(currentKey, jsonEncode(avatar.toJson()));

  Future<void> _write() => _storage.write(
    avatarsKey,
    jsonEncode([for (final avatar in avatars.value) avatar.toJson()]),
  );

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '-${(_idCount++).toRadixString(36)}';

  void dispose() => avatars.dispose();
}
