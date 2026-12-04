import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/settings.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:just_di/just_di.dart';

/// Registers the app's services with just_di. Call once, before `runApp`,
/// with what [main] has set up.
void registerDependencies({
  required AvatarRenderer renderer,
  required AvatarLibrary library,
  required Studio studio,
  required AvatarScene scene,
  required AppSettings settings,
  AvatarExporter? exporter,
}) {
  JustDi.registerSingleton<AppSettings>(
    settings,
    dispose: (settings) => settings.dispose(),
  );
  JustDi.registerSingleton<AvatarRenderer>(renderer);
  JustDi.registerSingleton<AvatarLibrary>(
    library,
    dispose: (library) => library.dispose(),
  );
  JustDi.registerSingleton<Studio>(
    studio,
    dispose: (studio) => studio.dispose(),
  );
  JustDi.registerSingleton<AvatarScene>(scene);
  JustDi.registerSingleton<AvatarExporter>(
    exporter ?? AvatarExporter(renderer),
  );
}
