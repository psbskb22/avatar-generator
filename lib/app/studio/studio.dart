import 'dart:async';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:just_signals/just_signals.dart';

/// The avatar being made, what it is doing, and the edits that can be
/// undone.
final class Studio {
  Studio({required this.library, required Avatar avatar})
    : avatar = Signal<Avatar>(avatar);

  final AvatarLibrary library;

  /// The avatar in the editor.
  final Signal<Avatar> avatar;

  /// What the avatar in the preview is doing.
  final Signal<AvatarMove> move = Signal<AvatarMove>(AvatarMove.idle);

  /// Whether there are edits to undo, and undone edits to redo.
  final Signal<bool> canUndo = Signal<bool>(false);
  final Signal<bool> canRedo = Signal<bool>(false);

  /// Whether the avatar is kept in the library just as it is now.
  late final Computed<bool> isSaved = Computed<bool>(() {
    final current = avatar.value;
    final kept = library.avatars.value;
    return current.id.isNotEmpty && kept.any((other) => other == current);
  });

  /// Whether leaving the avatar would lose work: it isn't saved as it is,
  /// and it isn't one just opened or started and left as it was.
  bool get hasUnsavedWork => !isSaved.value && !_pristine;

  static const _historyLimit = 100;

  /// Whether nothing has changed since it was opened or started.
  bool _pristine = false;

  final List<Avatar> _undo = [];
  final List<Avatar> _redo = [];

  /// Whether the last edit was renaming, which typing goes on doing, so
  /// one undo takes back the whole name.
  bool _renaming = false;

  Timer? _remember;

  /// Changes the avatar to [next], as an edit that can be undone.
  void edit(Avatar next) {
    _renaming = false;
    _change(next);
  }

  /// Calls it [name]. Renames one after another undo together.
  void rename(String name) {
    if (name == avatar.value.name) return;
    if (_renaming) {
      _set(avatar.value.copyWith(name: name));
    } else {
      _change(avatar.value.copyWith(name: name));
      _renaming = true;
    }
  }

  /// A new random look, keeping the name and style.
  void randomise() =>
      edit(avatar.value.newLook(randomAvatar(SeededRandom.fresh())));

  /// The look that [name] makes, the same every time, and that name. The
  /// style stays.
  void fromName(String name) {
    if (name.trim().isEmpty) return;
    edit(
      avatar.value.copyWith(name: name.trim()).newLook(avatarFromName(name)),
    );
  }

  /// [preset]'s look, in the avatar's style, and its name when the avatar
  /// has none.
  void usePreset(Avatar preset) {
    final current = avatar.value;
    edit(
      current
          .copyWith(
            name: current.name.trim().isEmpty ? preset.name : current.name,
          )
          .newLook(preset),
    );
  }

  /// Draws the avatar in the other style: pixels for a cartoon, and back.
  void switchStyle() => edit(
    avatar.value.copyWith(
      style: avatar.value.style == ArtStyle.pixel
          ? ArtStyle.cartoon
          : ArtStyle.pixel,
    ),
  );

  /// Opens [other] in the editor, leaving the edits behind.
  void open(Avatar other) {
    _undo.clear();
    _redo.clear();
    _renaming = false;
    _pristine = true;
    _set(other);
    _history();
  }

  /// Opens a new random avatar, not yet saved.
  void startNew() => open(randomAvatar(SeededRandom.fresh()));

  /// Keeps the avatar in the library.
  Future<Avatar> save() async {
    final kept = await library.save(avatar.value);
    if (avatar.value.id.isEmpty) {
      // Now it has a place in the library, and so do the looks it had, so
      // saving after an undo changes it rather than keeping another.
      Avatar placed(Avatar look) =>
          look.id.isEmpty ? look.copyWith(id: kept.id) : look;
      _undo.setAll(0, _undo.map(placed).toList());
      _redo.setAll(0, _redo.map(placed).toList());
      // Typing may have changed it while it was being written.
      _set(placed(avatar.value));
    }
    return kept;
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(avatar.value);
    _renaming = false;
    _set(_undo.removeLast());
    _history();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(avatar.value);
    _renaming = false;
    _set(_redo.removeLast());
    _history();
  }

  void _change(Avatar next) {
    if (next == avatar.value) return;
    _undo.add(avatar.value);
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
    _pristine = false;
    _set(next);
    _history();
  }

  void _set(Avatar next) {
    avatar.value = next;
    // Remembered a moment later, so a burst of edits writes once.
    _remember?.cancel();
    _remember = Timer(const Duration(milliseconds: 400), () {
      library.writeCurrent(avatar.value);
    });
  }

  void _history() {
    canUndo.value = _undo.isNotEmpty;
    canRedo.value = _redo.isNotEmpty;
  }

  void dispose() {
    if (_remember?.isActive ?? false) {
      _remember!.cancel();
      library.writeCurrent(avatar.value);
    }
    isSaved.dispose();
    avatar.dispose();
    move.dispose();
    canUndo.dispose();
    canRedo.dispose();
  }
}
