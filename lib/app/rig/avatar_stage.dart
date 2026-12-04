import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:just_game_engine/just_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// Hands the engine the avatar's skeletons, atlas and animator graph from
/// memory, instead of from the asset bundle.
void installAvatarAssets(EngineContext context, SpriteAtlas atlas) {
  context.skeletons2D.readText = (path) async =>
      avatarSkeleton(shapeOfSkeletonPath(path)).encode();
  context.sprites = _AtlasLoader(atlas);
  context.animatorGraphs = (path) async =>
      AnimatorGraph.parse(avatarAnimatorGraph());
}

/// Serves the one atlas the parts were painted into, whatever the path.
final class _AtlasLoader extends SpriteAssetLoader {
  _AtlasLoader(this.atlas);
  final SpriteAtlas atlas;

  @override
  Future<ui.Image> loadImage(String path) async => atlas.pages.first.image!;

  @override
  Future<SpriteAtlas> loadAtlas(String path) async => atlas;
}

/// The live avatar: a just_game_engine world with the avatar's skeleton in
/// it, played by an animator that crossfades between moves.
///
/// Each body shape has its own skeleton, and loading one takes a frame or
/// two, so the stage holds one avatar for each shape, every one posed and
/// dressed all along, and shows only the one of the shape worn: changing
/// shape never shows a skeleton before it is dressed.
final class AvatarStage {
  AvatarStage._(this.engine, this._entities, this._shown);

  /// Starts an engine showing [avatar], its parts drawn from [atlas].
  static Future<AvatarStage> start(SpriteAtlas atlas, Avatar avatar) async {
    final engine = Engine(
      config: const EngineConfig(
        defaultSystems: {
          DefaultSystem.rendering,
          DefaultSystem.skeletons2D,
          DefaultSystem.animation,
        },
      ),
    );
    await engine.initialize();
    installAvatarAssets(engine.context, atlas);
    for (final shape in BodyShape.values) {
      await engine.context.skeletons2D.load(skeletonPathFor(shape));
    }
    engine.rendering.backgroundColor = const Color(0x00000000);
    engine.world.addSystem(AvatarLookSystem());
    final entities = {
      for (final shape in BodyShape.values)
        shape: engine.world.createEntityWithComponents([
          TransformComponent(),
          Skeleton2DComponent(skeleton: skeletonPathFor(shape)),
          AnimatorComponent(graphPath: avatarAnimatorPath),
          AvatarLookComponent(avatar.copyWith(body: shape)),
        ], name: 'Avatar (${shape.name})'),
    };
    for (final MapEntry(key: shape, value: entity) in entities.entries) {
      if (shape == avatar.body) continue;
      entity.getComponent<TransformComponent>()!
        ..position.setValues(_away, 0, 0)
        ..capturePrevious();
    }
    engine.start();
    return AvatarStage._(engine, entities, avatar.body);
  }

  /// Where the avatars not shown stand: far out of any view.
  static const _away = 1e6;

  final Engine engine;
  final Map<BodyShape, Entity> _entities;
  BodyShape _shown;
  (AvatarFraming, Size)? _framed;

  /// Dresses the avatar as [avatar] says.
  void show(Avatar avatar) {
    // Every shape wears the look, so whichever is shown next is ready.
    for (final MapEntry(key: shape, value: entity) in _entities.entries) {
      entity.getComponent<AvatarLookComponent>()!.avatar = avatar.copyWith(
        body: shape,
      );
    }
    if (avatar.body == _shown) return;
    _shown = avatar.body;
    if (_framed case (final framing, final size)) frame(framing, size);
  }

  /// Crossfades to [move].
  void play(AvatarMove move) {
    for (final entity in _entities.values) {
      entity.getComponent<AnimatorComponent>()!.setInt('move', move.index);
    }
  }

