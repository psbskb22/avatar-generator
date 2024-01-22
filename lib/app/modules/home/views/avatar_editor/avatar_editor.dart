import 'package:avatar_generator/app/constants/constants.dart';
import 'package:avatar_generator/app/extensions/text_extension.dart';
import 'package:avatar_generator/app/modules/home/cubits/avatar_generator_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';

import 'avatar_generator.dart';

class AvatarEditor extends StatelessWidget {
  const AvatarEditor({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final TextEditingController textEditingController = TextEditingController();
    String currentAvatarStyle = CommonConstant.avatarStyle.first;
    return Column(
      children: [
        const Expanded(
          child: AvatarGenerator(),
        ),
        const SizedBox(height: 8),
        StyleSelectorWidget(
          onSelect: (style) {
            currentAvatarStyle = style;
          },
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          width: Get.width,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: textEditingController,
                  decoration: InputDecoration(
                    hintText: 'Avatar Name',
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          width: 1, color: Get.theme.colorScheme.primary),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          width: 1, color: Get.theme.colorScheme.primary),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(
                          width: 1, color: Get.theme.colorScheme.primary),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  context.read<AvatarGeneratorCubit>().getAvatar(
                        avatarStyle: currentAvatarStyle,
                        name: textEditingController.text,
                      );
                },
                child: Container(
                  height: 60,
                  width: 60,
                  decoration: BoxDecoration(
                    color: Get.theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.generating_tokens_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class StyleSelectorWidget extends StatefulWidget {
  final Function(String) onSelect;
  const StyleSelectorWidget({
    super.key,
    required this.onSelect,
  });

  @override
  State<StyleSelectorWidget> createState() => _StyleSelectorWidgetState();
}

class _StyleSelectorWidgetState extends State<StyleSelectorWidget> {
  int selectedStyleIndex = 0;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      width: Get.width,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (int i = 0; i < CommonConstant.avatarStyle.length; i++)
            Row(
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      selectedStyleIndex = i;
                    });
                    widget.onSelect(CommonConstant.avatarStyle[i]);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 120,
                    width: 100,
                    decoration: BoxDecoration(
                      color: selectedStyleIndex == i
                          ? Get.theme.colorScheme.primaryContainer
                          : Get.theme.colorScheme.background,
                      border: Border.all(
                        color: Get.theme.colorScheme.primaryContainer,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                        child: Text(
                      CommonConstant.avatarStyle[i].toTitleCase,
                      textAlign: TextAlign.center,
                    )),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
        ],
      ),
    );
  }
}

class GenderSelectorWidget extends StatefulWidget {
  final Function onChange;
  const GenderSelectorWidget({
    super.key,
    required this.onChange,
  });

  @override
  State<GenderSelectorWidget> createState() => _GenderSelectorWidgetState();
}

class _GenderSelectorWidgetState extends State<GenderSelectorWidget> {
  final OverlayPortalController overlayPortalController =
      OverlayPortalController();
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        overlayPortalController.isShowing
            ? overlayPortalController.hide()
            : overlayPortalController.show();
      },
      child: OverlayPortal(
        controller: overlayPortalController,
        overlayChildBuilder: (context) {
          return Positioned(
            right: 10,
            bottom: 150,
            child: Column(
              children: [
                Container(
                  height: 60,
                  width: 60,
                  decoration: BoxDecoration(
                    color: Get.theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 60,
                  width: 60,
                  decoration: BoxDecoration(
                    color: Get.theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            ),
          );
        },
        child: Container(
          height: 60,
          width: 60,
          decoration: BoxDecoration(
            color: Get.theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
