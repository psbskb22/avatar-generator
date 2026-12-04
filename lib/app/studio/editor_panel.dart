import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:just_colours/just_colours.dart';
import 'package:just_signals/just_signals.dart';
import 'package:material_ui/material_ui.dart';

/// Everything about the avatar that can be changed, a tab for each part.
class EditorPanel extends StatefulWidget {
  const EditorPanel({super.key, required this.studio});

  final Studio studio;

  static const tabs = ['Start', 'Body', 'Face', 'Hair', 'Outfit', 'Extras'];

  @override
  State<EditorPanel> createState() => _EditorPanelState();
}

class _EditorPanelState extends State<EditorPanel> {
  late final TextEditingController _name = TextEditingController(
    text: widget.studio.avatar.value.name,
  );

  Studio get _studio => widget.studio;

  @override
  void initState() {
    super.initState();
    _studio.avatar.addListener(_followName);
  }

  @override
  void dispose() {
    _studio.avatar.removeListener(_followName);
    _name.dispose();
    super.dispose();
  }

  /// Shows the name when something other than typing changes it.
  void _followName() {
    final name = _studio.avatar.value.name;
    if (_name.text != name) _name.text = name;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: EditorPanel.tabs.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final tab in EditorPanel.tabs) Tab(text: tab)],
          ),
          Expanded(
            child: SignalBuilder<Avatar>(
              signal: _studio.avatar,
              builder: (context, avatar, _) => TabBarView(
                children: [
                  _StartTab(studio: _studio, name: _name),
                  _tab([
                    _Options(
                      title: 'Body',
                      values: BodyShape.values,
                      selected: avatar.body,
                      onSelected: (v) => _studio.edit(avatar.copyWith(body: v)),
                    ),
                    _Colors(
                      title: 'Skin',
                      colors: skinTones,
                      selected: avatar.skin,
                      onSelected: (c) => _studio.edit(avatar.copyWith(skin: c)),
                    ),
                  ]),
                  _tab([
                    _Options(
                      title: 'Eyes',
                      values: EyeStyle.values,
                      selected: avatar.eyes,
                      onSelected: (v) => _studio.edit(avatar.copyWith(eyes: v)),
                    ),
                    if (avatar.eyes != EyeStyle.happy)
                      _Colors(
                        title: 'Eye colour',
                        colors: eyeColors,
                        selected: avatar.eyeColor,
                        onSelected: (c) =>
                            _studio.edit(avatar.copyWith(eyeColor: c)),
                      ),
                    _Options(
                      title: 'Eyebrows',
                      values: BrowStyle.values,
                      selected: avatar.brows,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(brows: v)),
                    ),
                    _Options(
                      title: 'Mouth',
                      values: MouthStyle.values,
                      selected: avatar.mouth,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(mouth: v)),
                    ),
                    _Options(
                      title: 'Facial hair',
                      values: FacialHair.values,
                      selected: avatar.facialHair,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(facialHair: v)),
                    ),
                  ]),
                  _tab([
                    _Options(
                      title: 'Hairstyle',
                      values: HairStyle.values,
                      selected: avatar.hair,
                      onSelected: (v) => _studio.edit(avatar.copyWith(hair: v)),
                    ),
                    _Colors(
                      title: 'Hair colour',
                      colors: hairColors,
                      selected: avatar.hairColor,
                      onSelected: (c) =>
                          _studio.edit(avatar.copyWith(hairColor: c)),
                    ),
                  ]),
                  _tab([
                    _Options(
                      title: 'Top',
                      values: TopStyle.values,
                      selected: avatar.top,
                      onSelected: (v) => _studio.edit(avatar.copyWith(top: v)),
                    ),
                    _Colors(
                      title: 'Top colour',
                      colors: clothColors,
                      selected: avatar.topColor,
                      onSelected: (c) =>
                          _studio.edit(avatar.copyWith(topColor: c)),
                    ),
                    _Options(
                      title: 'Bottoms',
                      values: BottomStyle.values,
                      selected: avatar.bottom,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(bottom: v)),
                    ),
                    _Colors(
                      title: 'Bottoms colour',
                      colors: clothColors,
                      selected: avatar.bottomColor,
                      onSelected: (c) =>
                          _studio.edit(avatar.copyWith(bottomColor: c)),
                    ),
                    _Options(
                      title: 'Shoes',
                      values: ShoeStyle.values,
                      selected: avatar.shoes,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(shoes: v)),
                    ),
                    _Colors(
                      title: 'Shoe colour',
                      colors: clothColors,
                      selected: avatar.shoeColor,
                      onSelected: (c) =>
                          _studio.edit(avatar.copyWith(shoeColor: c)),
                    ),
                  ]),
                  _tab([
                    _Options(
                      title: 'Accessory',
                      values: Accessory.values,
                      selected: avatar.accessory,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(accessory: v)),
                    ),
                    if (avatar.accessory != Accessory.none)
                      _Colors(
                        title: '${avatar.accessory.label} colour',
                        colors: clothColors,
                        selected: avatar.accessoryColor,
                        onSelected: (c) =>
                            _studio.edit(avatar.copyWith(accessoryColor: c)),
                      ),
                    _Options(
                      title: 'Backdrop',
                      values: Backdrop.values,
                      selected: avatar.backdrop,
                      onSelected: (v) =>
                          _studio.edit(avatar.copyWith(backdrop: v)),
                    ),
                    if (avatar.backdrop == Backdrop.solid)
                      _Colors(
                        title: 'Backdrop colour',
                        colors: [...backdropColors, ...clothColors],
                        selected: avatar.backdropColor,
                        onSelected: (c) =>
                            _studio.edit(avatar.copyWith(backdropColor: c)),
                      ),
                    if (avatar.backdrop.isScene)
                      Text(
                        'The ground goes by when your avatar walks or runs.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(List<Widget> sections) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: [
      for (final (i, section) in sections.indexed) ...[
        if (i > 0) const SizedBox(height: 20),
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

class _StartTab extends StatelessWidget {
  const _StartTab({required this.studio, required this.name});

  final Studio studio;
  final TextEditingController name;

  void _fromName() {
    FocusManager.instance.primaryFocus?.unfocus();
    studio.fromName(name.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
              onPressed: studio.randomise,
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Surprise me'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Start from', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        GridView.extent(
          maxCrossAxisExtent: 120,
          childAspectRatio: 0.72,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final preset in presetAvatars)
              _PresetCard(
                preset: preset,
                onTap: () => studio.usePreset(preset),
              ),
          ],
        ),
      ],
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({required this.preset, required this.onTap});

  final Avatar preset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Expanded(child: AvatarPicture(avatar: preset)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(preset.name, style: theme.textTheme.labelLarge),
            ),
          ],
        ),
      ),
    );
  }
}

/// A title, and a chip for each of [values].
class _Options<T extends AvatarOption> extends StatelessWidget {
  const _Options({
    super.key,
    required this.title,
    required this.values,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: title,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text(value.label),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
        ],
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
        child: Container(
          width: 40,
          height: 40,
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
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 3 : 1,
            ),
          ),
          child: selected
              ? Icon(Icons.check, size: 20, color: onFill)
              : fill == null
              ? const Icon(Icons.add, size: 20, color: Colors.white)
              : null,
        ),
      ),
    );
    return tooltip == null ? swatch : Tooltip(message: tooltip, child: swatch);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}
