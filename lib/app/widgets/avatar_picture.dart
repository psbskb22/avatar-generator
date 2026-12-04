import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:flutter/scheduler.dart';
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
    this.loop,
    this.backdrop = true,
    this.framing = AvatarFraming.fit,
    this.semanticLabel,
  });

  final Avatar avatar;
  final AvatarMove move;

  /// How far into [move], in seconds.
  final double time;

  /// With [time] going round every [loop] seconds, the backdrop goes round
  /// with it, without a jump.
  final double? loop;

  /// Whether to draw the avatar's backdrop behind it.
  final bool backdrop;

  /// Where the avatar goes in the picture.
  final AvatarFraming Function(Size size) framing;

  /// What a screen reader says; by default, whose avatar it is.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label:
          semanticLabel ??
          (avatar.name.isEmpty ? 'Avatar' : 'Avatar of ${avatar.name}'),
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AvatarPainter(
            JustDi.get<AvatarRenderer>(),
            avatar,
            move,
            time,
            loop,
            backdrop,
            framing,
          ),
        ),
      ),
    );
  }
}

/// [avatar] doing [move] over and over, frame by frame as an animation of
/// it is made: what an exported GIF will look like. Still when the device
/// asks for less motion.
class AnimatedAvatarPicture extends StatefulWidget {
  const AnimatedAvatarPicture({
    super.key,
    required this.avatar,
    required this.move,
    this.backdrop = true,
    this.framing = AvatarFraming.fit,
  });

  final Avatar avatar;
  final AvatarMove move;
  final bool backdrop;
  final AvatarFraming Function(Size size) framing;

  @override
  State<AnimatedAvatarPicture> createState() => _AnimatedAvatarPictureState();
}

class _AnimatedAvatarPictureState extends State<AnimatedAvatarPicture>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  var _frame = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _ticker.isActive) {
      _ticker.stop();
      _frame = 0;
    } else if (!still && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(AnimatedAvatarPicture old) {
    super.didUpdateWidget(old);
    if (old.move != widget.move && _ticker.isActive) {
      // From the start of the new move.
      _ticker
        ..stop()
        ..start();
      _frame = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final timing = animationTiming(widget.move);
    final frame =
        (elapsed.inMicroseconds / (timing.delayCs * 10000)).floor() %
        timing.frames;
    if (frame != _frame) setState(() => _frame = frame);
  }

  @override
  Widget build(BuildContext context) {
    final timing = animationTiming(widget.move);
    return AvatarPicture(
      avatar: widget.avatar,
      move: widget.move,
      time: timing.seconds * _frame / timing.frames,
      loop: timing.seconds,
      backdrop: widget.backdrop,
      framing: widget.framing,
    );
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(
    this.renderer,
    this.avatar,
    this.move,
    this.time,
    this.loop,
    this.backdrop,
    this.framing,
  );

  final AvatarRenderer renderer;
  final Avatar avatar;
  final AvatarMove move;
  final double time;
  final double? loop;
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
      loop: loop,
      backdrop: backdrop,
      framing: framing,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) =>
      old.avatar != avatar ||
      old.move != move ||
      old.time != time ||
      old.loop != loop ||
      old.backdrop != backdrop ||
      old.framing != framing ||
      old.renderer != renderer;
}
