import 'package:memetext_core/memetext_core.dart';
import 'package:test/test.dart';

/// A monospace font: every character is as wide as the font size.
double mono(String line, double size) => line.runes.length * size;

void main() {
  FittedText fit(String text, double width, double height,
          {double max = 100}) =>
      fitText(text, PixelSize(width, height), mono,
          minSize: 1, maxSize: max, lineHeight: 1);

  test('one short line is limited by the width', () {
    final r = fit('abcd', 100, 100);
    expect(r.fontSize, closeTo(25, 0.05));
    expect(r.lines, ['abcd']);
    expect(r.fits, isTrue);
  });

  test('words wrap at spaces', () {
    // Two lines of 5 characters in 100 x 100: size 20.
    final r = fit('hello world', 100, 100);
    expect(r.lines, ['hello', 'world']);
    expect(r.fontSize, closeTo(20, 0.05));
  });

  test('a long Korean word without spaces is split', () {
    // 16 syllables in a square: 4 lines of 4 at size 25, against 6.25 whole.
    final r = fit('가나다라마바사아자차카타파하거너', 100, 100);
    expect(r.fontSize, closeTo(25, 0.05));
    expect(r.lines, ['가나다라', '마바사아', '자차카타', '파하거너']);
  });

  test('a word stays whole when splitting gains little', () {
    // Whole: 100 / 10 = 10. Split in two lines of 5: 12, only 1.2 times more.
    final r = fit('abcdefghij', 100, 24);
    expect(r.lines, ['abcdefghij']);
    expect(r.fontSize, closeTo(10, 0.05));
  });

  test('a short word is split only when nothing else fits', () {
    // Splitting 'abcd' would double the size, but it has under nine letters.
    expect(fit('abcd', 100, 100).lines, ['abcd']);
    // At 30 or more it cannot stay whole in a width of 100.
    final r =
        fitText('abcd', PixelSize(100, 100), mono, minSize: 30, lineHeight: 1);
    expect(r.fits, isTrue);
    expect(r.lines, ['ab', 'cd']);
    expect(r.fontSize, closeTo(50, 0.05));
  });

  test('line breaks, empty text and the maximum', () {
    expect(fit('a\n\nb', 100, 90).lines, ['a', '', 'b']);
    expect(fit('a\n\nb', 100, 90).fontSize, closeTo(30, 0.05));
    expect(fit('', 100, 100, max: 40).fontSize, 40);
    expect(fit('hi', 1000, 1000, max: 50).fontSize, 50);
  });

  test('overflow at the smallest size is reported', () {
    final r = fitText('abc', PixelSize(5, 5), mono, minSize: 10, maxSize: 20);
    expect(r.fits, isFalse);
    expect(r.fontSize, 10);
    expect(r.lines.join(), 'abc');
    expect(() => fitText('a', PixelSize(5, 5), mono, minSize: 9, maxSize: 8),
        throwsArgumentError);
  });

  test('characters are not torn apart', () {
    expect(characterClusters('e\u0301a'), ['e\u0301', 'a']);
    expect(characterClusters('👍🏽👨‍👩‍👧'), ['👍🏽', '👨‍👩‍👧']);
    expect(characterClusters('🇰🇷🇯🇵'), ['🇰🇷', '🇯🇵']);
    expect(characterClusters('\u1112\u1161\u11AB'), ['\u1112\u1161\u11AB']);
  });

  test('captions include the outline and uppercase', () {
    final caption = Caption(
        id: 'c',
        text: 'abcd',
        uppercase: true,
        width: 1,
        height: 1,
        fontSize: 0.5,
        outlineWidth: 0.5);
    // Width is (4 + 2 * 0.5) * size <= 100, so size is 20.
    final r = fitCaption(caption, PixelSize(100, 100), mono, minSize: 1);
    expect(r.lines, ['ABCD']);
    expect(r.fontSize, closeTo(20, 0.05));
  });
}
