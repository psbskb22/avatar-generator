import 'dart:developer' as developer;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:avatar_generator/app/widgets/adaptive.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Asks how to make an image of [avatar] — a picture or an animation,
/// how much of it, with or without its backdrop — then saves or shares it.
/// A sheet from the bottom on phones, a dialog elsewhere. Says how that
/// went in a snack bar.
Future<void> showExportDialog(
  BuildContext context, {
  required Avatar avatar,
  required AvatarMove move,
  required AvatarExporter exporter,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final width = MediaQuery.sizeOf(context).width;
  final String? message;
  if (WindowSize.of(context).isCompact) {
    message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ExportDialog(
        avatar: avatar,
        move: move,
        exporter: exporter,
        sheet: true,
      ),
    );
  } else {
    message = await showDialog<String>(
      context: context,
      builder: (context) =>
          ExportDialog(avatar: avatar, move: move, exporter: exporter),
    );
  }
  if (message != null) showMessageWith(messenger, width, message);
}

/// The choices, a preview of the result, and Save and Share. Pops with a
/// sentence saying what happened, or null when cancelled.
class ExportDialog extends StatefulWidget {
  const ExportDialog({
    super.key,
    required this.avatar,
    required this.move,
    required this.exporter,
    this.sheet = false,
  });

  final Avatar avatar;
  final AvatarMove move;
  final AvatarExporter exporter;

  /// Whether it is in a sheet from the bottom, not a dialog.
  final bool sheet;

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  late ExportOptions _options = ExportOptions(
    move: widget.move,
    backdrop: widget.avatar.backdrop != Backdrop.none,
  );

  /// How far making the file is, while it is being made.
  double? _progress;
  bool get _busy => _progress != null;

  final GlobalKey _shareKey = GlobalKey();

