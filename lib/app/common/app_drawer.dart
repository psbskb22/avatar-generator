import 'package:avatar_generator/app/common/app_theme.dart';
import 'package:avatar_generator/app/constants/constants.dart';
import 'package:avatar_generator/app/modules/home/controllers/app_theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';

class CustomAppDrawer extends StatelessWidget {
  final Function onTap;

  const CustomAppDrawer({required this.onTap, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 300,
          decoration:
              BoxDecoration(color: Theme.of(context).colorScheme.surface),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Image(
                height: 150,
                image: AssetImage('assets/icon/avatar_generator_logo.png'),
              ),
              Text(
                'Avatar Generator',
                style: GoogleFonts.roboto(
                    fontSize: 30, color: Theme.of(context).primaryColor),
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 10, right: 10),
          child: MaterialButton(
            onPressed: () {
              onTap();
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            color: Theme.of(context).colorScheme.surface,
            child: const SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.person, color: Colors.white),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Avatar Editor',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
        const ThemeDataSettings(),
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 10, right: 10),
          child: MaterialButton(
            onPressed: () async {
              PackageInfo packageInfo = await PackageInfo.fromPlatform();
              showAboutDialog(
                  context: context,
                  applicationVersion: packageInfo.version,
                  applicationIcon: const Image(
                    height: 50,
                    image: AssetImage('assets/icon/avatar_generator_logo.png'),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: Text('Build Number: ${packageInfo.buildNumber}'),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: Text('Package Name: ${packageInfo.packageName}'),
                    ),
                    // Padding(
                    //   padding: const EdgeInsets.symmetric(horizontal: 0),
                    //   child: Text(
                    //       'Build Signeture: ${packageInfo.buildSignature}'),
                    // )
                  ]);
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            color: Theme.of(context).colorScheme.surface,
            child: const SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.details_rounded,
                    color: Colors.white,
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'About',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }
}

class ThemeDataSettings extends StatefulWidget {
  const ThemeDataSettings({Key? key}) : super(key: key);

  @override
  State<ThemeDataSettings> createState() => _ThemeDataSettingsState();
}

class _ThemeDataSettingsState extends State<ThemeDataSettings> {
  bool showThemeDataSetting = true;
  AppThemeController appThemeController = Get.find();
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 10, right: 10),
          child: MaterialButton(
            onPressed: () {
              setState(() {
                showThemeDataSetting = !showThemeDataSetting;
              });
            },
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                const SizedBox(
                  height: 60,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(Icons.settings, color: Colors.white),
                      SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child: Text(
                          'ThemeData Setting',
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Visibility(
                  visible: showThemeDataSetting,
                  child: Container(
                    height: 50,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var value in ThemeState.values)
                          Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: MaterialButton(
                                onPressed: () {
                                  print('tap');
                                  appThemeController.changeTheme(value);
                                },
                                color:
                                    AppThemes.themes[value.toString()] != null
                                        ? AppThemes.themes[value.toString()]!
                                            .primaryColor
                                        : Colors.white,
                                shape: RoundedRectangleBorder(
                                    side: appThemeController.themeState.value ==
                                            value
                                        ? const BorderSide(
                                            color: Colors.white,
                                            width: 3,
                                            style: BorderStyle.solid)
                                        : BorderSide.none,
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),

                        // AspectRatio(
                        //   aspectRatio: 1,
                        //   child: MaterialButton(
                        //     onPressed: () {
                        //       print('tap');
                        //       appThemeController.changeTheme(ThemeState.orange);
                        //     },
                        //     color: Colors.orange[200]!,
                        //     shape: RoundedRectangleBorder(
                        //         borderRadius: BorderRadius.circular(10)),
                        //   ),
                        // ),
                        // const SizedBox(
                        //   width: 10,
                        // ),
                        // AspectRatio(
                        //   aspectRatio: 1,
                        //   child: MaterialButton(
                        //     onPressed: () {
                        //       print('tap');
                        //       appThemeController.changeTheme(ThemeState.purple);
                        //     },
                        //     color: Colors.purple[200]!,
                        //     shape: RoundedRectangleBorder(
                        //         borderRadius: BorderRadius.circular(10)),
                        //   ),
                        // ),
                        // const SizedBox(
                        //   width: 10,
                        // ),
                        // AspectRatio(
                        //   aspectRatio: 1,
                        //   child: MaterialButton(
                        //     onPressed: () {
                        //       print('tap');
                        //       appThemeController.changeTheme(ThemeState.red);
                        //     },
                        //     color: Colors.red[200]!,
                        //     shape: RoundedRectangleBorder(
                        //         borderRadius: BorderRadius.circular(10)),
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }
}
