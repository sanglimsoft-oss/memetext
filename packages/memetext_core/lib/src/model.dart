import 'dart:convert';

import 'json.dart';

/// Shape of the picture area.
enum CanvasAspect {
  /// 1:1.
  square(1),

  /// 4:5.
  portrait(4 / 5),

  /// 16:9.
  wide(16 / 9),

  /// The shape of the source picture.
  original(null);

  const CanvasAspect(this.ratio);

  /// Width divided by height, or null to keep the source shape.
  final double? ratio;
}

/// Horizontal alignment of caption lines.
enum CaptionAlign {
  /// Flush left.
  left,

  /// Centered.
  center,

  /// Flush right.
  right,
}

/// Arrangement of split panels.
enum SplitLayout {
  /// Side by side.
  columns,

  /// Stacked.
  rows,

  /// Two by two; needs exactly four panels.
  grid,
}

void _requireRange(double v, double min, double max, String name) {
  if (!(v >= min && v <= max)) {
    throw ArgumentError.value(v, name, 'must be between $min and $max');
  }
}

/// A piece of text on the picture. Positions and sizes are fractions of the
/// finished image (bands included), so they do not depend on its resolution.
final class Caption {
  /// Creates a caption; throws [ArgumentError] on values out of range.
  Caption({
    required this.id,
    this.text = '',
    this.x = 0.5,
    this.y = 0.5,
    this.width = 0.9,
    this.height = 0.2,
    this.fontFamily = 'sans-serif',
    this.fontSize = 0.1,
    this.color = 0xFFFFFFFF,
    this.outlineColor = 0xFF000000,
    this.outlineWidth = 0.08,
    this.align = CaptionAlign.center,
    this.uppercase = false,
  }) {
    if (id.isEmpty) throw ArgumentError('id must not be empty');
    if (fontFamily.isEmpty) throw ArgumentError('fontFamily must not be empty');
    _requireRange(x, 0, 1, 'x');
    _requireRange(y, 0, 1, 'y');
    _requireRange(width, 0.01, 1, 'width');
    _requireRange(height, 0.01, 1, 'height');
    _requireRange(fontSize, 0.005, 1, 'fontSize');
    _requireRange(outlineWidth, 0, 0.5, 'outlineWidth');
  }

  /// Reads a caption written by [toJson].
  factory Caption.fromJson(Object? json) {
    final m = asMap(json, 'caption');
    return guard(() => Caption(
          id: readString(m, 'id'),
          text: readString(m, 'text', ''),
          x: readNumber(m, 'x', 0.5),
          y: readNumber(m, 'y', 0.5),
          width: readNumber(m, 'width', 0.9),
          height: readNumber(m, 'height', 0.2),
          fontFamily: readString(m, 'fontFamily', 'sans-serif'),
          fontSize: readNumber(m, 'fontSize', 0.1),
          color: readColor(m, 'color', 0xFFFFFFFF),
          outlineColor: readColor(m, 'outlineColor', 0xFF000000),
          outlineWidth: readNumber(m, 'outlineWidth', 0.08),
          align: readEnum(m, 'align', CaptionAlign.values, CaptionAlign.center),
          uppercase: readBool(m, 'uppercase', false),
        ));
  }

  /// Identifier, unique within a project.
  final String id;

  /// Text as typed; may contain line breaks.
  final String text;

  /// Horizontal center, 0 to 1.
  final double x;

  /// Vertical center, 0 to 1.
  final double y;

  /// Width of the text box as a fraction of the image width.
  final double width;

  /// Height of the text box as a fraction of the image height.
  final double height;

  /// Font family name, resolved by the app.
  final String fontFamily;

  /// Largest font size as a fraction of the image width.
  final double fontSize;

  /// ARGB text color.
  final int color;

  /// ARGB outline color.
  final int outlineColor;

  /// Outline thickness as a fraction of the font size.
  final double outlineWidth;

  /// Line alignment.
  final CaptionAlign align;

  /// Whether to draw in capital letters.
  final bool uppercase;

  /// The text as it should be drawn.
  String get displayText => uppercase ? text.toUpperCase() : text;

  /// A copy with some fields replaced.
  Caption copyWith({
    String? id,
    String? text,
    double? x,
    double? y,
    double? width,
    double? height,
    String? fontFamily,
    double? fontSize,
    int? color,
    int? outlineColor,
    double? outlineWidth,
    CaptionAlign? align,
    bool? uppercase,
  }) =>
      Caption(
        id: id ?? this.id,
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        width: width ?? this.width,
        height: height ?? this.height,
        fontFamily: fontFamily ?? this.fontFamily,
        fontSize: fontSize ?? this.fontSize,
        color: color ?? this.color,
        outlineColor: outlineColor ?? this.outlineColor,
        outlineWidth: outlineWidth ?? this.outlineWidth,
        align: align ?? this.align,
        uppercase: uppercase ?? this.uppercase,
      );

  /// JSON form.
  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'color': color,
        'outlineColor': outlineColor,
        'outlineWidth': outlineWidth,
        'align': align.name,
        'uppercase': uppercase,
      };

  @override
  bool operator ==(Object other) =>
      other is Caption && jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// The picture shown in one split cell.
final class Panel {
  /// Creates a panel; [image] is a name the app understands.
  Panel(
      {this.image = '', this.focusX = 0.5, this.focusY = 0.5, this.zoom = 1}) {
    _requireRange(focusX, 0, 1, 'focusX');
    _requireRange(focusY, 0, 1, 'focusY');
    _requireRange(zoom, 1, 20, 'zoom');
  }

