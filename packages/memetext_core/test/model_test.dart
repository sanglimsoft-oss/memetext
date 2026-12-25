import 'package:memetext_core/memetext_core.dart';
import 'package:test/test.dart';

void main() {
  test('JSON round trip', () {
    final project = MemeProject(
      aspect: CanvasAspect.portrait,
      panels: [Panel(image: 'a', zoom: 2), Panel(focusX: 0)],
      topBand: 0.2,
      captions: [Caption(id: 'c', text: '안녕', uppercase: true)],
    );
    expect(MemeProject.decode(project.encode()), project);
    expect(project.toJson()['version'], 1);
    expect(MemeProject.fileName, 'meme.json');
  });

  test('unknown fields are ignored and optional ones default', () {
    final project = MemeProject.decode('{"version":1,"later":true,'
        '"captions":[{"id":"c","extra":1}]}');
    expect(project.panels, [Panel()]);
    expect(project.captions.single, Caption(id: 'c'));
  });

  test('broken input throws FormatException', () {
    for (final source in [
      '{',
      '[]',
      '{"version":2}',
      '{"version":1,"aspect":"round"}',
      '{"version":1,"panels":[]}',
      '{"version":1,"panels":[{"zoom":0.5}]}',
      '{"version":1,"layout":"grid"}',
      '{"version":1,"captions":{}}',
      '{"version":1,"captions":[{"id":"c","x":2}]}',
      '{"version":1,"captions":[{"id":"c"},{"id":"c"}]}',
      '{"version":1,"captions":[{"id":"c","color":-1}]}',
    ]) {
      expect(() => MemeProject.decode(source), throwsFormatException,
          reason: source);
    }
  });

  test('construction limits and uppercase', () {
    expect(() => Caption(id: ''), throwsArgumentError);
    expect(() => Caption(id: 'c', y: double.nan), throwsArgumentError);
    expect(() => PixelSize(0, 1), throwsArgumentError);
    expect(Caption(id: 'c', text: 'so wow', uppercase: true).displayText,
        'SO WOW');
  });
}
