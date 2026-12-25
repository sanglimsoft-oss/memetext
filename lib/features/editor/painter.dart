import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:memetext_core/memetext_core.dart';

import '../../core/fonts.dart';
import '../../data/media.dart';

const _lineHeight = 1.2;

/// Resolution of a layout that has no picture yet.
const _blankSide = 1080.0;

Rect toRect(Box b) => Rect.fromLTWH(b.left, b.top, b.width, b.height);

/// Lays out [project]; the first panel that has a picture sets the resolution.
MemeLayout layoutFor(MemeProject project, Map<String, ui.Image> images) {
  for (final panel in project.panels) {
    final image = images[panel.image];
    if (image != null) {
      return layoutMeme(
        project,
        PixelSize(image.width.toDouble(), image.height.toDouble()),
      );
    }
  }
  final ratio = project.aspect.ratio ?? 1;
  return layoutMeme(
    project,
    ratio >= 1
        ? PixelSize(_blankSide * ratio, _blankSide)
        : PixelSize(_blankSide, _blankSide / ratio),
  );
}

TextStyle _style(Caption caption, double size) => TextStyle(
  fontFamily: caption.fontFamily,
  fontFamilyFallback: fontFallback,
  fontSize: size,
  height: _lineHeight,
);

TextPainter _line(String text, TextStyle style) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

/// Fitting measures many candidate lines, and a drag redraws every caption on
/// each frame without changing any of these.
final _fitted = <Object, FittedText>{};

FittedText _fit(Caption caption, PixelSize image) {
  final key = (
    caption.displayText,
    caption.fontFamily,
    caption.fontSize,
    caption.width,
    caption.height,
    caption.outlineWidth,
    image.width,
    image.height,
  );
  final cached = _fitted[key];
  if (cached != null) return cached;
  if (_fitted.length >= 64) _fitted.remove(_fitted.keys.first);
  return _fitted[key] = fitCaption(caption, image, (line, size) {
    final painter = _line(line, _style(caption, size));
    final width = painter.width;
    painter.dispose();
    return width;
  }, lineHeight: _lineHeight);
}

void _paintCaption(Canvas canvas, Caption caption, MemeLayout layout) {
  if (caption.text.isEmpty) return;
  final fitted = _fit(caption, layout.size);
  final box = layout.captionBox(caption);
  final size = fitted.fontSize;
  final outline = caption.outlineWidth * size;
  var y = box.top + (box.height - fitted.lines.length * size * _lineHeight) / 2;

  final fill = _style(caption, size).copyWith(color: Color(caption.color));
  final stroke = _style(caption, size).copyWith(
    foreground: Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outline * 2
      ..strokeJoin = StrokeJoin.round
      ..color = Color(caption.outlineColor),
  );
  for (final text in fitted.lines) {
    for (final style in [if (outline > 0) stroke, fill]) {
      final painter = _line(text, style);
      final x = switch (caption.align) {
        CaptionAlign.left => box.left + outline,
        CaptionAlign.center => box.left + (box.width - painter.width) / 2,
        CaptionAlign.right => box.left + box.width - outline - painter.width,
      };
      painter.paint(canvas, Offset(x, y));
      painter.dispose();
    }
    y += size * _lineHeight;
  }
}

/// Draws the meme in layout pixels. The preview and the saved file both come
/// from here, so line breaks and sizes match.
void paintMeme(
  Canvas canvas,
  MemeProject project,
  Map<String, ui.Image> images,
  MemeLayout layout,
) {
  final size = Size(layout.size.width, layout.size.height);
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = Color(project.bandColor),
  );
  for (var i = 0; i < project.panels.length; i++) {
    final panel = project.panels[i];
    final cell = layout.cells[i];
    final image = images[panel.image];
    if (image == null) {
      canvas.drawRect(
        toRect(cell),
        Paint()..color = Color(i.isEven ? 0xFF8A8A8A : 0xFF6E6E6E),
      );
      continue;
    }
    final fit = coverFit(
      PixelSize(image.width.toDouble(), image.height.toDouble()),
      cell,
      panel,
    );
    canvas.drawImageRect(
      image,
      toRect(fit.source),
      toRect(cell),
      Paint()..filterQuality = FilterQuality.high,
    );
  }
  for (final caption in project.captions) {
    _paintCaption(canvas, caption, layout);
  }
  canvas.restore();
}

/// Renders a PNG whose longer side is at most [maxSide].
Future<Uint8List> renderPng(
  MemeProject project,
  Map<String, ui.Image> images, {
  int maxSide = maxImageSide,
}) async {
  final layout = layoutFor(project, images);
  final scale = math.min(
    1.0,
    maxSide / math.max(layout.size.width, layout.size.height),
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  paintMeme(canvas, project, images, layout);
  final picture = recorder.endRecording();
  // Rasterising and PNG encoding run on engine threads, not the UI thread.
  final image = await picture.toImage(
    math.max(1, (layout.size.width * scale).round()),
    math.max(1, (layout.size.height * scale).round()),
  );
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Decodes a picture, shrinking it so that no side exceeds [maxImageSide].
Future<ui.Image> decodeImage(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final longest = math.max(width, height);
      if (longest <= maxImageSide) return const ui.TargetImageSize();
      return width >= height
          ? const ui.TargetImageSize(width: maxImageSide)
          : const ui.TargetImageSize(height: maxImageSide);
    },
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}
