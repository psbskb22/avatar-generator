import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/di.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/settings.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/studio/studio_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:avatar_generator/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:just_di/just_di.dart';
import 'package:just_signals/just_signals.dart';
import 'package:just_storage/just_storage.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Every part of every avatar, drawn once into one picture the skeleton
  // takes its pieces from.
  final atlas = await buildAvatarAtlas();
  final storage = await JustStorage.standard();
  final library = AvatarLibrary(storage: storage);
  final settings = AppSettings(storage: storage);
  await (library.load(), settings.load()).wait;
  // The avatar open last time, or a new one.
  final avatar =
      await library.readCurrent() ?? randomAvatar(SeededRandom.fresh());
  final stage = await AvatarStage.start(atlas, avatar);
  registerDependencies(
    renderer: AvatarRenderer(atlas),
    library: library,
    studio: Studio(library: library, avatar: avatar),
    scene: EngineAvatarScene(stage),
    settings: settings,
  );
  runApp(const AvatarGeneratorApp());
}

class AvatarGeneratorApp extends StatelessWidget {
  const AvatarGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return SignalBuilder<ThemeMode>(
      signal: JustDi.get<AppSettings>().themeMode,
      builder: (context, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Avatar Generator',
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: const StudioView(),
      ),
    );
  }
}
