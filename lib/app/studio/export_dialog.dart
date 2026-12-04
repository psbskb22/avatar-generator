import 'dart:developer' as developer;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Asks how to make an image of [avatar] — a picture or an animation,
/// how much of it, with or without its backdrop — then saves or shares it.
/// Says how that went in a snack bar.
Future<void> showExportDialog(
  BuildContext context, {
  required Avatar avatar,
  required AvatarMove move,
  required AvatarExporter exporter,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = await showDialog<String>(
    context: context,
    builder: (context) =>
        ExportDialog(avatar: avatar, move: move, exporter: exporter),
  );
  if (message != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// The choices, a preview of the result, and Save and Share. Pops with a
/// sentence saying what happened, or null when cancelled.
class ExportDialog extends StatefulWidget {
  const ExportDialog({
    super.key,
    required this.avatar,
    required this.move,
    required this.exporter,
  });

  final Avatar avatar;
  final AvatarMove move;
  final AvatarExporter exporter;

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

  void _set(ExportOptions options) => setState(() => _options = options);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = _options;
    final (width, height) = options.size;
    final hasBackdrop = widget.avatar.backdrop != Backdrop.none;
    final gif = options.format == ExportFormat.gif;
    return AlertDialog(
      title: const Text('Save or share'),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 180,
                  width: 180 * width / height,
                  child: DecoratedBox(
                    // Shows through where the picture is clear.
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                    ),
                    child: AvatarPicture(
                      avatar: widget.avatar,
                      move: gif ? options.move : AvatarMove.idle,
                      backdrop: options.backdrop,
                      framing: options.framing.layout,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$width × $height pixels',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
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
              onSelectionChanged: _busy
                  ? null
                  : (selected) =>
                        _set(options.copyWith(format: selected.first)),
            ),
            const SizedBox(height: 12),
            SegmentedButton<ExportFraming>(
              segments: [
                for (final framing in ExportFraming.values)
                  ButtonSegment(value: framing, label: Text(framing.label)),
              ],
              selected: {options.framing},
              onSelectionChanged: _busy
                  ? null
                  : (selected) =>
                        _set(options.copyWith(framing: selected.first)),
            ),
            if (gif) ...[
              const SizedBox(height: 16),
              DropdownMenu<AvatarMove>(
                initialSelection: options.move,
                label: const Text('Move'),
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
            SwitchListTile(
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
              LinearProgressIndicator(value: _progress == 0 ? null : _progress),
              const SizedBox(height: 8),
              Text(
                gif ? 'Making the animation…' : 'Making the picture…',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (widget.exporter.canShare)
          OutlinedButton.icon(
            key: _shareKey,
            onPressed: _busy ? null : () => _run(share: true),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Share'),
          ),
        FilledButton.icon(
          onPressed: _busy ? null : () => _run(share: false),
          icon: const Icon(Icons.download),
          label: const Text('Save'),
        ),
      ],
    );
  }
}
