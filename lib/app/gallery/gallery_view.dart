import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/studio/studio.dart';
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
    final choice = await showDialog<_Leave>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save this avatar first?'),
        content: const Text(
          'The avatar in the editor has changes that aren’t saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Leave.discard),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Leave.save),
            child: const Text('Save'),
          ),
        ],
      ),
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
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text('It will be gone from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Saved avatars')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startNew(context),
        icon: const Icon(Icons.add),
        label: const Text('New avatar'),
      ),
      body: SignalBuilder<List<Avatar>>(
        signal: studio.library.avatars,
        builder: (context, avatars, _) {
          if (avatars.isEmpty) return const _Empty();
          final openId = studio.avatar.value.id;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              childAspectRatio: 0.72,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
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
          );
        },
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.collections_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('No saved avatars yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Save an avatar in the editor to keep it here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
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
    final name = avatar.name.isEmpty ? 'No name' : avatar.name;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isOpen
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: AvatarPicture(avatar: avatar)),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'More for $name',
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
