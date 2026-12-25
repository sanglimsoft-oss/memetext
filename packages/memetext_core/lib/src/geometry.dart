/// A width and height in pixels.
final class PixelSize {
  /// Creates a size; both sides must be finite and positive.
  PixelSize(this.width, this.height) {
    if (!(width > 0 && height > 0 && width.isFinite && height.isFinite)) {
      throw ArgumentError('size must be finite and > 0: $width x $height');
    }
  }

  /// Width.
  final double width;

  /// Height.
  final double height;

  @override
  bool operator ==(Object other) =>
      other is PixelSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'PixelSize($width, $height)';
}

/// An immutable axis-aligned rectangle; the y axis points down.
final class Box {
  /// Creates a rectangle from its top-left corner and size.
  const Box(this.left, this.top, this.width, this.height);

  /// Left edge.
  final double left;

  /// Top edge.
  final double top;

  /// Width.
  final double width;

  /// Height.
  final double height;

  /// Right edge.
  double get right => left + width;

  /// Bottom edge.
  double get bottom => top + height;

  @override
  bool operator ==(Object other) =>
      other is Box &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() => 'Box($left, $top, $width, $height)';
}
