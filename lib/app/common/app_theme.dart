import 'package:avatar_generator/app/constants/constants.dart';
import 'package:flutter/material.dart';

class AppThemes {
  static Map<String, ThemeData> themes = {
    ThemeState.blue.toString(): ThemeData.light().copyWith(
      backgroundColor: Colors.blue[300],
      primaryColor: Colors.blue,
    ),
    ThemeState.orange.toString(): ThemeData.light().copyWith(
      backgroundColor: Colors.orange[300],
      primaryColor: Colors.orange,
    ),
    ThemeState.purple.toString(): ThemeData.light().copyWith(
      backgroundColor: Colors.purple[300],
      primaryColor: Colors.purple,
    ),
    ThemeState.red.toString(): ThemeData.light().copyWith(
      backgroundColor: Colors.red[300],
      primaryColor: Colors.red,
    ),
    ThemeState.green.toString(): ThemeData.light().copyWith(
        backgroundColor: Colors.green[300], primaryColor: Colors.green),
  };
}
