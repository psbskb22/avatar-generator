import 'package:flutter/material.dart';

class WidgetToImage extends StatefulWidget {
  final Function(GlobalKey key) child;
  const WidgetToImage({required this.child, Key? key}) : super(key: key);

  @override
  WidgetToImageState createState() => WidgetToImageState();
}

class WidgetToImageState extends State<WidgetToImage> {
  final globalKey = GlobalKey();
  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: globalKey,
      child: widget.child(globalKey),
    );
  }
}
