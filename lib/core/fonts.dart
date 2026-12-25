import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A font offered for captions; [family] is stored in `meme.json`.
class CaptionFont {
  const CaptionFont(this.family, this.en, this.ko, this.license);

  final String family;
  final String en;
  final String ko;

  /// Asset holding the font license, or null for the system font.
  final String? license;
}

const captionFonts = [
  CaptionFont('Anton', 'Anton', '앤턴', 'assets/fonts/OFL-anton.txt'),
  CaptionFont(
    'BlackHanSans',
    'Black Han',
    '검은고딕',
    'assets/fonts/OFL-blackhansans.txt',
  ),
  CaptionFont('DoHyeon', 'Do Hyeon', '도현', 'assets/fonts/OFL-dohyeon.txt'),
  CaptionFont(
    'NanumGothicEB',
    'Nanum Gothic',
    '나눔고딕',
    'assets/fonts/OFL-nanumgothic.txt',
  ),
  CaptionFont('sans-serif', 'System', '기본', null),
];

/// Used when the chosen font has no glyph, mostly Hangul in Latin fonts.
const fontFallback = ['BlackHanSans'];

void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final font in captionFonts) {
      final path = font.license;
      if (path == null) continue;
      yield LicenseEntryWithLineBreaks([
        font.family,
      ], await rootBundle.loadString(path));
    }
  });
}
