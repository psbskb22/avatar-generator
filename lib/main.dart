import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/di.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/studio/studio_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:just_storage/just_storage.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Every part of every avatar, drawn once into one picture the skeleton
  // takes its pieces from.
  final atlas = await buildAvatarAtlas();
  final library = AvatarLibrary(storage: await JustStorage.standard());
  await library.load();
  // The avatar open last time, or a new one.
  final avatar =
      await library.readCurrent() ?? randomAvatar(SeededRandom.fresh());
  final stage = await AvatarStage.start(atlas, avatar);
  registerDependencies(
    renderer: AvatarRenderer(atlas),
    library: library,
    studio: Studio(library: library, avatar: avatar),
    scene: EngineAvatarScene(stage),
  );
  runApp(const AvatarGeneratorApp());
}

class AvatarGeneratorApp extends StatelessWidget {
  const AvatarGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Avatar Generator',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const StudioView(),
    );
  }
}
