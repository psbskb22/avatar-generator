/// The DiceBear styles offered, in the order shown. Each must exist at
/// https://api.dicebear.com/9.x/<style>/svg.
const avatarStyles = [
  'miniavs',
  'avataaars',
  'open-peeps',
  'personas',
  'pixel-art',
  'pixel-art-neutral',
  'big-ears',
  'big-ears-neutral',
  'big-smile',
  'bottts',
  'adventurer',
  'adventurer-neutral',
  'croodles',
  'croodles-neutral',
  'identicon',
  'initials',
  'micah',
  'lorelei',
  'notionists',
];

/// "pixel-art-neutral" → "Pixel Art Neutral".
String styleLabel(String style) => style
    .split('-')
    .where((word) => word.isNotEmpty)
    .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ');
