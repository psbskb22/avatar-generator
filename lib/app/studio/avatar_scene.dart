import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:just_game_engine/just_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// Where the preview's avatar comes to life. The app's plays it in
/// just_game_engine; tests use a still picture.
abstract interface class AvatarScene {
  /// [avatar] doing [move], placed in its box as [framing] says, with its
  /// backdrop behind it if [backdrop], or else nothing.
  Widget build({
    required Avatar avatar,
    required AvatarMove move,
    required AvatarFraming Function(Size size) framing,
    bool backdrop = false,
  });
}

/// The avatar animated by just_game_engine, on the [stage]. In the pixel
/// style it plays frame by frame instead, as its GIF would, each frame
/// drawn in squares.
final class EngineAvatarScene implements AvatarScene {
  EngineAvatarScene(this.stage);

  final AvatarStage stage;

  @override
  Widget build({
    required Avatar avatar,
    required AvatarMove move,
    required AvatarFraming Function(Size size) framing,
    bool backdrop = false,
  }) => switch (avatar.style) {
    ArtStyle.cartoon => _StageView(
      stage: stage,
      avatar: avatar,
      move: move,
      framing: framing,
    ),
    ArtStyle.pixel => AnimatedAvatarPicture(
      avatar: avatar,
      move: move,
      backdrop: backdrop,
      framing: framing,
    ),
  };
}

class _StageView extends StatefulWidget {
  const _StageView({
    required this.stage,
    required this.avatar,
    required this.move,
    required this.framing,
  });

  final AvatarStage stage;
  final Avatar avatar;
  final AvatarMove move;
  final AvatarFraming Function(Size size) framing;

  @override
  State<_StageView> createState() => _StageViewState();
}

class _StageViewState extends State<_StageView> {
  @override
  void initState() {
    super.initState();
    widget.stage
      ..show(widget.avatar)
      ..play(widget.move);
  }

  @override
  void didUpdateWidget(_StageView old) {
    super.didUpdateWidget(old);
    if (old.avatar != widget.avatar) widget.stage.show(widget.avatar);
    if (old.move != widget.move) widget.stage.play(widget.move);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        widget.stage.frame(widget.framing(size), size);
        // Only to look at: the game view would take the keyboard and keep
        // every key, Tab and the undo shortcut included.
        return ExcludeFocus(
          child: IgnorePointer(
            child: GameWidget(engine: widget.stage.engine, showFPS: false),
          ),
        );
      },
    );
  }
}

/// The avatar standing still, drawn by [AvatarPicture]: for tests, and
/// anywhere the engine can't run.
final class StillAvatarScene implements AvatarScene {
  const StillAvatarScene();

  @override
  Widget build({
    required Avatar avatar,
    required AvatarMove move,
    required AvatarFraming Function(Size size) framing,
    bool backdrop = false,
  }) => AvatarPicture(
    avatar: avatar,
    move: move,
    backdrop: backdrop,
    framing: framing,
  );
}
