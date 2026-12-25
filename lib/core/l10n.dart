import 'package:flutter/widgets.dart';

extension Tr on BuildContext {
  /// Korean on Korean devices, English everywhere else.
  String tr(String en, String ko) =>
      Localizations.localeOf(this).languageCode == 'ko' ? ko : en;
}
