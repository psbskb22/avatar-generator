import 'package:avatar_generator/app/avatar/avatar_export.dart';
import 'package:avatar_generator/app/avatar/avatar_store.dart';
import 'package:avatar_generator/app/avatar/avatar_styles.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:just_di/just_di.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  /// Below this height the page scrolls.
  static const minFixedHeight = 560.0;

  /// The avatar card's height when the page scrolls.
  static const scrollingAvatarHeight = 340.0;

  /// From this width the name and styles sit beside the avatar.
  static const twoPaneWidth = 840.0;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final AvatarStore _store = JustDi.get<AvatarStore>();
  late final TextEditingController _name = TextEditingController(
    text: _store.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _generate() {
    FocusManager.instance.primaryFocus?.unfocus();
    _store.generate(name: _name.text);
  }

  @override
  Widget build(BuildContext context) {
    final card = AvatarCard(
      store: _store,
      exporter: JustDi.get<AvatarExporter>(),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Avatar Generator')),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final nameField = NameField(
              controller: _name,
              onGenerate: _generate,
            );
            // Wide windows: the avatar on the left, the name and the styles
            // beside it. Decided by width alone, so the keyboard opening on
            // a tablet does not switch layouts and take the field's focus.
            if (constraints.maxWidth >= HomeView.twoPaneWidth) {
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 400,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                nameField,
                                const SizedBox(height: 24),
                                Text(
                                  'Style',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 12),
                                StylePicker(store: _store, wrap: true),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            // Short windows (a phone on its side, or with the keyboard up)
            // scroll, with the avatar at a fixed size. Taller ones give the
            // avatar all the room left. Both use the same tree, so the name
            // field keeps its focus when the keyboard switches between them.
            final scrolls = constraints.maxHeight < HomeView.minFixedHeight;
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  physics: scrolls
                      ? null
                      : const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    height: scrolls ? null : constraints.maxHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Column(
                        children: [
                          if (scrolls)
                            SizedBox(
                              height: HomeView.scrollingAvatarHeight,
                              child: card,
                            )
                          else
                            Expanded(child: card),
                          const SizedBox(height: 16),
                          StylePicker(store: _store),
                          const SizedBox(height: 16),
                          nameField,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The avatar, who drew its style, and the share and save buttons.
class AvatarCard extends StatefulWidget {
  const AvatarCard({super.key, required this.store, required this.exporter});

  final AvatarStore store;
  final AvatarExporter exporter;

  @override
  State<AvatarCard> createState() => _AvatarCardState();
}

class _AvatarCardState extends State<AvatarCard> {
  /// While an image is being made, shared or saved.
  bool _busy = false;

  Future<void> _run(Future<String?> Function() action, String failure) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      message = await action();
    } on PlatformException catch (error) {
      message = error.message ?? failure;
    } catch (_) {
      message = failure;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _share(Avatar avatar, BuildContext buttonContext) {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    _run(() async {
      await widget.exporter.share(avatar, origin: origin);
      return null;
    }, 'Could not share the avatar.');
  }

  void _save(Avatar avatar) =>
      _run(() => widget.exporter.save(avatar), 'Could not save the avatar.');

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SignalBuilder<AvatarState>(
        signal: widget.store.state,
        builder: (context, state, _) => switch (state) {
          AvatarLoading() => const Center(child: CircularProgressIndicator()),
          AvatarFailed(:final message) => _Failure(
            message: message,
            onRetry: () => widget.store.generate(),
          ),
          AvatarReady(:final avatar) => _ready(context, avatar),
        },
      ),
    );
  }

  Widget _ready(BuildContext context, Avatar avatar) {
    final theme = Theme.of(context);
    final credit = avatar.credit;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: SvgPicture.string(
                  avatar.svg,
                  semanticsLabel: avatar.name.isEmpty
                      ? '${styleLabel(avatar.style)} avatar'
                      : '${styleLabel(avatar.style)} avatar of ${avatar.name}',
                ),
              ),
            ),
          ),
          if (credit != null) ...[
            const SizedBox(height: 8),
            Text(
              credit.toString(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (widget.exporter.canShare)
                Builder(
                  builder: (buttonContext) => FilledButton.tonalIcon(
                    onPressed: _busy
                        ? null
                        : () => _share(avatar, buttonContext),
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Share'),
                  ),
                ),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _save(avatar),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The DiceBear styles: a scrolling row on phones, all at once when wider.
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.store, this.wrap = false});

  final AvatarStore store;

  /// Every style at once, in rows, whatever the width. For the side panel.
  final bool wrap;

  /// From this width every style shows without scrolling.
  static const wrapWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    return SignalBuilder<String>(
      signal: store.style,
      builder: (context, current, _) {
        Widget chip(String style) => ChoiceChip(
          label: Text(styleLabel(style)),
          selected: style == current,
          onSelected: (_) {
            if (style != current) store.generate(style: style);
          },
        );
        Widget rows(WrapAlignment alignment) => Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: alignment,
          children: [for (final style in avatarStyles) chip(style)],
        );
        if (wrap) return rows(WrapAlignment.start);
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= wrapWidth) {
              return rows(WrapAlignment.center);
            }
            return SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: avatarStyles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => chip(avatarStyles[index]),
              ),
            );
          },
        );
      },
    );
  }
}

/// The name to turn into an avatar, and the button that does it.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    required this.onGenerate,
  });

  final TextEditingController controller;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => onGenerate(),
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'Type any name',
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
          onPressed: onGenerate,
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('Generate'),
        ),
      ],
    );
  }
}
