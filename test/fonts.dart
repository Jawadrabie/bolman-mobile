import 'dart:io';

import 'package:flutter/services.dart';

/// Tests draw text as wide squares unless the real fonts are loaded, which
/// makes layouts overflow that fit on a phone.
Future<void> loadAppFonts() async {
  for (final family in ['Tajawal', 'Inter']) {
    final loader = FontLoader(family);
    final files = Directory('assets/fonts').listSync().whereType<File>();
    for (final f in files.where((f) => f.uri.pathSegments.last.startsWith('$family-'))) {
      loader.addFont(f.readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }
}
