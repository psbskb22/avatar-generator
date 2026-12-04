import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:just_colours/just_colours.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// The parts of the editor, each a page of choices.
enum EditorSection {
  start('Start', Icons.auto_awesome_outlined, Icons.auto_awesome),
  body('Body', Icons.accessibility_new_outlined, Icons.accessibility_new),
  face('Face', Icons.face_outlined, Icons.face),
  hair('Hair', Icons.content_cut_outlined, Icons.content_cut),
  outfit('Outfit', Icons.checkroom_outlined, Icons.checkroom),
  extras('Extras', Icons.style_outlined, Icons.style);

  const EditorSection(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon, selectedIcon;
}

/// Everything about the avatar that can be changed, a page for each part:
/// tabs across the top, or with [rail], a column of them down the side.
class EditorPanel extends StatefulWidget {
  const EditorPanel({super.key, required this.studio, this.rail = false});

  final Studio studio;

  /// Whether the parts are listed down the side, for wide windows.
  final bool rail;

  @override
  State<EditorPanel> createState() => _EditorPanelState();
}

class _EditorPanelState extends State<EditorPanel>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _name = TextEditingController(
    text: widget.studio.avatar.value.name,
  );
  late final TabController _tabs = TabController(
    length: EditorSection.values.length,
    vsync: this,
  )..addListener(_followTabs);

  Studio get _studio => widget.studio;
  EditorSection _section = EditorSection.start;

  @override
  void initState() {
    super.initState();
    _studio.avatar.addListener(_followName);
  }