  /// Stands the avatar where [framing] says in a view of [size], whose
  /// middle is the world's (0, 0).
  void frame(AvatarFraming framing, Size size) {
    _framed = (framing, size);
    final x = framing.centerX - size.width / 2;
    final y = framing.groundY - size.height / 2;
    for (final MapEntry(key: shape, value: entity) in _entities.entries) {
      final transform = entity.getComponent<TransformComponent>()!;
      transform.position.setValues(shape == _shown ? x : x + _away, y, 0);
      transform.scale.setValues(framing.unit, framing.unit, 1);
      // Nothing moves the avatar, so where it was is where it is: drawing
      // between the two must not slide it from where it stood before.
      transform.capturePrevious();
    }
  }

  Future<void> dispose() => engine.dispose();
}

/// Draws the avatar in any pose into any canvas, with the engine's own
/// skeleton drawing: what images and animations are made from.
final class AvatarRenderer {
  AvatarRenderer(this.atlas);

  final SpriteAtlas atlas;
  final World _world = World();
  late final Entity _owner = _world.createEntityWithComponents([
    TransformComponent(),
  ], name: 'Frame');
  final Map<BodyShape, Skeleton2DData> _data = {};

  /// Paints [avatar] doing [move], [time] seconds in, onto [canvas] of
  /// [size] — its backdrop behind it unless [backdrop] is false — placed
  /// as [framing] says, its eyes shut if [blink].
  ///
  /// The ground scrolls by as it walks or runs. With [loop] (seconds), the
  /// backdrop is the same at `time + loop` as at [time], for animations.
  void paint(
    Canvas canvas,
    Size size,
    Avatar avatar, {
    AvatarMove move = AvatarMove.idle,
    double time = 0,
    bool backdrop = true,
    bool blink = false,
    AvatarFraming Function(Size size) framing = AvatarFraming.fit,
    double? loop,
  }) {
    final frame = framing(size);
    if (backdrop) {
      paintBackdrop(
        canvas,
        size,
        avatar.backdrop,
        color: avatar.backdropColor,
        groundY: frame.groundY,
        unit: frame.unit,
        scroll: move.groundSpeed * time,
        loop: loop == null ? null : move.groundSpeed * loop,
      );
    }
    final data = _data[avatar.body] ??= Skeleton2DData.of(
      avatarSkeleton(avatar.body),
    );
    final component = Skeleton2DComponent(
      skeleton: skeletonPathFor(avatar.body),
    );
    final instance = Skeleton2DInstance(component.skeleton, data, atlas);
    component.instance = instance;
    dressAvatar(instance, avatar);
    final pose = instance.pose..setSetup();
    final clip = data.clipNamed(move.name);
    if (clip != null && clip.duration > 0) {
      pose.sample(clip, time % clip.duration);
    }
    if (blink) instance.setAttachment('lids', 'lids');
    instance.applyAttachmentOverrides();
    tintAvatar(pose, avatarSlotColors(avatar));
    instance
      ..endStep()
      ..beginStep();

    final transform = _owner.getComponent<TransformComponent>()!;
    transform.position.setValues(frame.centerX, frame.groundY, 0);
    transform.scale.setValues(frame.unit, frame.unit, 1);
    transform.capturePrevious();
    Skeleton2DRenderItem(component).render(
      canvas,
      RenderContext(world: _world, size: size, interpolation: 1),
      _owner,
    );
  }

  /// [paint] into a new image [width] × [height] pixels.
  Future<ui.Image> image(
    Avatar avatar, {
    required int width,
    required int height,
    AvatarMove move = AvatarMove.idle,
    double time = 0,
    bool backdrop = true,
    bool blink = false,
    AvatarFraming Function(Size size) framing = AvatarFraming.fit,
    double? loop,
  }) {
    final recorder = ui.PictureRecorder();
    final size = Size(width.toDouble(), height.toDouble());
    paint(
      Canvas(recorder, Offset.zero & size),
      size,
      avatar,
      move: move,
      time: time,
      backdrop: backdrop,
      blink: blink,
      framing: framing,
      loop: loop,
    );
    final picture = recorder.endRecording();
    return picture.toImage(width, height).whenComplete(picture.dispose);
  }
}
