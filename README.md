# Avatar Generator

Make a full-body avatar that moves, as a cartoon or in pixel art. Choose its
body, face, hair, clothes, accessories and backdrop, or let the app surprise
you, or type a name: the same name always makes the same avatar. Watch it idle
and blink, wave, nod, dance, jump and cheer, then save it as a picture or an
animated GIF.

[Get it on Google Play](https://play.google.com/store/apps/details?id=com.psbskb.avatargenerator)

## What it does

- **Editor**: body shape and skin tone; eyes, eye colour, eyebrows, mouth and
  facial hair; ten hairstyles in any colour; tops, bottoms and shoes, each in
  any colour; glasses, sunglasses, a cap, a beanie or headphones; and a
  backdrop: a colour, a gradient, or a park, beach or city. Every choice is
  shown as a picture of your own avatar wearing it, close up on the part it
  changes.
- **Style**: a smooth cartoon, or pixel art, where the avatar, its backdrop,
  every picture of it and its GIFs are drawn in big square pixels with a dark
  line round the avatar. Surprises, names and ready-made characters keep the
  style chosen.
- **Start points**: six ready-made characters, a random avatar, or one made
  from a name, on the device: the same name gives the same avatar everywhere.
- **Moves**: six animations, crossfading from one to the next, with blinking
  all the while.
- **Saved avatars**: kept on the device, to open, duplicate or delete. The
  avatar being edited is kept too, so it is still there next time.
- **Export**: a PNG picture or an animated GIF of any move, full body or head
  and shoulders, with the backdrop or clear around the avatar. Saved, or shared
  through the system share sheet. Undo and redo for every edit.

Everything happens on the device: the app needs no network.

## Made for each screen

- **Phones**: the avatar above, every part of the editor in tabs under it,
  and export in a sheet from the bottom. A light tap is felt as things are
  chosen. Tablets held upright are laid out the same, with more room.
- **Tablets on their side, phones on their side and desktop windows**: the
  editor beside the avatar, its parts listed down the side where there is
  the height for them, and export in a dialog.
- **Keyboard** (desktop and web): Ctrl+Z / Ctrl+Shift+Z (⌘ on a Mac) to undo
  and redo, Ctrl+S to save, Ctrl+E to export, Ctrl+O for the saved avatars,
  R for a surprise, P for pixels or cartoon, 1–6 for the moves, and ? to list
  them all.
- **Each platform's own look** where it matters: Apple-style dialogs and
  switches on iOS and macOS, predictive Back on Android, and windows on
  Windows, macOS and Linux that can't be made too small for the layout.
- **Light, dark, or as the device is set**, chosen in the ⋮ menu and
  remembered.

## How it works

The avatar is a 2D skeleton animated by
[just_game_engine](https://pub.dev/packages/just_game_engine). When the app
starts it paints every body part, hairstyle and piece of clothing into one
texture atlas, in greys that the engine tints with the avatar's colours, and
builds the skeleton, its skins and its animation clips in code
(`lib/app/rig`). The engine's animator plays the moves and blends between
them. Pictures, thumbnails and GIF frames are drawn by the same skeleton
renderer straight into a canvas; the GIF encoder (`lib/app/export`) is the
app's own. The pixel style draws the same scene small, a pixel for every
five skeleton units, sharpens its edges, outlines the avatar and enlarges it
square by square; its preview plays the GIF's own frames.

## Platforms

Android, iOS, web, Windows, macOS and Linux.

| | Save | Share |
| --- | --- | --- |
| Android | Gallery, in Pictures/Avatar Generator | ✅ |
| iOS | Photos | ✅ |
| Web | Browser download | Where the browser can share files |
| Windows, macOS, Linux | Downloads folder | Windows and macOS only |

Saving to the gallery is the app's own code: `MainActivity.kt` on Android and
`AppDelegate.swift` on iOS, behind the `com.psbskb.avatargenerator/gallery`
channel. Animated GIFs stay animated in both galleries.

## Development

Flutter 3.50 (Dart 3.14). State is held in
[just_signals](https://pub.dev/packages/just_signals) signals, services are
registered with [just_di](https://pub.dev/packages/just_di), avatars are kept
with [just_storage](https://pub.dev/packages/just_storage), and the colour
picker is [just_colours](https://pub.dev/packages/just_colours).

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

The app icon, for every platform, is drawn by `tool/make_icons.dart` with the
app's own avatar renderer. Run `flutter test tool/make_icons.dart` to write it
again after changing it.

The app uses only the engine's 2D parts, so `pubspec.yaml` turns off the
engine's Box2D build hook. Building for Linux needs the OpenAL and libsndfile
development packages that just_game_engine's audio links against.

Release builds for Android are signed with the key described in
`android/key.properties` (`keyAlias`, `keyPassword`, `storeFile`,
`storePassword`), which is not committed. Without it they use the debug key.
