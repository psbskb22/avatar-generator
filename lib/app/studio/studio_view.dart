import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/gallery/gallery_view.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/settings.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/editor_panel.dart';
import 'package:avatar_generator/app/studio/export_dialog.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:avatar_generator/app/widgets/adaptive.dart';
import 'package:flutter/services.dart';
import 'package:just_di/just_di.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// The app's version, as pubspec.yaml has it.
const appVersion = '2.0.0';

/// The editor: the avatar alive on the left or at the top, its moves under
/// it, and everything about it to change beside or below.
class StudioView extends StatefulWidget {
  const StudioView({super.key});

  @override
  State<StudioView> createState() => _StudioViewState();
}

class _StudioViewState extends State<StudioView> {
  final Studio _studio = JustDi.get<Studio>();
  final AvatarScene _scene = JustDi.get<AvatarScene>();
  final AvatarExporter _exporter = JustDi.get<AvatarExporter>();
  final AppSettings _settings = JustDi.get<AppSettings>();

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

  /// The keyboard shortcuts, wherever the focus is: on the web, focus goes
  /// back to the page's root when the page is clicked, out of reach of a
  /// Shortcuts widget. Not while typing, where the keys are the typing's,
  /// nor with a dialog or another page on top. See [_shortcuts].
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? true)) return false;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isAltPressed) return false;
    final key = event.logicalKey;
    final command = keyboard.isControlPressed || keyboard.isMetaPressed;
    if (command) {
      if (key == LogicalKeyboardKey.keyZ) {
        keyboard.isShiftPressed ? _studio.redo() : _studio.undo();
      } else if (key == LogicalKeyboardKey.keyY) {
        _studio.redo();
      } else if (key == LogicalKeyboardKey.keyS) {
        if (event is KeyDownEvent && !_studio.isSaved.value) _save();
      } else if (key == LogicalKeyboardKey.keyE) {
        if (event is KeyDownEvent) _export();
      } else if (key == LogicalKeyboardKey.keyO) {
        if (event is KeyDownEvent) _openGallery();
      } else {
        return false;
      }
      return true;
    }
    if (event is! KeyDownEvent) return false;
    if (event.character == '?') {
      _showShortcuts();
      return true;
    }
    if (keyboard.isShiftPressed) return false;
    if (key == LogicalKeyboardKey.keyR) {
      _studio.randomise();
      return true;
    }
    if (key == LogicalKeyboardKey.keyP) {
      _studio.switchStyle();
      return true;
    }
    const digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ];
    final digit = digits.indexOf(key);
    if (digit >= 0 && digit < AvatarMove.values.length) {
      _studio.move.value = AvatarMove.values[digit];
      return true;
    }
    return false;
  }

  /// What each shortcut does, for the list of them.
  List<(String, String)> get _shortcuts => [
    (commandKey('Z'), 'Undo'),
    (commandKey('Z', shift: true), 'Redo'),
    (commandKey('S'), 'Save the avatar'),
    (commandKey('E'), 'Save or share an image'),
    (commandKey('O'), 'Saved avatars'),
    ('R', 'Surprise me: a new random look'),
    ('P', 'Pixel or cartoon style'),
    ('1 – ${AvatarMove.values.length}', 'Play a move'),
    ('?', 'These shortcuts'),
  ];

  Future<void> _save() async {
    try {
      await _studio.save();
      if (!mounted) return;
      showMessage(
        context,
        'Saved to your avatars',
        action: SnackBarAction(label: 'View', onPressed: _openGallery),
      );
    } catch (_) {
      if (mounted) showMessage(context, 'Could not save the avatar.');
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

  void _showShortcuts() {
    showDialog<void>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          icon: const Icon(Icons.keyboard_outlined),
          title: const Text('Keyboard shortcuts'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (keys, what) in _shortcuts)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(what)),
                        const SizedBox(width: 16),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              keys,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  void _showAbout() {
    final scheme = Theme.of(context).colorScheme;
    showAboutDialog(
      context: context,
      applicationName: 'Avatar Generator',
      applicationVersion: appVersion,
      applicationIcon: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            Icons.face_retouching_natural,
            size: 32,
            color: scheme.onPrimaryContainer,
          ),
        ),
      ),
      children: const [
        SizedBox(height: 8),
        Text(
          'Make a full-body avatar, watch it move, and save it as a picture '
          'or an animation. Avatars are drawn and animated on this device '
          'with just_game_engine, and nothing is sent anywhere.',
        ),
      ],
    );
  }

  Widget _menu() {
    return SignalBuilder<ThemeMode>(
      signal: _settings.themeMode,
      builder: (context, mode, _) => PopupMenuButton<VoidCallback>(
        tooltip: 'More',
        icon: const Icon(Icons.more_vert),
        onSelected: (action) => action(),
        itemBuilder: (context) => [
          for (final (value, label) in const [
            (ThemeMode.system, 'Match the device'),
            (ThemeMode.light, 'Light theme'),
            (ThemeMode.dark, 'Dark theme'),
          ])
            CheckedPopupMenuItem(
              value: () => _settings.setThemeMode(value),
              checked: mode == value,
              child: Text(label),
            ),
          const PopupMenuDivider(),
          if (isDesktop)
            PopupMenuItem(
              value: _showShortcuts,
              child: const ListTile(
                leading: Icon(Icons.keyboard_outlined),
                title: Text('Keyboard shortcuts'),
              ),
            ),
          PopupMenuItem(
            value: _showAbout,
            child: const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('About'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = AvatarPreview(
      studio: _studio,
      scene: _scene,
      actions: [
        IconButton.filledTonal(
          tooltip: withShortcut('Surprise me', 'R'),
          onPressed: () {
            selectionFeedback();
            _studio.randomise();
          },
          icon: const Icon(Icons.casino_outlined),
        ),
        SignalBuilder<bool>(
          signal: _studio.isSaved,
          builder: (context, saved, _) => Tooltip(
            message: saved
                ? 'Saved to your avatars'
                : withShortcut('Save to your avatars', commandKey('S')),
            child: FilledButton.tonalIcon(
              onPressed: saved ? null : _save,
              // Still plain to see once it is saved.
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
        ),
        Tooltip(
          message: withShortcut('Save or share an image', commandKey('E')),
          child: FilledButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.ios_share),
            label: const Text('Export'),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avatar Generator'),
        actions: [
          SignalBuilder<bool>(
            signal: _studio.canUndo,
            builder: (context, can, _) => IconButton(
              tooltip: withShortcut('Undo', commandKey('Z')),
              onPressed: can ? _studio.undo : null,
              icon: const Icon(Icons.undo),
            ),
          ),
          SignalBuilder<bool>(
            signal: _studio.canRedo,
            builder: (context, can, _) => IconButton(
              tooltip: withShortcut('Redo', commandKey('Z', shift: true)),
              onPressed: can ? _studio.redo : null,
              icon: const Icon(Icons.redo),
            ),
          ),
          IconButton(
            tooltip: withShortcut('Saved avatars', commandKey('O')),
            onPressed: _openGallery,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          _menu(),
          const SizedBox(width: 4),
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
            final size = WindowSize.ofWidth(constraints.maxWidth);
            final wide =
                size >= WindowSize.expanded ||
                (size == WindowSize.medium &&
                    screen.width > screen.height * 1.2);
            if (wide) {
              return _SideBySide(
                size: size,
                preview: preview,
                moves: MovePicker(studio: _studio, wrap: true),
                editor: EditorPanel(
                  studio: _studio,
                  // Down the side needs the height for every part.
                  rail: constraints.maxHeight >= 480,
                ),
              );
            }
            final height = constraints.maxHeight;
            final previewHeight = (height * (size.isCompact ? 0.42 : 0.46))
                .clamp((height * 0.3).clamp(0.0, 160.0), 520.0);
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: SizedBox(height: previewHeight, child: preview),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                      child: MovePicker(studio: _studio),
                    ),
                    Expanded(child: EditorPanel(studio: _studio)),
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

/// The avatar and its moves on one side, the editor on the other.
class _SideBySide extends StatelessWidget {
  const _SideBySide({
    required this.size,
    required this.preview,
    required this.moves,
    required this.editor,
  });

  final WindowSize size;
  final Widget preview, moves, editor;

  @override
  Widget build(BuildContext context) {
    final gap = size >= WindowSize.large ? 24.0 : 16.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final panel = size >= WindowSize.large
            ? 540.0
            : (constraints.maxWidth * 0.48).clamp(360.0, 480.0);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1600),
            child: Padding(
              padding: EdgeInsets.fromLTRB(gap, 4, gap, gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: preview),
                        const SizedBox(height: 12),
                        moves,
                      ],
                    ),
                  ),
                  SizedBox(width: gap),
                  SizedBox(
                    width: panel,
                    child: Card(child: editor),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