  @override
  void dispose() {
    _studio.avatar.removeListener(_followName);
    _tabs.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Shows the name when something other than typing changes it.
  void _followName() {
    final name = _studio.avatar.value.name;
    if (_name.text != name) _name.text = name;
  }

  void _followTabs() {
    final section = EditorSection.values[_tabs.index];
    if (section != _section) setState(() => _section = section);
  }

  void _show(EditorSection section) {
    selectionFeedback();
    setState(() => _section = section);
    _tabs.index = section.index;
  }

  void _edit(Avatar avatar) {
    selectionFeedback();
    _studio.edit(avatar);
  }

  @override
  Widget build(BuildContext context) {
    final pages = SignalBuilder<Avatar>(
      signal: _studio.avatar,
      builder: (context, avatar, _) => widget.rail
          ? AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(
                key: ValueKey(_section),
                child: _page(_section, avatar),
              ),
            )
          : TabBarView(
              controller: _tabs,
              children: [
                for (final section in EditorSection.values)
                  _page(section, avatar),
              ],
            ),
    );

    if (widget.rail) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NavigationRail(
            selectedIndex: _section.index,
            groupAlignment: -1,
            minWidth: 76,
            onDestinationSelected: (i) => _show(EditorSection.values[i]),
            destinations: [
              for (final section in EditorSection.values)
                NavigationRailDestination(
                  icon: Icon(section.icon),
                  selectedIcon: Icon(section.selectedIcon),
                  label: Text(section.label),
                ),
            ],
          ),
          VerticalDivider(
            width: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          Expanded(child: pages),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Icons over their names: every part in sight on a phone, and
        // scrolling across only when the text is very large.
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          labelPadding: const EdgeInsets.symmetric(horizontal: 10),
          onTap: (_) => selectionFeedback(),
          tabs: [
            for (final section in EditorSection.values)
              Tab(
                height: 58,
                iconMargin: const EdgeInsets.only(bottom: 4),
                icon: Icon(
                  section == _section ? section.selectedIcon : section.icon,
                  size: 22,
                ),
                text: section.label,
              ),
          ],
        ),
        Expanded(child: pages),
      ],
    );
  }

  Widget _page(EditorSection section, Avatar avatar) => switch (section) {
    EditorSection.start => _StartPage(
      studio: _studio,
      avatar: avatar,
      name: _name,
      onPicked: _edit,
      onPreset: (preset) {
        selectionFeedback();
        _studio.usePreset(preset);
      },
    ),
    EditorSection.body => _list([
      _Options(
        title: 'Body',
        values: BodyShape.values,
        selected: avatar.body,
        dress: (v) => avatar.copyWith(body: v),
        onPicked: _edit,
        framing: AvatarFraming.fit,
        aspectRatio: 0.62,
        maxTileWidth: 104,
      ),
      _Colors(
        title: 'Skin',
        colors: skinTones,
        selected: avatar.skin,
        onSelected: (c) => _edit(avatar.copyWith(skin: c)),
      ),
    ]),
    EditorSection.face => _list([
      _Options(
        title: 'Eyes',
        values: EyeStyle.values,
        selected: avatar.eyes,
        dress: (v) => avatar.copyWith(eyes: v),
        show: (v) => _eyesShowing(avatar).copyWith(eyes: v),
        onPicked: _edit,
        framing: AvatarFraming.face,
      ),
      if (avatar.eyes != EyeStyle.happy)
        _Colors(
          title: 'Eye colour',
          colors: eyeColors,
          selected: avatar.eyeColor,
          onSelected: (c) => _edit(avatar.copyWith(eyeColor: c)),
        ),
      _Options(
        title: 'Eyebrows',
        values: BrowStyle.values,
        selected: avatar.brows,
        dress: (v) => avatar.copyWith(brows: v),
        show: (v) => _eyesShowing(avatar).copyWith(brows: v),
        onPicked: _edit,
        framing: AvatarFraming.face,
      ),
      _Options(
        title: 'Mouth',
        values: MouthStyle.values,
        selected: avatar.mouth,
        dress: (v) => avatar.copyWith(mouth: v),
        onPicked: _edit,
        framing: AvatarFraming.face,
      ),
      _Options(
        title: 'Facial hair',
        values: FacialHair.values,
        selected: avatar.facialHair,
        dress: (v) => avatar.copyWith(facialHair: v),
        onPicked: _edit,
        framing: AvatarFraming.face,
      ),
    ]),
    EditorSection.hair => _list([
      _Options(
        title: 'Hairstyle',
        values: HairStyle.values,
        selected: avatar.hair,
        dress: (v) => avatar.copyWith(hair: v),
        show: (v) => _hairShowing(avatar).copyWith(hair: v),
        onPicked: _edit,
        framing: AvatarFraming.portrait,
        aspectRatio: 0.86,
      ),
      _Colors(
        title: 'Hair colour',
        colors: hairColors,
        selected: avatar.hairColor,
        onSelected: (c) => _edit(avatar.copyWith(hairColor: c)),
      ),
    ]),
    EditorSection.outfit => _list([
      _Options(
        title: 'Top',
        values: TopStyle.values,
        selected: avatar.top,
        dress: (v) => avatar.copyWith(top: v),
        onPicked: _edit,
        framing: AvatarFraming.torso,
        aspectRatio: 1.15,
      ),
      _Colors(
        title: 'Top colour',
        colors: clothColors,
        selected: avatar.topColor,
        onSelected: (c) => _edit(avatar.copyWith(topColor: c)),
      ),
      _Options(
        title: 'Bottoms',
        values: BottomStyle.values,
        selected: avatar.bottom,
        dress: (v) => avatar.copyWith(bottom: v),
        onPicked: _edit,
        framing: AvatarFraming.legs,
        aspectRatio: 0.9,
      ),
      _Colors(
        title: 'Bottoms colour',
        colors: clothColors,
        selected: avatar.bottomColor,
        onSelected: (c) => _edit(avatar.copyWith(bottomColor: c)),
      ),
      _Options(
        title: 'Shoes',
        values: ShoeStyle.values,
        selected: avatar.shoes,
        dress: (v) => avatar.copyWith(shoes: v),
        onPicked: _edit,
        framing: AvatarFraming.feet,
        aspectRatio: 1.6,
        maxTileWidth: 120,
      ),
      _Colors(
        title: 'Shoe colour',
        colors: clothColors,
        selected: avatar.shoeColor,
        onSelected: (c) => _edit(avatar.copyWith(shoeColor: c)),
      ),
    ]),
    EditorSection.extras => _list([
      _Options(
        title: 'Accessory',
        values: Accessory.values,
        selected: avatar.accessory,
        dress: (v) => avatar.copyWith(accessory: v),
        onPicked: _edit,
        framing: AvatarFraming.portrait,
        aspectRatio: 0.86,
      ),
      if (avatar.accessory != Accessory.none)
        _Colors(
          title: '${avatar.accessory.label} colour',
          colors: clothColors,
          selected: avatar.accessoryColor,
          onSelected: (c) => _edit(avatar.copyWith(accessoryColor: c)),
        ),
      _Options(
        title: 'Backdrop',
        values: Backdrop.values,
        selected: avatar.backdrop,
        dress: (v) => avatar.copyWith(backdrop: v),
        onPicked: _edit,
        framing: AvatarFraming.fit,
        backdrop: true,
        aspectRatio: 0.78,
        maxTileWidth: 104,
      ),
      if (avatar.backdrop == Backdrop.solid)
        _Colors(
          title: 'Backdrop colour',
          colors: [...backdropColors, ...clothColors],
          selected: avatar.backdropColor,
          onSelected: (c) => _edit(avatar.copyWith(backdropColor: c)),
        ),
    ]),
  };

  /// [avatar] without sunglasses, which hide the eyes.
  static Avatar _eyesShowing(Avatar avatar) =>
      avatar.accessory == Accessory.sunglasses
      ? avatar.copyWith(accessory: Accessory.none)
      : avatar;

  /// [avatar] without a hat, which hides the top of the hair.
  static Avatar _hairShowing(Avatar avatar) => switch (avatar.accessory) {
    Accessory.cap ||
    Accessory.beanie => avatar.copyWith(accessory: Accessory.none),
    _ => avatar,
  };

  Widget _list(List<Widget> sections) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
    children: [
      for (final (i, section) in sections.indexed) ...[
        if (i > 0) const SizedBox(height: 24),
        section,
      ],
    ],
  );
}

