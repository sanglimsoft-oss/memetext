import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/home/home_page.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const HomePage(),
    );
  }
}

/// Neutral greys with one accent for actions and selection.
ThemeData _theme(Brightness brightness) {
  final accent = brightness == Brightness.light
      ? const Color(0xFFB3401F)
      : const Color(0xFFFF9B7A);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Colors.black,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: accent,
        onPrimary: brightness == Brightness.light ? Colors.white : Colors.black,
        tertiary: accent,
      );
  return ThemeData(colorScheme: scheme);
}
