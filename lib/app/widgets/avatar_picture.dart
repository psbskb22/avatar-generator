import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:just_di/just_di.dart';
import 'package:material_ui/material_ui.dart';

/// A still picture of [avatar], drawn straight onto the screen: for
/// thumbnails, presets and previews.
class AvatarPicture extends StatelessWidget {
  const AvatarPicture({
    super.key,
    required this.avatar,
    this.move = AvatarMove.idle,
    this.time = 0,
    this.backdrop = true,
    this.framing = AvatarFraming.fit,
  });

  final Avatar avatar;
  final AvatarMove move;

  /// How far into [move], in seconds.
  final double time;

  /// Whether to draw the avatar's backdrop behind it.
  final bool backdrop;

  /// Where the avatar goes in the picture.
  final AvatarFraming Function(Size size) framing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: avatar.name.isEmpty ? 'Avatar' : 'Avatar of ${avatar.name}',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AvatarPainter(
            JustDi.get<AvatarRenderer>(),
            avatar,
            move,
            time,
            backdrop,
            framing,
          ),
        ),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(
    this.renderer,
    this.avatar,
    this.move,
    this.time,
    this.backdrop,
    this.framing,
  );

  final AvatarRenderer renderer;
  final Avatar avatar;
  final AvatarMove move;
  final double time;
  final bool backdrop;
  final AvatarFraming Function(Size size) framing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    renderer.paint(
      canvas,
      size,
      avatar,
      move: move,
      time: time,
      backdrop: backdrop,
      framing: framing,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) =>
      old.avatar != avatar ||
      old.move != move ||
      old.time != time ||
      old.backdrop != backdrop ||
      old.framing != framing ||
      old.renderer != renderer;
}
