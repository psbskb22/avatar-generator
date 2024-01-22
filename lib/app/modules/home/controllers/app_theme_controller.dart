import 'package:avatar_generator/app/common/app_theme.dart';
import 'package:avatar_generator/app/constants/constants.dart';
import 'package:get/get.dart';

class AppThemeController extends GetxController {
  final themeState = ThemeState.blue.obs;
  final themeData = AppThemes.themes[ThemeState.blue.toString()].obs;
  @override
  void onInit() {
    themeState.value = ThemeState.blue;
    themeData.value = AppThemes.themes[themeState.value.toString()];
    super.onInit();
  }

  @override
  void onClose() {}
  void changeTheme(ThemeState selectedThemeState) {
    //themeData.value = AppThemes().themes[selectedThemeState.toString()];
    themeState.value = selectedThemeState;
  }
}
