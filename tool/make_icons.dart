// Draws the app's icon and writes it for every platform:
//
//   flutter test tool/make_icons.dart
//
// The avatar in it is drawn by the app's own renderer, from the same parts
// as every avatar in the app.
import 'dart:io';
import 'dart:ui';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'icons/icon_files.dart';

/// Who waves from the icon.
const iconAvatar = Avatar(
  skin: Color(0xFFC98E5B),
  eyes: EyeStyle.happy,
  brows: BrowStyle.soft,
  mouth: MouthStyle.grin,
  hair: HairStyle.swept,
  hairColor: Color(0xFF3B2416),
  top: TopStyle.hoodie,
  topColor: Color(0xFF00897B),
  backdrop: Backdrop.none,
);

/// [iconAvatar] with every colour white.
final _allWhite = iconAvatar.copyWith(
  skin: const Color(0xFFFFFFFF),
  hairColor: const Color(0xFFFFFFFF),
  topColor: const Color(0xFFFFFFFF),
);

/// Warm, as the app's orange theme and its sunrise backdrop.
const _sky = [Color(0xFFFFC46B), Color(0xFFFF8A50), Color(0xFFF0607E)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('draws the app icon', () async {
    final renderer = AvatarRenderer(await buildAvatarAtlas());

    /// The avatar waving, from the top of its hair down past its
    /// shoulders: that much of it [scale] of the square tall.
    void avatar(
      Canvas canvas,
      double size,
      double scale, [
      Avatar look = iconAvatar,
    ]) {
      // Skeleton units above the ground: hair's top, and the chest.
      const top = 484.0, bottom = 262.0;
      final unit = size * scale / (top - bottom);
      final groundY = size / 2 + (top + bottom) / 2 * unit;
      renderer.paint(
        canvas,
        Size.square(size),
        look,
        move: AvatarMove.wave,
        time: 0.2,
        backdrop: false,
        // A little to the side, so the head and the waving hand together
        // are in the middle.
        framing: (_) => AvatarFraming(groundY, unit, size / 2 + 26 * unit),
      );
    }

    await writeIcons(
      AppIcon(
        background: (canvas, size) => fillGradient(canvas, size, _sky),
        foreground: avatar,
        monochrome: (canvas, size, scale) {
          // The avatar all in white, but for its dark lines, which go
          // see-through: the face and hand still show in one colour.
          canvas.saveLayer(
            Offset.zero & Size.square(size),
            Paint()..colorFilter = _whiteWhereLight,
          );
          avatar(canvas, size, scale, _allWhite);
          canvas.restore();
        },
      ),
      root: Directory.current,
    );
  });
}

/// White, as solid as the pixel is light: dark outlines go see-through.
const _whiteWhereLight = ColorFilter.matrix([
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  4 * 0.2126, 4 * 0.7152, 4 * 0.0722, 1, -4 * 150, //
]);
