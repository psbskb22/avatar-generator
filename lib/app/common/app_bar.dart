import 'package:avatar_generator/app/common/custom_widget.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget {
  final Function callback;
  const CustomAppBar({required this.callback, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).primaryColor,
      centerTitle: true,
      leading: Padding(
        padding: const EdgeInsets.all(5),
        child: MaterialButton(
            onPressed: () {
              callback();
            },
            child: const Center(
                child: Icon(
              Icons.menu,
              color: Colors.white,
            ))),
      ),
      title: const Text('Avatar Generator'),
    );
  }
}
