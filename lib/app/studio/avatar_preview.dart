import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:flutter/scheduler.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// The avatar, alive in front of its backdrop, which scrolls by while it
/// walks or runs. [actions] sit along the bottom.
class AvatarPreview extends StatefulWidget {
  const AvatarPreview({
    super.key,
    required this.studio,
    required this.scene,
    this.actions = const [],
  });

  final Studio studio;
  final AvatarScene scene;
  final List<Widget> actions;

  @override
  State<AvatarPreview> createState() => _AvatarPreviewState();
}

class _AvatarPreviewState extends State<AvatarPreview>
    with SingleTickerProviderStateMixin {
  /// How far the ground has gone by, in skeleton units.
  final ValueNotifier<double> _scroll = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.studio.move.addListener(_follow);
    _follow();
  }

  @override
  void dispose() {
    widget.studio.move.removeListener(_follow);
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls the ground while the avatar is going somewhere.
  void _follow() {
    final moving = widget.studio.move.value.groundSpeed > 0;
    if (moving && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!moving && _ticker.isActive) {
      _ticker.stop();
    }
  }

  /// Where the avatar stands: as big as fits above the buttons.
  AvatarFraming _framing(Size size) {
    final buttons = widget.actions.isEmpty ? 0.0 : 60.0;
    final room = Size(
      size.width,
      (size.height - buttons).clamp(1.0, double.infinity),
    );
    return AvatarFraming.fit(room);
  }

  void _tick(Duration elapsed) {
    final seconds = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _scroll.value += widget.studio.move.value.groundSpeed * seconds;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: SignalBuilder2<Avatar, AvatarMove>(
        signal1: widget.studio.avatar,
        signal2: widget.studio.move,
        builder: (context, avatar, move, _) => Stack(
          fit: StackFit.expand,
          children: [
            if (avatar.backdrop == Backdrop.none)
              ColoredBox(color: scheme.surfaceContainerHighest)
            else
              ClipRect(
                child: CustomPaint(
                  painter: BackdropPainter(
                    backdrop: avatar.backdrop,
                    color: avatar.backdropColor,
                    scroll: _scroll,
                    layout: _framing,
                  ),
                ),
              ),
            ExcludeSemantics(
              child: widget.scene.build(
                avatar: avatar,
                move: move,
                framing: _framing,
              ),
            ),
            Semantics(
              label:
                  '${avatar.name.isEmpty ? 'Your avatar' : avatar.name}, '
                  '${move.label.toLowerCase()}',
              image: true,
              child: const SizedBox.expand(),
            ),
            if (avatar.name.isNotEmpty)
              Positioned(
                left: 12,
                top: 12,
                right: 12,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _NameTag(name: avatar.name),
                ),
              ),
            if (widget.actions.isNotEmpty)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                // Smaller, rather than cut off, on a narrow phone with large
                // text.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, action) in widget.actions.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        action,
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NameTag extends StatelessWidget {
  const _NameTag({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
      ),
    );
  }
}

/// A chip for each of the avatar's moves; the chosen one plays.
class MovePicker extends StatelessWidget {
  const MovePicker({super.key, required this.studio, this.wrap = false});

  final Studio studio;

  /// Whether the chips wrap onto more lines, instead of scrolling across.
  final bool wrap;

  static IconData iconOf(AvatarMove move) => switch (move) {
    AvatarMove.idle => Icons.accessibility_new,
    AvatarMove.walk => Icons.directions_walk,
    AvatarMove.run => Icons.directions_run,
    AvatarMove.wave => Icons.waving_hand,
    AvatarMove.nod => Icons.thumb_up_alt_outlined,
    AvatarMove.dance => Icons.music_note,
    AvatarMove.jump => Icons.keyboard_double_arrow_up,
    AvatarMove.cheer => Icons.celebration,
  };

  @override
  Widget build(BuildContext context) {
    return SignalBuilder<AvatarMove>(
      signal: studio.move,
      builder: (context, current, _) {
        final chips = [
          for (final move in AvatarMove.values)
            ChoiceChip(
              avatar: Icon(iconOf(move)),
              label: Text(move.label),
              selected: move == current,
              showCheckmark: false,
              onSelected: (_) => studio.move.value = move,
            ),
        ];
        if (wrap) return Wrap(spacing: 8, runSpacing: 8, children: chips);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            children: [
              for (final chip in chips)
                Padding(padding: const EdgeInsets.only(right: 8), child: chip),
            ],
          ),
        );
      },
    );
  }
}
