import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:avatar_generator/app/widgets/adaptive.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// The saved avatars. Opening one, or starting a new one, goes back to the
/// editor with it.
class GalleryView extends StatelessWidget {
  const GalleryView({super.key, required this.studio});

  final Studio studio;

  /// Leaves the open avatar for another, after asking when that would lose
  /// work. Returns whether it went ahead.
  static Future<bool> confirmLeaving(
    BuildContext context,
    Studio studio,
  ) async {
    if (!studio.hasUnsavedWork) return true;
    final choice = await showChoiceDialog<_Leave>(
      context,
      title: 'Save this avatar first?',
      message: 'The avatar in the editor has changes that aren’t saved.',
      choices: const [
        DialogChoice('Cancel', null),
        DialogChoice('Discard', _Leave.discard, destructive: true),
        DialogChoice('Save', _Leave.save, primary: true),
      ],
    );
    switch (choice) {
      case null:
        return false;
      case _Leave.discard:
        return true;
      case _Leave.save:
        await studio.save();
        return true;
    }
  }

  Future<void> _open(BuildContext context, Avatar avatar) async {
    if (avatar.id == studio.avatar.value.id) {
      // Already open: back to it, as it is.
      Navigator.of(context).pop();
      return;
    }
    if (!await confirmLeaving(context, studio) || !context.mounted) return;
    studio.open(avatar);
    Navigator.of(context).pop();
  }

  Future<void> _startNew(BuildContext context) async {
    if (!await confirmLeaving(context, studio) || !context.mounted) return;
    studio.startNew();
    Navigator.of(context).pop();
  }

  Future<void> _delete(BuildContext context, Avatar avatar) async {
    final name = avatar.name.isEmpty ? 'this avatar' : avatar.name;
    final sure = await showChoiceDialog<bool>(
      context,
      title: 'Delete $name?',
      message: 'It will be gone from this device.',
      choices: const [
        DialogChoice('Cancel', false),
        DialogChoice('Delete', true, primary: true, destructive: true),
      ],
    );
    if (sure ?? false) await studio.library.delete(avatar.id);
  }

  Future<void> _duplicate(Avatar avatar) => studio.library.save(
    avatar.copyWith(
      id: '',
      name: avatar.name.isEmpty ? '' : '${avatar.name} (copy)',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final compact = WindowSize.of(context).isCompact;
    return Scaffold(
      appBar: AppBar(
        title: SignalBuilder<List<Avatar>>(
          signal: studio.library.avatars,
          builder: (context, avatars, _) => Text(
            avatars.isEmpty
                ? 'Saved avatars'
                : 'Saved avatars (${avatars.length})',
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startNew(context),
        icon: const Icon(Icons.add),
        label: const Text('New avatar'),
      ),
      body: SafeArea(
        top: false,
        child: SignalBuilder<List<Avatar>>(
          signal: studio.library.avatars,
          builder: (context, avatars, _) {
            if (avatars.isEmpty) return const _Empty();
            final openId = studio.avatar.value.id;
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 12 : 24,
                    8,
                    compact ? 12 : 24,
                    96,
                  ),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: compact ? 180 : 230,
                    childAspectRatio: 0.74,
                    mainAxisSpacing: compact ? 12 : 16,
                    crossAxisSpacing: compact ? 12 : 16,
                  ),
                  itemCount: avatars.length,
                  itemBuilder: (context, i) {
                    final avatar = avatars[i];
                    return _AvatarTile(
                      key: ValueKey(avatar.id),
                      avatar: avatar,
                      isOpen: avatar.id == openId,
                      onOpen: () => _open(context, avatar),
                      onDuplicate: () => _duplicate(avatar),
                      onDelete: () => _delete(context, avatar),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

enum _Leave { discard, save }

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Icon(
                  Icons.photo_library_outlined,
                  size: 48,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('No saved avatars yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                'Save an avatar in the editor to keep it here, and come back '
                'to it any time.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to the editor'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    super.key,
    required this.avatar,
    required this.isOpen,
    required this.onOpen,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Avatar avatar;
  final bool isOpen;
  final VoidCallback onOpen;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = avatar.name.isEmpty ? 'No name' : avatar.name;
    return Card(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isOpen
            ? BorderSide(color: scheme.primary, width: 3)
            : BorderSide.none,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: isOpen ? 'Back to $name, open now' : 'Open $name',
            excludeSemantics: true,
            onTap: onOpen,
            child: InkWell(
              onTap: onOpen,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AvatarPicture(avatar: avatar),
                  // Keeps the name readable on any backdrop.
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 72,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x99000000)],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (isOpen)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            'Open',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: PopupMenuButton<VoidCallback>(
              tooltip: 'More for $name',
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.more_horiz),
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: onDuplicate,
                  child: const ListTile(
                    leading: Icon(Icons.copy_outlined),
                    title: Text('Duplicate'),
                  ),
                ),
                PopupMenuItem(
                  value: onDelete,
                  child: const ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
