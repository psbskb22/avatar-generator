import 'dart:developer' as developer;

import 'package:just_signals/just_signals.dart';
import 'package:just_storage/just_storage.dart';
import 'package:material_ui/material_ui.dart';

/// The app's own preferences, kept in a just_storage key-value storage.
final class AppSettings {
  AppSettings({required this._storage});

  static const themeModeKey = 'themeMode';

  final JustKeyValueStorage _storage;

  /// Light, dark, or as the device is set.
  final Signal<ThemeMode> themeMode = Signal<ThemeMode>(ThemeMode.system);

  /// Reads the preferences; any that can't be read keep their defaults.
  Future<void> load() async {
    try {
      final mode = await _storage.read(themeModeKey);
      themeMode.value = ThemeMode.values.firstWhere(
        (value) => value.name == mode,
        orElse: () => ThemeMode.system,
      );
    } catch (error, stackTrace) {
      developer.log(
        'Could not read the settings',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Uses [mode] from now on, and next time too.
  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _storage.write(themeModeKey, mode.name);
  }

  void dispose() => themeMode.dispose();
}