/// Soft colours for a plain backdrop, besides the clothes' colours.
const backdropColors = <Color>[
  Color(0xFFFFE0B2),
  Color(0xFFFFCDD2),
  Color(0xFFE1BEE7),
  Color(0xFFBBDEFB),
  Color(0xFFB2DFDB),
  Color(0xFFDCEDC8),
  Color(0xFFFFF9C4),
];

class _StartPage extends StatelessWidget {
  const _StartPage({
    required this.studio,
    required this.avatar,
    required this.name,
    required this.onPicked,
    required this.onPreset,
  });

  final Studio studio;
  final Avatar avatar;
  final TextEditingController name;
  final ValueChanged<Avatar> onPicked;
  final ValueChanged<Avatar> onPreset;

  void _fromName() {
    FocusManager.instance.primaryFocus?.unfocus();
    selectionFeedback();
    studio.fromName(name.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        TextField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'Type a name',
            helperText: 'A name always makes the same avatar.',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          onChanged: studio.rename,
          onSubmitted: (_) => _fromName(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ListenableBuilder(
              listenable: name,
              builder: (context, _) => FilledButton.tonalIcon(
                onPressed: name.text.trim().isEmpty ? null : _fromName,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Make from name'),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                selectionFeedback();
                studio.randomise();
              },
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Surprise me'),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _Options(
          title: 'Style',
          values: ArtStyle.values,
          selected: avatar.style,
          dress: (v) => avatar.copyWith(style: v),
          onPicked: onPicked,
          framing: AvatarFraming.portrait,
          backdrop: true,
          maxTileWidth: 120,
        ),
        const SizedBox(height: 28),
        Text('Start from', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Keeps your avatar’s name and style.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        _TileGrid(
          maxTileWidth: 120,
          children: [
            for (final preset in presetAvatars)
              _PictureTile(
                label: preset.name,
                semanticLabel: 'Start from ${preset.name}',
                aspectRatio: 0.78,
                onTap: () => onPreset(preset),
                picture: AvatarPicture(
                  avatar: preset.copyWith(style: avatar.style),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A title, and a picture of the avatar wearing each of [values].
class _Options<T extends AvatarOption> extends StatelessWidget {
  const _Options({
    required this.title,
    required this.values,
    required this.selected,
    required this.dress,
    required this.onPicked,
    required this.framing,
    this.show,
    this.backdrop = false,
    this.aspectRatio = 1,
    this.maxTileWidth = 96,
  });

  final String title;
  final List<T> values;
  final T selected;

  /// The avatar wearing a value.
  final Avatar Function(T value) dress;
  final ValueChanged<Avatar> onPicked;

  /// What each picture shows, when not just [dress]: without what would
  /// hide the choice.
  final Avatar Function(T value)? show;

  /// How much of the avatar each picture shows.
  final AvatarFraming Function(Size size) framing;
  final bool backdrop;

  /// The pictures' width over their height.
  final double aspectRatio;
  final double maxTileWidth;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: title,
      trailing: selected.label,
      child: _TileGrid(
        maxTileWidth: maxTileWidth,
        children: [
          for (final value in values)
            _PictureTile(
              label: value.label,
              semanticLabel: '$title: ${value.label}',
              selected: value == selected,
              aspectRatio: aspectRatio,
              onTap: () => onPicked(dress(value)),
              picture: AvatarPicture(
                avatar: (show ?? dress)(value),
                framing: framing,
                backdrop: backdrop,
              ),
            ),
        ],
      ),
    );
  }
}

/// [children] in rows, each as wide as fits at most [maxTileWidth], three
/// to a row at least.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.maxTileWidth, required this.children});

  final double maxTileWidth;
  final List<Widget> children;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + _gap) / (maxTileWidth + _gap)).ceil().clamp(
          3,
          8,
        );
        final tile = (width - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in children) SizedBox(width: tile, child: child),
          ],
        );
      },
    );
  }
}

