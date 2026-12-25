import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memetext_core/memetext_core.dart';

import '../../core/l10n.dart';
import 'controller.dart';
import 'painter.dart';

/// The preview. Tap to select, drag text or photos, pinch to zoom a photo.
class CanvasView extends ConsumerStatefulWidget {
  const CanvasView({
    super.key,
    required this.id,
    required this.onCaptionTap,
    required this.onPanelTap,
  });

  final String id;
  final VoidCallback onCaptionTap;
  final void Function(int index) onPanelTap;

  @override
  ConsumerState<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends ConsumerState<CanvasView> {
  Caption? _caption;
  Panel? _panel;
  int _panelIndex = 0;
  Offset _start = Offset.zero;
  int _gesture = 0;

  EditorController get _controller =>
      ref.read(editorProvider(widget.id).notifier);

  Caption? _captionAt(MemeProject project, MemeLayout layout, Offset point) {
    for (final caption in project.captions.reversed) {
      if (toRect(layout.captionBox(caption)).contains(point)) return caption;
    }
    return null;
  }

  int? _panelAt(MemeLayout layout, Offset point) {
    for (var i = 0; i < layout.cells.length; i++) {
      if (toRect(layout.cells[i]).contains(point)) return i;
    }
    return null;
  }

  void _dragStart(
    EditorState state,
    MemeLayout layout,
    Offset point,
    int pointers,
  ) {
    _gesture++;
    _start = point;
    _caption = pointers > 1 ? null : _captionAt(state.project, layout, point);
    _panel = null;
    if (_caption != null) {
      _controller.selectCaption(_caption!.id);
      return;
    }
    final index = _panelAt(layout, point);
    if (index == null) return;
    _panelIndex = index;
    _panel = state.project.panels[index];
    _controller.selectPanel(index);
  }

  void _dragUpdate(
    EditorState state,
    MemeLayout layout,
    Offset point,
    double zoom,
  ) {
    final delta = point - _start;
    final caption = _caption;
    if (caption != null) {
      _controller.execute(
        MoveCaption(
          caption.id,
          caption.x + delta.dx / layout.size.width,
          caption.y + delta.dy / layout.size.height,
        ),
        mergeKey: 'drag$_gesture',
      );
      return;
    }
    final panel = _panel;
    final image = state.images[panel?.image];
    if (panel == null || image == null) return;
    final cell = layout.cells[_panelIndex];
    final zoomed = panel.copyWith(zoom: (panel.zoom * zoom).clamp(1.0, 20.0));
    final fit = coverFit(
      PixelSize(image.width.toDouble(), image.height.toDouble()),
      cell,
      zoomed,
    );
    double focus(double from, double moved, double spare) =>
        spare < 0.5 ? from : (from - moved / spare).clamp(0.0, 1.0);
    _controller.execute(
      SetPanel(
        _panelIndex,
        zoomed.copyWith(
          focusX: focus(
            panel.focusX,
            delta.dx,
            fit.destination.width - cell.width,
          ),
          focusY: focus(
            panel.focusY,
            delta.dy,
            fit.destination.height - cell.height,
          ),
        ),
      ),
      mergeKey: 'pan$_gesture',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider(widget.id));
    final layout = layoutFor(state.project, state.images);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / layout.size.width,
          constraints.maxHeight / layout.size.height,
        );
        if (!(scale > 0)) return const SizedBox.shrink();
        return Center(
          child: Semantics(
            label: context.tr('Meme preview', '밈 미리보기'),
            child: GestureDetector(
              key: const Key('canvas'),
              onTapUp: (details) {
                final point = details.localPosition / scale;
                final caption = _captionAt(state.project, layout, point);
                if (caption != null) {
                  _controller.selectCaption(caption.id);
                  widget.onCaptionTap();
                  return;
                }
                _controller.selectCaption(null);
                final index = _panelAt(layout, point);
                if (index != null) widget.onPanelTap(index);
              },
              onScaleStart: (d) => _dragStart(
                state,
                layout,
                d.localFocalPoint / scale,
                d.pointerCount,
              ),
              onScaleUpdate: (d) => _dragUpdate(
                ref.read(editorProvider(widget.id)),
                layout,
                d.localFocalPoint / scale,
                d.scale,
              ),
              onScaleEnd: (_) => _controller.endMerge(),
              child: CustomPaint(
                size: Size(
                  layout.size.width * scale,
                  layout.size.height * scale,
                ),
                painter: _Preview(
                  state,
                  layout,
                  scale,
                  Theme.of(context).colorScheme.tertiary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Preview extends CustomPainter {
  _Preview(this.state, this.layout, this.scale, this.accent);

  final EditorState state;
  final MemeLayout layout;
  final double scale;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    paintMeme(canvas, state.project, state.images, layout);
    canvas.restore();

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = accent;
    Rect scaled(Box b) => Rect.fromLTWH(
      b.left * scale,
      b.top * scale,
      b.width * scale,
      b.height * scale,
    );
    // Empty captions draw no text but still take taps, so show where they are.
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..color = accent.withValues(alpha: 0.5);
    for (final empty in state.project.captions) {
      if (empty.text.trim().isEmpty) {
        canvas.drawRect(scaled(layout.captionBox(empty)), faint);
      }
    }
    final caption = state.caption;
    if (caption != null) {
      canvas.drawRect(scaled(layout.captionBox(caption)), outline);
    } else if (layout.cells.length > 1) {
      canvas.drawRect(scaled(layout.cells[state.panel]).deflate(1), outline);
    }
    // Marks empty panels as places to tap.
    final plus = Paint()
      ..strokeWidth = 2
      ..color = Colors.white70;
    for (var i = 0; i < layout.cells.length; i++) {
      if (state.images[state.project.panels[i].image] != null) continue;
      final c = scaled(layout.cells[i]).center;
      canvas.drawLine(c.translate(-10, 0), c.translate(10, 0), plus);
      canvas.drawLine(c.translate(0, -10), c.translate(0, 10), plus);
    }
  }

  @override
  bool shouldRepaint(_Preview old) =>
      old.state != state || old.scale != scale || old.accent != accent;
}
