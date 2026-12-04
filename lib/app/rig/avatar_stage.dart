import 'dart:math' as math;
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

/// Skeleton units to one square of the pixel style: about a hundred from
/// the avatar's feet to the top of its head.
const pixelArtUnits = 5.0;

/// Which of the avatar's slots to draw.
enum _Slots { all, body, shadow }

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
  /// In the pixel style each square is a whole number of the screen's
  /// pixels: [pixelRatio] says how many of those a unit of [canvas] has.
  void paint(
    Canvas canvas,
    Size size,
    Avatar avatar, {
    AvatarMove move = AvatarMove.idle,
    double time = 0,
    bool backdrop = true,
    bool blink = false,
    AvatarFraming Function(Size size) framing = AvatarFraming.fit,
    double pixelRatio = 1,
  }) {
    final frame = framing(size);
    if (avatar.style == ArtStyle.pixel) {
      _paintPixels(
        canvas,
        size,
        avatar,
        frame,
        move: move,
        time: time,
        backdrop: backdrop,
        blink: blink,
        pixelRatio: pixelRatio,
      );
      return;
    }
    if (backdrop) _paintBackdrop(canvas, size, avatar, frame);
    _paintSkeleton(canvas, size, avatar, frame, move, time, blink: blink);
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
    );
    final picture = recorder.endRecording();
    return picture.toImage(width, height).whenComplete(picture.dispose);
  }

  void _paintBackdrop(
    Canvas canvas,
    Size size,
    Avatar avatar,
    AvatarFraming frame,
  ) => paintBackdrop(
    canvas,
    size,
    avatar.backdrop,
    color: avatar.backdropColor,
    groundY: frame.groundY,
    unit: frame.unit,
  );

  /// The avatar's skeleton, posed, dressed and drawn: [slots] says which
  /// of its slots.
  void _paintSkeleton(
    Canvas canvas,
    Size size,
    Avatar avatar,
    AvatarFraming frame,
    AvatarMove move,
    double time, {
    bool blink = false,
    _Slots slots = _Slots.all,
  }) {
    final data = _data[avatar.body] ??= Skeleton2DData.of(
      avatarSkeleton(avatar.body),
    );
    final component = Skeleton2DComponent(
      skeleton: skeletonPathFor(avatar.body),
    );
    final instance = Skeleton2DInstance(component.skeleton, data, atlas);
    component.instance = instance;
    dressAvatar(instance, avatar);
    switch (slots) {
      case _Slots.all:
        break;
      case _Slots.body:
        instance.setAttachment('shadow', '');
      case _Slots.shadow:
        for (final slot in avatarSlotNames) {
          if (slot != 'shadow') instance.setAttachment(slot, '');
        }
    }
    final pose = instance.pose..setSetup();
    final clip = data.clipNamed(move.name);
    if (clip != null && clip.duration > 0) {
      pose.sample(clip, time % clip.duration);
    }
    if (blink && slots != _Slots.shadow) instance.setAttachment('lids', 'lids');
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

  /// The pixel style: the scene drawn small, a square for each
  /// [pixelArtUnits] units, then each square drawn big and sharp. The
  /// avatar's edges are all or nothing, with a dark line round it, and its
  /// shadow is see-through, as the cartoon's.
  void _paintPixels(
    Canvas canvas,
    Size size,
    Avatar avatar,
    AvatarFraming frame, {
    required AvatarMove move,
    required double time,
    required bool backdrop,
    required bool blink,
    required double pixelRatio,
  }) {
    // How big a square is: a whole number of the screen's pixels.
    final square =
        math.max(1, (pixelArtUnits * frame.unit * pixelRatio).round()) /
        pixelRatio;
    // The squares' edges run down the avatar's middle and along its feet,
    // so it is drawn the same either side, whatever the size.
    double snap(double v) => (v * pixelRatio).round() / pixelRatio;
    final left = snap(frame.centerX) % square - square;
    final top = snap(frame.groundY) % square - square;
    final columns = ((size.width - left) / square).ceil();
    final rows = ((size.height - top) / square).ceil();
    final grid = Rect.fromLTWH(left, top, columns * square, rows * square);
    final small = Rect.fromLTWH(0, 0, columns.toDouble(), rows.toDouble());

    /// What [draw] draws, a pixel a square; with [samples], each pixel the
    /// average of samples × samples drawn for it.
    ui.Image shrink(void Function(Canvas canvas) draw, {int samples = 1}) {
      final recorder = ui.PictureRecorder();
      draw(
        Canvas(recorder)
          ..scale(samples / square)
          ..translate(-left, -top),
      );
      final picture = recorder.endRecording();
      final image = picture.toImageSync(columns * samples, rows * samples);
      picture.dispose();
      if (samples == 1) return image;
      final average = ui.PictureRecorder();
      // Halving with bilinear sampling averages each 2 × 2 exactly.
      Canvas(average).drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        small,
        Paint()..filterQuality = FilterQuality.low,
      );
      image.dispose();
      final averaged = average.endRecording();
      final result = averaged.toImageSync(columns, rows);
      averaged.dispose();
      return result;
    }

    void enlarge(ui.Image image, {ColorFilter? filter, Offset by = .zero}) =>
        canvas.drawImageRect(
          image,
          small,
          grid.shift(by * square),
          Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = filter,
        );

    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    if (backdrop && avatar.backdrop != Backdrop.none) {
      final back = shrink((c) => _paintBackdrop(c, size, avatar, frame));
      enlarge(back);
      back.dispose();
    }
    final shadow = shrink(
      (c) => _paintSkeleton(c, size, avatar, frame, move, time, slots: .shadow),
    );
    canvas.saveLayer(grid, Paint()..color = const Color(0x30000000));
    enlarge(shadow, filter: _shadowEdges);
    canvas.restore();
    shadow.dispose();

    final body = shrink(
      (c) => _paintSkeleton(
        c,
        size,
        avatar,
        frame,
        move,
        time,
        blink: blink,
        slots: .body,
      ),
      samples: 2,
    );
    for (final by in const [
      Offset(-1, 0),
      Offset(1, 0),
      Offset(0, -1),
      Offset(0, 1),
    ]) {
      enlarge(body, filter: _outlineEdges, by: by);
    }
    enlarge(body, filter: _solidEdges);
    body.dispose();
    canvas.restore();
  }
}

/// Every pixel more than half there drawn whole, the rest not at all.
const _solidEdges = ColorFilter.matrix([
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 255, -127 * 255, //
]);

/// [_solidEdges], all in the dark line drawn round the avatar.
const _outlineEdges = ColorFilter.matrix([
  0, 0, 0, 0, 0x22, //
  0, 0, 0, 0, 0x1A, //
  0, 0, 0, 0, 0x17, //
  0, 0, 0, 255, -127 * 255, //
]);

/// The shadow (under a fifth there) drawn solid black where it is more
/// than half there, for a layer to make see-through.
const _shadowEdges = ColorFilter.matrix([
  0, 0, 0, 0, 0, //
  0, 0, 0, 0, 0, //
  0, 0, 0, 0, 0, //
  0, 0, 0, 255, -23 * 255, //
]);
