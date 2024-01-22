import 'package:avatar_generator/app/modules/home/controllers/app_theme_controller.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () => HomeController(),
    );
    Get.lazyPut<AppThemeController>(
      () => AppThemeController(),
    );
  }
}
