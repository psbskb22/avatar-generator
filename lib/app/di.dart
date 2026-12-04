import 'package:just_di/just_di.dart';

import 'avatar/avatar_export.dart';
import 'avatar/avatar_store.dart';
import 'avatar/dicebear_api.dart';

/// Registers the app's services with just_di. Call once, before `runApp`.
void registerDependencies() {
  JustDi.registerLazySingleton<DiceBearApi>(
    DiceBearApi.new,
    dispose: (api) => api.close(),
  );
  JustDi.registerLazySingleton<AvatarStore>(
    () => AvatarStore(api: JustDi.get<DiceBearApi>())..generate(),
    dispose: (store) => store.dispose(),
  );
  JustDi.registerLazySingleton<AvatarExporter>(AvatarExporter.new);
}
