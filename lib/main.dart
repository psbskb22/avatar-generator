import 'package:avatar_generator/app/di.dart';
import 'package:avatar_generator/app/home/home_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerDependencies();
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
      home: const HomeView(),
    );
  }
}
