import 'package:flutter/material.dart';

class ThemeRegistryWidget extends InheritedWidget {
  final ThemeData lightTheme;
  final ThemeData darkTheme;

  const ThemeRegistryWidget({
    super.key,
    required this.lightTheme,
    required this.darkTheme,
    required super.child,
  });

  static ThemeData lightThemeOf(BuildContext context) {
    final registry = context
        .dependOnInheritedWidgetOfExactType<ThemeRegistryWidget>();

    assert(registry != null, 'No ThemeRegistryWidget found in context.');

    return registry!.lightTheme;
  }

  static ThemeData darkThemeOf(BuildContext context) {
    final registry = context
        .dependOnInheritedWidgetOfExactType<ThemeRegistryWidget>();

    assert(registry != null, 'No ThemeRegistryWidget found in context.');

    return registry!.darkTheme;
  }

  @override
  bool updateShouldNotify(ThemeRegistryWidget oldWidget) {
    return lightTheme != oldWidget.lightTheme ||
        darkTheme != oldWidget.darkTheme;
  }
}