/// A picture with a label under it, to choose.
class _PictureTile extends StatelessWidget {
  const _PictureTile({
    required this.label,
    required this.semanticLabel,
    required this.picture,
    required this.onTap,
    this.selected = false,
    this.aspectRatio = 1,
  });

  final String label;
  final String semanticLabel;
  final Widget picture;
  final VoidCallback onTap;
  final bool selected;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: aspectRatio,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(14),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        picture,
                        if (selected)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  Icons.check,
                                  size: 14,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                  // A little smaller, rather than cut off, when long.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurface,
                        fontWeight: selected ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A title, a swatch for each of [colors], and one more for any colour.
class _Colors extends StatelessWidget {
  const _Colors({
    required this.title,
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<Color> colors;
  final Color selected;
  final ValueChanged<Color> onSelected;

  Future<void> _pick(BuildContext context) async {
    final picked = await ColorQuickPickerDialog.show(
      context,
      initialColor: selected,
      title: title,
      palettes: [ColorPalette(id: 'avatar', name: title, colors: colors)],
    );
    if (picked != null) onSelected(picked.withValues(alpha: 1));
  }

  @override
  Widget build(BuildContext context) {
    final own = !colors.contains(selected);
    return _Section(
      title: title,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final color in colors)
            _Swatch(
              color: color,
              selected: color == selected,
              onTap: () => onSelected(color),
            ),
          _Swatch(
            color: own ? selected : null,
            selected: own,
            tooltip: 'Any colour',
            onTap: () => _pick(context),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  /// Null for the any-colour swatch before a colour of one's own is chosen.
  final Color? color;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color;
    final onFill = fill == null
        ? scheme.onSurfaceVariant
        : ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
        ? Colors.white
        : Colors.black87;
    final hex = fill == null
        ? null
        : '#${(fill.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    final swatch = Semantics(
      button: true,
      selected: selected,
      label: tooltip ?? 'Colour $hex',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 40,
          height: 40,
          padding: EdgeInsets.all(selected ? 3 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              gradient: fill == null
                  ? const SweepGradient(
                      colors: [
                        Color(0xFFE53935),
                        Color(0xFFFDD835),
                        Color(0xFF43A047),
                        Color(0xFF1E88E5),
                        Color(0xFF8E24AA),
                        Color(0xFFE53935),
                      ],
                    )
                  : null,
            ),
            child: Center(
              child: selected
                  ? Icon(Icons.check, size: 18, color: onFill)
                  : fill == null
                  ? const Icon(Icons.add, size: 20, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? swatch : Tooltip(message: tooltip, child: swatch);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;

  /// What is chosen, shown after the title.
  final String? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            if (trailing case final trailing?)
              Text(
                trailing,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}