  Future<void> _run({required bool share}) async {
    setState(() => _progress = 0);
    final shareBox = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = shareBox == null
        ? null
        : shareBox.localToGlobal(Offset.zero) & shareBox.size;
    String? result;
    try {
      final file = await widget.exporter.make(
        widget.avatar,
        _options,
        onProgress: (done) {
          if (mounted) setState(() => _progress = done);
        },
      );
      if (share) {
        await widget.exporter.share(
          file,
          title: widget.avatar.name.isEmpty
              ? 'My avatar'
              : 'Avatar of ${widget.avatar.name}',
          origin: origin,
        );
      } else {
        result = await widget.exporter.save(file);
      }
    } on PlatformException catch (error) {
      result = error.code == 'PERMISSION_DENIED'
          ? error.message ?? 'Allow access to your photos to save avatars.'
          : 'Could not save the image.';
    } catch (error, stackTrace) {
      developer.log('Export failed', error: error, stackTrace: stackTrace);
      result = share
          ? 'Could not share the image.'
          : 'Could not save the image.';
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  void _set(ExportOptions options) {
    selectionFeedback();
    setState(() => _options = options);
  }

  Widget _preview(ThemeData theme) {
    final options = _options;
    final (width, height) = options.size;
    final gif = options.format == ExportFormat.gif;
    final timing = animationTiming(options.move);
    final picture = gif
        ? AnimatedAvatarPicture(
            avatar: widget.avatar,
            move: options.move,
            backdrop: options.backdrop,
            framing: options.framing.layout,
          )
        : AvatarPicture(
            avatar: widget.avatar,
            backdrop: options.backdrop,
            framing: options.framing.layout,
          );
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 200,
            width: 200 * width / height,
            child: CustomPaint(
              // Squares show through where the picture is clear.
              painter: _Checks(
                theme.colorScheme.surfaceContainerHighest,
                theme.colorScheme.surfaceContainerHigh,
              ),
              child: picture,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          gif
              ? '$width × $height · ${timing.frames} frames, '
                    '${timing.seconds.toStringAsFixed(1)} s, looping'
              : '$width × $height pixels',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _choices(ThemeData theme) {
    final options = _options;
    final hasBackdrop = widget.avatar.backdrop != Backdrop.none;
    final gif = options.format == ExportFormat.gif;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ExportFormat>(
          segments: [
            for (final format in ExportFormat.values)
              ButtonSegment(
                value: format,
                label: Text(format.label),
                icon: Icon(
                  format == ExportFormat.png
                      ? Icons.image_outlined
                      : Icons.gif_box_outlined,
                ),
              ),
          ],
          selected: {options.format},
          showSelectedIcon: false,
          onSelectionChanged: _busy
              ? null
              : (selected) => _set(options.copyWith(format: selected.first)),
        ),
        const SizedBox(height: 12),
        SegmentedButton<ExportFraming>(
          segments: [
            for (final framing in ExportFraming.values)
              ButtonSegment(
                value: framing,
                label: Text(framing.label),
                icon: Icon(
                  framing == ExportFraming.fullBody
                      ? Icons.accessibility_new
                      : Icons.portrait_outlined,
                ),
              ),
          ],
          selected: {options.framing},
          showSelectedIcon: false,
          onSelectionChanged: _busy
              ? null
              : (selected) => _set(options.copyWith(framing: selected.first)),
        ),
        if (gif) ...[
          const SizedBox(height: 16),
          DropdownMenu<AvatarMove>(
            initialSelection: options.move,
            label: const Text('Move'),
            leadingIcon: Icon(MovePicker.iconOf(options.move)),
            expandedInsets: EdgeInsets.zero,
            enabled: !_busy,
            dropdownMenuEntries: [
              for (final move in AvatarMove.values)
                DropdownMenuEntry(
                  value: move,
                  label: move.label,
                  leadingIcon: Icon(MovePicker.iconOf(move)),
                ),
            ],
            onSelected: (move) {
              if (move != null) _set(options.copyWith(move: move));
            },
          ),
        ],
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Backdrop'),
          subtitle: Text(
            hasBackdrop
                ? options.backdrop
                      ? widget.avatar.backdrop.label
                      : 'Clear around the avatar'
                : 'This avatar has none',
          ),
          value: options.backdrop && hasBackdrop,
          onChanged: _busy || !hasBackdrop
              ? null
              : (on) => _set(options.copyWith(backdrop: on)),
        ),
        if (_busy) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _progress == 0 ? null : _progress,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          Text(
            gif ? 'Making the animation…' : 'Making the picture…',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _shareButton() => OutlinedButton.icon(
    key: _shareKey,
    onPressed: _busy ? null : () => _run(share: true),
    icon: const Icon(Icons.share_outlined),
    label: const Text('Share'),
  );

  Widget _saveButton() => FilledButton.icon(
    onPressed: _busy ? null : () => _run(share: false),
    icon: const Icon(Icons.download),
    label: const Text('Save'),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget body;
    if (widget.sheet) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Save or share',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _preview(theme),
            const SizedBox(height: 16),
            _choices(theme),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.exporter.canShare) ...[
                  Expanded(child: _shareButton()),
                  const SizedBox(width: 12),
                ],
                Expanded(child: _saveButton()),
              ],
            ),
          ],
        ),
      );
    } else {
      body = AlertDialog(
        title: const Text('Save or share'),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _preview(theme),
              const SizedBox(height: 16),
              _choices(theme),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          if (widget.exporter.canShare) _shareButton(),
          _saveButton(),
        ],
      );
    }
    // Not closed by a tap outside or Back while the file is being made.
    return PopScope(canPop: !_busy, child: body);
  }
}

/// A checkerboard, as image editors show clear pixels.
class _Checks extends CustomPainter {
  _Checks(this.light, this.dark);

  final Color light, dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final paint = Paint()..color = dark;
    const cell = 12.0;
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = y.isEven ? 0 : 1; x * cell < size.width; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Checks old) => old.light != light || old.dark != dark;
}
