import 'dart:developer' as developer;

import 'package:just_signals/just_signals.dart';

import 'avatar_styles.dart';
import 'dicebear_api.dart';

/// One generated avatar.
class Avatar {
  const Avatar({required this.name, required this.style, required this.svg});

  /// The seed: the name as typed, trimmed. May be empty.
  final String name;
  final String style;
  final String svg;

  AvatarCredit? get credit => AvatarCredit.fromSvg(svg);

  /// "avatar-tom-jerry.png"; the style stands in for an empty name.
  String get fileName {
    final slug = (name.isEmpty ? style : name)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final short = slug.length > 40 ? slug.substring(0, 40) : slug;
    return short.isEmpty ? 'avatar.png' : 'avatar-$short.png';
  }
}

sealed class AvatarState {
  const AvatarState();
}

final class AvatarLoading extends AvatarState {
  const AvatarLoading();
}

final class AvatarReady extends AvatarState {
  const AvatarReady(this.avatar);

  final Avatar avatar;
}

final class AvatarFailed extends AvatarState {
  const AvatarFailed(this.message);

  final String message;
}

/// The chosen style, the name, and the avatar they make.
class AvatarStore {
  AvatarStore({required this._api});

  final DiceBearApi _api;

  final Signal<String> style = Signal<String>(avatarStyles.first);
  final Signal<AvatarState> state = Signal<AvatarState>(const AvatarLoading());

  String _name = '';
  int _latestRequest = 0;
  bool _disposed = false;

  String get name => _name;

  /// Fetches the avatar for [name] in [style], each defaulting to the
  /// current one. When requests overlap, only the newest one's answer shows.
  Future<void> generate({String? name, String? style}) async {
    if (_disposed) return;
    if (name != null) _name = name.trim();
    if (style != null) this.style.value = style;
    final request = ++_latestRequest;
    final seed = _name;
    final chosenStyle = this.style.value;
    state.value = const AvatarLoading();

    AvatarState next;
    try {
      final svg = await _api.fetchSvg(chosenStyle, seed);
      next = AvatarReady(Avatar(name: seed, style: chosenStyle, svg: svg));
    } catch (error, stackTrace) {
      developer.log(
        'Failed to load the $chosenStyle avatar',
        error: error,
        stackTrace: stackTrace,
      );
      next = const AvatarFailed(
        'Could not load the avatar. Check your connection and try again.',
      );
    }
    if (_disposed || request != _latestRequest) return;
    state.value = next;
  }

  void dispose() {
    _disposed = true;
    style.dispose();
    state.dispose();
  }
}
