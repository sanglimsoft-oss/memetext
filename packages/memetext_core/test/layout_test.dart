import 'package:memetext_core/memetext_core.dart';
import 'package:test/test.dart';

void main() {
  final landscape = PixelSize(1920, 1080);

  test('crop rectangles', () {
    expect(cropRect(landscape, CanvasAspect.square),
        const Box(420, 0, 1080, 1080));
    expect(cropRect(landscape, CanvasAspect.square, focusX: 0),
        const Box(0, 0, 1080, 1080));
    expect(cropRect(landscape, CanvasAspect.portrait),
        const Box(528, 0, 864, 1080));
    expect(cropRect(PixelSize(1000, 1000), CanvasAspect.wide),
        const Box(0, 218.75, 1000, 562.5));
    expect(cropRect(landscape, CanvasAspect.original),
        const Box(0, 0, 1920, 1080));
  });

  test('split cells', () {
    const area = Box(0, 0, 210, 100);
    expect(splitCells(area, 2, SplitLayout.columns, gap: 10),
        const [Box(0, 0, 100, 100), Box(110, 0, 100, 100)]);
    expect(splitCells(area, 4, SplitLayout.grid, gap: 10).last,
        const Box(110, 55, 100, 45));
    expect(
        splitCells(area, 4, SplitLayout.rows).last, const Box(0, 75, 210, 25));
    expect(() => splitCells(area, 5, SplitLayout.rows), throwsArgumentError);
    expect(() => splitCells(area, 3, SplitLayout.grid), throwsArgumentError);
    expect(() => splitCells(area, 3, SplitLayout.columns, gap: 200),
        throwsArgumentError);
  });

  test('cover fit', () {
    final image = PixelSize(200, 100);
    const cell = Box(10, 20, 100, 100);
    final centered = coverFit(image, cell);
    expect(centered.scale, 1);
    expect(centered.destination, const Box(-40, 20, 200, 100));
    expect(centered.source, const Box(50, 0, 100, 100));
    final zoomed = coverFit(image, cell, Panel(focusX: 1, focusY: 0, zoom: 2));
    expect(zoomed.destination, const Box(-290, 20, 400, 200));
    expect(zoomed.source, const Box(150, 0, 50, 50));
    expect(() => coverFit(image, const Box(0, 0, 0, 1)), throwsArgumentError);
  });

  test('meme layout with bands and caption boxes', () {
    final layout = layoutMeme(
        MemeProject(
            aspect: CanvasAspect.square, topBand: 0.25, bottomBand: 0.1),
        landscape);
    expect(layout.size, PixelSize(1080, 1458));
    expect(layout.topBand, const Box(0, 0, 1080, 270));
    expect(layout.picture, const Box(0, 270, 1080, 1080));
    expect(layout.bottomBand, const Box(0, 1350, 1080, 108));
    expect(layout.cells, [layout.picture]);
    final box = layout.captionBox(Caption(id: 'c', width: 0.5, height: 0.5));
    expect(box, const Box(270, 364.5, 540, 729));
  });
}
