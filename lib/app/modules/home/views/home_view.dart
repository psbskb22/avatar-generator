import 'package:avatar_generator/app/common/app_bar.dart';
import 'package:avatar_generator/app/common/app_drawer.dart';
import 'package:avatar_generator/app/modules/home/cubits/avatar_generator_cubit.dart';
import 'package:avatar_generator/app/modules/home/views/avatar_editor/avatar_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:get/get.dart';

import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocProvider(
          create: (context) => AvatarGeneratorCubit()..getAvatar(),
          child: const HomeWidget(),
        ),
      ),
    );
  }
}

class HomeWidget extends StatelessWidget {
  const HomeWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: const AvatarEditor(),
    );
  }
}
