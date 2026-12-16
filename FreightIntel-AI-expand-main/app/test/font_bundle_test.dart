import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:freightintel/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test(
    'Seluruh 5 bobot font Onest (w400-w800) termuat dari bundel aset lokal tanpa internet',
    () async {
      const fonts = <String>[
        'assets/fonts/Onest-Regular.ttf',
        'assets/fonts/Onest-Medium.ttf',
        'assets/fonts/Onest-SemiBold.ttf',
        'assets/fonts/Onest-Bold.ttf',
        'assets/fonts/Onest-ExtraBold.ttf',
      ];

      for (final font in fonts) {
        final data = await rootBundle.load(font);
        expect(data.lengthInBytes, greaterThan(0), reason: 'Aset tidak dimuat: $font');
      }

      expect(GoogleFonts.config.allowRuntimeFetching, isFalse);
    },
  );
}
