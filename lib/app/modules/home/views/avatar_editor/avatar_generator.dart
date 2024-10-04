import 'dart:typed_data';
import 'package:avatar_generator/app/common/custom_widget.dart';
import 'package:avatar_generator/app/common/future_loader_widget.dart';
import 'package:avatar_generator/app/extensions/text_extension.dart';
import 'package:avatar_generator/app/common/utils.dart';
import 'package:avatar_generator/app/functions/widget_to_image.dart';
import 'package:avatar_generator/app/helper/custom_data_state.dart';
import 'package:avatar_generator/app/modules/home/cubits/avatar_generator_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';

class AvatarGenerator extends StatelessWidget {
  const AvatarGenerator({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    GlobalKey? key;
    Uint8List? pngByte;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
              color: Get.theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Get.theme.colorScheme.shadow.withOpacity(0.05),
                  blurRadius: 5,
                  spreadRadius: 5,
                )
              ],
              borderRadius: BorderRadius.circular(10)),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 0),
                  child: BlocBuilder<AvatarGeneratorCubit, CustomDataState>(
                    builder: (context, state) {
                      if (state is CustomErrorDataState) {
                        return Center(
                            child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Lottie.asset('assets/animations/failed.json',
                                repeat: false),
                            Text(state.error),
                          ],
                        ));
                      }
                      if (state is CustomHasDataState) {
                        AvatarData avatarData = state.data;
                        return WidgetToImage(child: (key) {
                          key = key;
                          return SvgPicture.network(
                            avatarData.url,
                            width: 1000,
                            placeholderBuilder: (BuildContext context) =>
                                Container(
                                    padding: const EdgeInsets.all(10.0),
                                    child: const Center(
                                      child: SizedBox(
                                          height: 30,
                                          width: 30,
                                          child: CircularProgressIndicator()),
                                    )),
                          );
                        });
                      } else {
                        return const Center(child: CircularProgressIndicator());
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        BlocBuilder<AvatarGeneratorCubit, CustomDataState>(
          builder: (context, state) {
            if (state is CustomHasDataState) {
              AvatarData avatarData = state.data;
              Future<String?> getImagePath() async {
                pngByte = await Utils.capture(key!);
                String? path =
                    await Utils.saveUint8ListImage(pngByte!, 'my_avatar_image');
                return path;
              }

              return Align(
                alignment: Alignment.topRight,
                child: Column(
                  children: [
                    CustomButton(
                      width: 50,
                      height: 50,
                      margin: const EdgeInsets.all(10),
                      backgroundColor: Theme.of(context).primaryColor,
                      centerTitle: true,
                      onTap: () async {
                        String? path =
                            await FutureLoaderWidget().loader(getImagePath());
                        path != null
                            ? Share.shareXFiles([XFile(path)],
                                subject:
                                    'Avatar Of ${avatarData.name.toTitleCase}')
                            : null;
                      },
                      title: const Icon(
                        Icons.share,
                        color: Colors.white,
                      ),
                    ),
                    CustomButton(
                      width: 50,
                      height: 50,
                      margin: const EdgeInsets.only(
                        left: 10,
                        right: 10,
                      ),
                      backgroundColor: Theme.of(context).primaryColor,
                      centerTitle: true,
                      onTap: () async {
                        String? path =
                            await FutureLoaderWidget().loader(getImagePath());
                        print(path);
                      },
                      title: const Icon(
                        Icons.download,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Container();
          },
        ),
      ],
    );
  }
}
