import 'package:avatar_generator/app/constants/constants.dart';
import 'package:flutter/material.dart';

class AppThemes {
  static Map<String, ThemeData> themes = {
    ThemeState.blue.toString(): ThemeData.light().copyWith(
      primaryColor: Colors.blue,
    ),
    ThemeState.orange.toString(): ThemeData.light().copyWith(
      primaryColor: Colors.orange,
    ),
    ThemeState.purple.toString(): ThemeData.light().copyWith(
      primaryColor: Colors.purple,
    ),
    ThemeState.red.toString(): ThemeData.light().copyWith(
      primaryColor: Colors.red,
    ),
    ThemeState.green.toString(): ThemeData.light().copyWith(
      primaryColor: Colors.green,
    )
  };
}
