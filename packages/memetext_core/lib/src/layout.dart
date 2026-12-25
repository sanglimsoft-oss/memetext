import 'dart:math' as math;

import 'geometry.dart';
import 'model.dart';

/// The largest part of [source] with the shape of [aspect]. The focus values
/// (0 to 1) say which side of the excess is kept.
Box cropRect(PixelSize source, CanvasAspect aspect,
    {double focusX = 0.5, double focusY = 0.5}) {
  final ratio = aspect.ratio;
  var width = source.width, height = source.height;
  if (ratio != null) {
    if (source.width / source.height > ratio) {
      width = height * ratio;
    } else {
      height = width / ratio;
    }
  }
  return Box((source.width - width) * focusX.clamp(0, 1),
      (source.height - height) * focusY.clamp(0, 1), width, height);
}

/// Cuts [area] into [count] equal cells separated by [gap] pixels, in reading
/// order.
List<Box> splitCells(Box area, int count, SplitLayout layout,
    {double gap = 0}) {
  if (count < 1 || count > 4) {
    throw ArgumentError.value(count, 'count', 'must be 1 to 4');
  }
  if (layout == SplitLayout.grid && count != 4) {
    throw ArgumentError('the grid layout needs 4 cells');
  }
  final columns = switch (layout) {
    SplitLayout.columns => count,
    SplitLayout.rows => 1,
    SplitLayout.grid => 2,
  };
  final rows = count ~/ columns;
  final width = (area.width - gap * (columns - 1)) / columns;
  final height = (area.height - gap * (rows - 1)) / rows;
  if (gap < 0 || width <= 0 || height <= 0) {
    throw ArgumentError.value(gap, 'gap', 'does not fit the area');
  }
  return [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < columns; c++)
        Box(area.left + c * (width + gap), area.top + r * (height + gap), width,
            height),
  ];
}

/// How to draw a picture so that it fills a cell without distortion.
final class CoverFit {
  /// Creates a fit.
  const CoverFit(this.scale, this.destination, this.source);

  /// Zoom applied to the picture.
  final double scale;

  /// Where the whole scaled picture lands; clip it to the cell.
  final Box destination;

  /// The part of the picture, in its own pixels, that shows in the cell.
  final Box source;
}

/// Scales [image] to cover [cell], honoring the focus and zoom of [panel].
CoverFit coverFit(PixelSize image, Box cell, [Panel? panel]) {
  final p = panel ?? Panel();
  if (!(cell.width > 0 && cell.height > 0)) {
    throw ArgumentError.value(cell, 'cell', 'must not be empty');
  }
  final scale =
      math.max(cell.width / image.width, cell.height / image.height) * p.zoom;
  final width = image.width * scale, height = image.height * scale;
  final left = cell.left - (width - cell.width) * p.focusX;
  final top = cell.top - (height - cell.height) * p.focusY;
  return CoverFit(
    scale,
    Box(left, top, width, height),
    Box((cell.left - left) / scale, (cell.top - top) / scale,
        cell.width / scale, cell.height / scale),
  );
}

/// Pixel geometry of a finished meme.
final class MemeLayout {
  MemeLayout._(
      this.size, this.picture, this.topBand, this.bottomBand, this.cells);

  /// Size of the finished image.
  final PixelSize size;

  /// The picture area, between the bands.
  final Box picture;

  /// The band above the picture; zero high when unused.
  final Box topBand;

  /// The band below the picture; zero high when unused.
  final Box bottomBand;

  /// One rectangle per panel.
  final List<Box> cells;

  /// The box of [caption] in pixels of the finished image.
  Box captionBox(Caption caption) {
    final width = caption.width * size.width;
    final height = caption.height * size.height;
    return Box(caption.x * size.width - width / 2,
        caption.y * size.height - height / 2, width, height);
  }
}

/// Lays out [project]; [source] is the size of the first panel's picture, which
/// decides the resolution. Band heights are rounded to whole pixels.
MemeLayout layoutMeme(MemeProject project, PixelSize source) {
  final crop = cropRect(source, project.aspect);
  final top = (crop.height * project.topBand).roundToDouble();
  final bottom = (crop.height * project.bottomBand).roundToDouble();
  final picture = Box(0, top, crop.width, crop.height);
  // A very wide or tall picture must not be eaten up by the gaps.
  final gap =
      math.min(project.gap * crop.width, math.min(crop.width, crop.height) / 4);
  return MemeLayout._(
    PixelSize(crop.width, top + crop.height + bottom),
    picture,
    Box(0, 0, crop.width, top),
    Box(0, picture.bottom, crop.width, bottom),
    List.unmodifiable(
        splitCells(picture, project.panels.length, project.layout, gap: gap)),
  );
}