  /// Reads a panel written by [toJson].
  factory Panel.fromJson(Object? json) {
    final m = asMap(json, 'panel');
    return guard(() => Panel(
          image: readString(m, 'image', ''),
          focusX: readNumber(m, 'focusX', 0.5),
          focusY: readNumber(m, 'focusY', 0.5),
          zoom: readNumber(m, 'zoom', 1),
        ));
  }

  /// Reference to the picture; may be empty.
  final String image;

  /// Which part stays visible when cropping: 0 left, 1 right.
  final double focusX;

  /// Which part stays visible when cropping: 0 top, 1 bottom.
  final double focusY;

  /// Extra magnification, at least 1.
  final double zoom;

  /// A copy with some fields replaced.
  Panel copyWith(
          {String? image, double? focusX, double? focusY, double? zoom}) =>
      Panel(
        image: image ?? this.image,
        focusX: focusX ?? this.focusX,
        focusY: focusY ?? this.focusY,
        zoom: zoom ?? this.zoom,
      );

  /// JSON form.
  Map<String, Object?> toJson() =>
      {'image': image, 'focusX': focusX, 'focusY': focusY, 'zoom': zoom};

  @override
  bool operator ==(Object other) =>
      other is Panel &&
      other.image == image &&
      other.focusX == focusX &&
      other.focusY == focusY &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(image, focusX, focusY, zoom);
}

/// Everything needed to draw one meme.
final class MemeProject {
  /// Creates a project with one to four panels.
  MemeProject({
    this.aspect = CanvasAspect.original,
    Iterable<Panel>? panels,
    this.layout = SplitLayout.columns,
    this.gap = 0,
    this.topBand = 0,
    this.bottomBand = 0,
    this.bandColor = 0xFFFFFFFF,
    Iterable<Caption> captions = const [],
  })  : panels = List.unmodifiable(panels ?? [Panel()]),
        captions = List.unmodifiable(captions) {
    if (this.panels.isEmpty || this.panels.length > 4) {
      throw ArgumentError('a project has 1 to 4 panels');
    }
    if (layout == SplitLayout.grid && this.panels.length != 4) {
      throw ArgumentError('the grid layout needs 4 panels');
    }
    _requireRange(gap, 0, 0.1, 'gap');
    _requireRange(topBand, 0, 1, 'topBand');
    _requireRange(bottomBand, 0, 1, 'bottomBand');
    if ({for (final c in this.captions) c.id}.length != this.captions.length) {
      throw ArgumentError('duplicate caption id');
    }
  }

  /// Reads a project written by [toJson]; unknown fields are ignored.
  factory MemeProject.fromJson(Object? json) {
    final m = asMap(json, 'project');
    if (m['version'] != 1) {
      throw FormatException('unsupported version: ${m['version']}');
    }
    final panels = m['panels'] == null
        ? null
        : [for (final p in readList(m, 'panels')) Panel.fromJson(p)];
    final captions = [
      for (final c in readList(m, 'captions')) Caption.fromJson(c),
    ];
    return guard(() => MemeProject(
          aspect:
              readEnum(m, 'aspect', CanvasAspect.values, CanvasAspect.original),
          panels: panels,
          layout:
              readEnum(m, 'layout', SplitLayout.values, SplitLayout.columns),
          gap: readNumber(m, 'gap', 0),
          topBand: readNumber(m, 'topBand', 0),
          bottomBand: readNumber(m, 'bottomBand', 0),
          bandColor: readColor(m, 'bandColor', 0xFFFFFFFF),
          captions: captions,
        ));
  }

  /// Parses the text of a `meme.json` file.
  factory MemeProject.decode(String source) =>
      MemeProject.fromJson(jsonDecode(source));

  /// Conventional file name of a saved project.
  static const fileName = 'meme.json';

  /// Shape of the picture area.
  final CanvasAspect aspect;

  /// One panel, or two to four when split.
  final List<Panel> panels;

  /// Arrangement of the panels.
  final SplitLayout layout;

  /// Space between panels as a fraction of the picture width.
  final double gap;

  /// Height of the band above, as a fraction of the picture height.
  final double topBand;

  /// Height of the band below, as a fraction of the picture height.
  final double bottomBand;

  /// ARGB color of the bands and gaps.
  final int bandColor;

  /// Captions from back to front.
  final List<Caption> captions;

  /// The caption with [id], or null.
  Caption? caption(String id) {
    for (final c in captions) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// A copy with some fields replaced.
  MemeProject copyWith({
    CanvasAspect? aspect,
    Iterable<Panel>? panels,
    SplitLayout? layout,
    double? gap,
    double? topBand,
    double? bottomBand,
    int? bandColor,
    Iterable<Caption>? captions,
  }) =>
      MemeProject(
        aspect: aspect ?? this.aspect,
        panels: panels ?? this.panels,
        layout: layout ?? this.layout,
        gap: gap ?? this.gap,
        topBand: topBand ?? this.topBand,
        bottomBand: bottomBand ?? this.bottomBand,
        bandColor: bandColor ?? this.bandColor,
        captions: captions ?? this.captions,
      );

  /// JSON form with `version: 1`.
  Map<String, Object?> toJson() => {
        'version': 1,
        'aspect': aspect.name,
        'panels': [for (final p in panels) p.toJson()],
        'layout': layout.name,
        'gap': gap,
        'topBand': topBand,
        'bottomBand': bottomBand,
        'bandColor': bandColor,
        'captions': [for (final c in captions) c.toJson()],
      };

  /// The text of a `meme.json` file.
  String encode() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) =>
      other is MemeProject && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}
