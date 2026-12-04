# Avatar Generator

Turns any name into a personal avatar, in 19 styles from
[DiceBear](https://www.dicebear.com). The same name always gives the same
avatar. Share it, or save it to your photo gallery.

[Get it on Google Play](https://play.google.com/store/apps/details?id=com.psbskb.avatargenerator)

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
channel.

## Credits

The avatar styles are made by different artists, several under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The app shows the
artist and licence of each style under the avatar, as DiceBear includes them
in every image.

## Development

Flutter 3.50 (Dart 3.14). State is held in [just_signals](https://pub.dev/packages/just_signals)
signals and services are registered with [just_di](https://pub.dev/packages/just_di).

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Release builds for Android are signed with the key described in
`android/key.properties` (`keyAlias`, `keyPassword`, `storeFile`,
`storePassword`), which is not committed. Without it they use the debug key.
