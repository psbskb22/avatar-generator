import 'dart:io';

import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:avatar_generator/app/settings.dart';
import 'package:avatar_generator/app/studio/studio_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_storage.dart';

void main() {
  test('the version shown is the one in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, version);
  });

  group('settings', () {
    test('start as the device is set', () async {
      final settings = AppSettings(storage: MemoryStorage());
      await settings.load();
      expect(settings.themeMode.value, ThemeMode.system);
    });

    test('remember the theme, and ignore one they can’t read', () async {
      final storage = MemoryStorage();
      await AppSettings(storage: storage).setThemeMode(ThemeMode.light);
      final again = AppSettings(storage: storage);
      await again.load();
      expect(again.themeMode.value, ThemeMode.light);

      storage.values[AppSettings.themeModeKey] = 'sepia';
      await again.load();
      expect(again.themeMode.value, ThemeMode.system);
    });
  });

  test('window sizes follow Material’s classes', () {
    expect(WindowSize.ofWidth(390), WindowSize.compact);
    expect(WindowSize.ofWidth(600), WindowSize.medium);
    expect(WindowSize.ofWidth(1024), WindowSize.expanded);
    expect(WindowSize.ofWidth(1440), WindowSize.large);
    expect(WindowSize.large >= WindowSize.expanded, isTrue);
  });

  group('close-up framings', () {
    // Skeleton units above the ground each should show, top and bottom.
    final bands = {
      'face': (AvatarFraming.face, 300.0, 470.0),
      'torso': (AvatarFraming.torso, 150.0, 330.0),
      'legs': (AvatarFraming.legs, -6.0, 200.0),
      'feet': (AvatarFraming.feet, -12.0, 70.0),
    };
    for (final MapEntry(key: name, value: (framing, bottom, top))
        in bands.entries) {
      test('$name fills the picture, in the middle', () {
        for (final size in const [
          Size(100, 100),
          Size(80, 140),
          Size(160, 90),
        ]) {
          final frame = framing(size);
          final topY = frame.groundY - top * frame.unit;
          final bottomY = frame.groundY - bottom * frame.unit;
          expect(topY, greaterThanOrEqualTo(-0.001));
          expect(bottomY, lessThanOrEqualTo(size.height + 0.001));
          // As much above as below.
          expect(topY, closeTo(size.height - bottomY, 0.001));
          expect(frame.centerX, size.width / 2);
        }
      });
    }
  });
}
