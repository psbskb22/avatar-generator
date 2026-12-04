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
    this.blink = false,
    this.backdrop = true,
    this.framing = AvatarFraming.fit,
    this.semanticLabel,
  });

  final Avatar avatar;
  final AvatarMove move;

  /// How far into [move], in seconds.
  final double time;

  /// Whether its eyes are shut.
  final bool blink;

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
            blink,
            backdrop,
            framing,
            MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
          ),
        ),
      ),
    );
  }
}

/// [avatar] doing [move] over and over, frame by frame as an animation of
/// it is made: what an exported GIF will look like, blinks and all. Still
/// when the device asks for less motion.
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
    final time = timing.seconds * _frame / timing.frames;
    return AvatarPicture(
      avatar: widget.avatar,
      move: widget.move,
      time: time,
      blink: blinksAt(timing, time),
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
    this.blink,
    this.backdrop,
    this.framing,
    this.pixelRatio,
  );

  final AvatarRenderer renderer;
  final Avatar avatar;
  final AvatarMove move;
  final double time;
  final bool blink;
  final bool backdrop;
  final AvatarFraming Function(Size size) framing;
  final double pixelRatio;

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
      blink: blink,
      backdrop: backdrop,
      framing: framing,
      pixelRatio: pixelRatio,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) =>
      old.avatar != avatar ||
      old.move != move ||
      old.time != time ||
      old.blink != blink ||
      old.pixelRatio != pixelRatio ||
      old.backdrop != backdrop ||
      old.framing != framing ||
      old.renderer != renderer;
}
