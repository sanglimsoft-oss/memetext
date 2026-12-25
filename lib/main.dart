import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/fonts.dart';

void main() {
  registerFontLicenses();
  runApp(const ProviderScope(child: App()));
}
