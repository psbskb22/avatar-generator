import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/gallery/gallery_view.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/editor_panel.dart';
import 'package:avatar_generator/app/studio/export_dialog.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:flutter/services.dart';
import 'package:just_di/just_di.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// The editor: the avatar alive on the left or at the top, its moves under
/// it, and everything about it to change beside or below.
class StudioView extends StatefulWidget {
  const StudioView({super.key});

  /// From this width the editor sits beside the avatar.
  static const twoPaneWidth = 840.0;

  @override
  State<StudioView> createState() => _StudioViewState();
}

class _StudioViewState extends State<StudioView> {
  final Studio _studio = JustDi.get<Studio>();
  final AvatarScene _scene = JustDi.get<AvatarScene>();
  final AvatarExporter _exporter = JustDi.get<AvatarExporter>();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// Ctrl+Z (⌘Z) undoes, and Ctrl+Shift+Z or Ctrl+Y redoes, wherever the
  /// focus is: on the web, focus goes back to the page's root when the
  /// page is clicked, out of reach of a Shortcuts widget. Not while typing,
  /// where they undo the typing, nor with a dialog or another page on top.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.keyZ && key != LogicalKeyboardKey.keyY) {
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    if (!(keyboard.isControlPressed || keyboard.isMetaPressed) ||
        keyboard.isAltPressed) {
      return false;
    }
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return false;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return false;
    }
    if (key == LogicalKeyboardKey.keyY || keyboard.isShiftPressed) {
      _studio.redo();
    } else {
      _studio.undo();
    }
    return true;
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _studio.save();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Saved to your avatars'),
            action: SnackBarAction(label: 'View', onPressed: _openGallery),
          ),
        );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not save the avatar.')),
        );
    }
  }

  void _openGallery() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GalleryView(studio: _studio)),
    );
  }

  void _export() => showExportDialog(
    context,
    avatar: _studio.avatar.value,
    move: _studio.move.value,
    exporter: _exporter,
  );

  @override
  Widget build(BuildContext context) {
    final preview = AvatarPreview(
      studio: _studio,
      scene: _scene,
      actions: [
        IconButton.filledTonal(
          tooltip: 'Surprise me',
          onPressed: _studio.randomise,
          icon: const Icon(Icons.casino_outlined),
        ),
        SignalBuilder<bool>(
          signal: _studio.isSaved,
          builder: (context, saved, _) => FilledButton.tonalIcon(
            onPressed: saved ? null : _save,
            // Still plain to see on a bright backdrop once it is saved.
            style: FilledButton.styleFrom(
              disabledBackgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              disabledForegroundColor: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
            icon: Icon(
              saved ? Icons.bookmark_added : Icons.bookmark_add_outlined,
            ),
            label: Text(saved ? 'Saved' : 'Save'),
          ),
        ),
        FilledButton.icon(
          onPressed: _export,
          icon: const Icon(Icons.ios_share),
          label: const Text('Export'),
        ),
      ],
    );
    final moves = MovePicker(studio: _studio);
    final editor = EditorPanel(studio: _studio);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avatar Generator'),
        actions: [
          SignalBuilder<bool>(
            signal: _studio.canUndo,
            builder: (context, can, _) => IconButton(
              tooltip: 'Undo',
              onPressed: can ? _studio.undo : null,
              icon: const Icon(Icons.undo),
            ),
          ),
          SignalBuilder<bool>(
            signal: _studio.canRedo,
            builder: (context, can, _) => IconButton(
              tooltip: 'Redo',
              onPressed: can ? _studio.redo : null,
              icon: const Icon(Icons.redo),
            ),
          ),
          IconButton(
            tooltip: 'Saved avatars',
            onPressed: _openGallery,
            icon: const Icon(Icons.collections_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Wide windows, and phones on their side: the editor beside
            // the avatar. Which way the screen is turned goes by the
            // whole window, so the keyboard opening doesn't switch
            // layouts and take the name field's focus.
            final screen = MediaQuery.sizeOf(context);
            final wide =
                constraints.maxWidth >= StudioView.twoPaneWidth ||
                (constraints.maxWidth >= 600 &&
                    screen.width > screen.height * 1.2);
            if (wide) {
              final panel = (constraints.maxWidth * 0.42).clamp(340.0, 440.0);
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1400),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: preview),
                              const SizedBox(height: 12),
                              MovePicker(studio: _studio, wrap: true),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: panel,
                          child: Card(child: editor),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final height = constraints.maxHeight;
            final previewHeight = (height * 0.42).clamp(
              (height * 0.3).clamp(0.0, 160.0),
              440.0,
            );
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: SizedBox(height: previewHeight, child: preview),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 0, 4),
                      child: moves,
                    ),
                    Expanded(child: editor),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
