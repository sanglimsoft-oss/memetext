import 'dart:math' as math;

import 'geometry.dart';
import 'model.dart';

/// Returns the width of one line of text at a font size.
typedef TextMeasure = double Function(String line, double fontSize);

/// Text broken into lines at a font size.
final class FittedText {
  /// Creates a result.
  FittedText(this.fontSize, Iterable<String> lines, {required this.fits})
      : lines = List.unmodifiable(lines);

  /// Chosen size in the units of the box.
  final double fontSize;

  /// Lines to draw, top to bottom.
  final List<String> lines;

  /// False when the text overflows even at the smallest size.
  final bool fits;
}

bool _joinsPrevious(int rune) =>
    (rune >= 0x0300 && rune <= 0x036F) || // combining accents
    (rune >= 0x1160 && rune <= 0x11FF) || // Hangul vowels and finals
    rune == 0x0E31 || // Thai marks
    (rune >= 0x0E34 && rune <= 0x0E3A) ||
    (rune >= 0x0E47 && rune <= 0x0E4E) ||
    (rune >= 0x3099 && rune <= 0x309A) || // kana voicing marks
    (rune >= 0xFE00 && rune <= 0xFE0F) || // variation selectors
    (rune >= 0x1F3FB && rune <= 0x1F3FF) || // skin tones
    rune == 0x200D; // zero width joiner

bool _isFlagLetter(int rune) => rune >= 0x1F1E6 && rune <= 0x1F1FF;

/// Splits [word] where a line may break without tearing a character apart.
List<String> characterClusters(String word) {
  final clusters = <String>[];
  var joined = false;
  var openFlag = false;
  for (final rune in word.runes) {
    final char = String.fromCharCode(rune);
    final flagEnd = openFlag && _isFlagLetter(rune);
    if (clusters.isNotEmpty && (joined || flagEnd || _joinsPrevious(rune))) {
      clusters.last += char;
    } else {
      clusters.add(char);
    }
    openFlag = _isFlagLetter(rune) && !flagEnd;
    joined = rune == 0x200D;
  }
  return clusters;
}

/// Words up to this many characters are split only when nothing else fits.
const _shortWord = 8;

/// Greedy wrapping at [fontSize]. Words are split only when they are wider
/// than [maxWidth] on their own; `shortestSplit` is the length of the shortest
/// word that was.
({List<String> lines, int? shortestSplit, bool overflow}) _wrap(
    String text, double maxWidth, double fontSize, TextMeasure measure) {
  final lines = <String>[];
  int? shortestSplit;
  var overflow = false;
  bool fits(String s) => measure(s, fontSize) <= maxWidth;
  for (final paragraph in text.split('\n')) {
    var line = '';
    for (final word in paragraph.split(RegExp(r'[ \t\r]+'))) {
      if (word.isEmpty) continue;
      final joined = line.isEmpty ? word : '$line $word';
      if (fits(joined)) {
        line = joined;
        continue;
      }
      if (line.isNotEmpty) lines.add(line);
      line = '';
      if (fits(word)) {
        line = word;
        continue;
      }
      final clusters = characterClusters(word);
      shortestSplit =
          math.min(shortestSplit ?? clusters.length, clusters.length);
      for (final cluster in clusters) {
        if (line.isNotEmpty && !fits('$line$cluster')) {
          lines.add(line);
          line = '';
        }
        line += cluster;
        if (!fits(line)) overflow = true;
      }
    }
    lines.add(line);
  }
  return (lines: lines, shortestSplit: shortestSplit, overflow: overflow);
}

/// Finds the largest font size between [minSize] and [maxSize] at which [text]
/// fits in [box], and the matching line breaks. [measure] must not get narrower
/// as the size grows. Words stay whole unless splitting long ones (over eight
/// characters) allows a size at least [splitGain] times larger, or the text
/// cannot fit at all without splitting.
FittedText fitText(
  String text,
  PixelSize box,
  TextMeasure measure, {
  double minSize = 8,
  double maxSize = 200,
  double lineHeight = 1.2,
  double splitGain = 1.5,
}) {
  if (!(minSize > 0 && maxSize >= minSize && maxSize.isFinite)) {
    throw ArgumentError('need 0 < minSize <= maxSize');
  }
  if (!(lineHeight > 0 && splitGain >= 1)) {
    throw ArgumentError('need lineHeight > 0 and splitGain >= 1');
  }

  // The searches below revisit the same sizes, so each line is measured once.
  final widths = <(String, double), double>{};
  double measureOnce(String line, double size) =>
      widths[(line, size)] ??= measure(line, size);

  // Only words of at least `splittable` characters may be split.
  FittedText? attempt(double size, num splittable) {
    final wrapped = _wrap(text, box.width, size, measureOnce);
    final shortest = wrapped.shortestSplit;
    if (wrapped.overflow || (shortest != null && shortest < splittable)) {
      return null;
    }
    if (wrapped.lines.length * size * lineHeight > box.height) return null;
    return FittedText(size, wrapped.lines, fits: true);
  }

  FittedText? largest(num splittable) {
    final atMax = attempt(maxSize, splittable);
    if (atMax != null) return atMax;
    var best = attempt(minSize, splittable);
    if (best == null) return null;
    var low = minSize, high = maxSize;
    while (high - low > 0.05) {
      final middle = (low + high) / 2;
      final result = attempt(middle, splittable);
      if (result == null) {
        high = middle;
      } else {
        low = middle;
        best = result;
      }
    }
    return best;
  }

  final whole = largest(double.infinity);
  final split = largest(_shortWord + 1);
  if (whole != null &&
      (split == null || split.fontSize < whole.fontSize * splitGain)) {
    return whole;
  }
  return split ??
      largest(0) ??
      FittedText(minSize, _wrap(text, box.width, minSize, measureOnce).lines,
          fits: false);
}

/// Fits [caption] into its box on an image of size [image]. The outline is
/// included in the measured width and height.
FittedText fitCaption(Caption caption, PixelSize image, TextMeasure measure,
    {double minSize = 8, double lineHeight = 1.2}) {
  final maxSize = caption.fontSize * image.width;
  final outline = caption.outlineWidth;
  final box =
      PixelSize(caption.width * image.width, caption.height * image.height);
  return fitText(
    caption.displayText,
    box,
    (line, size) => line.isEmpty ? 0 : measure(line, size) + 2 * outline * size,
    minSize: math.min(minSize, maxSize),
    maxSize: maxSize,
    lineHeight: lineHeight,
  );
}
