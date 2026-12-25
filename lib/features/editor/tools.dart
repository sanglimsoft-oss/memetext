import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memetext_core/memetext_core.dart';

import '../../core/fonts.dart';
import '../../core/l10n.dart';
import '../../data/project_store.dart';
import 'controller.dart';

const _colors = [
  0xFFFFFFFF,
  0xFF000000,
  0xFFFFD60A,
  0xFFE5383B,
  0xFF1D6FE8,
  0xFF2B9348,
  0xFF8A8A8A,
];

class _Slider extends StatelessWidget {
  const _Slider(
    this.label,
    this.value,
    this.min,
    this.max,
    this.onChanged,
    this.onEnd,
  );

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 92, child: Text(label)),
      Expanded(
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          semanticFormatterCallback: (v) =>
              '$label ${((v - min) / (max - min) * 100).round()}%',
          onChanged: onChanged,
          onChangeEnd: (_) => onEnd(),
        ),
      ),
    ],
  );
}

class _Swatches extends StatelessWidget {
  const _Swatches(this.label, this.selected, this.onPick);

  final String label;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(width: 92, child: Text(label)),
          for (final color in _colors)
            Semantics(
              selected: color == selected,
              button: true,
              label: '$label ${color.toRadixString(16).substring(2)}',
              child: InkResponse(
                onTap: () => onPick(color),
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Color(color),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: color == selected
                          ? scheme.tertiary
                          : scheme.outlineVariant,
                      width: color == selected ? 3 : 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Adding captions and styling the selected one.
class TextTools extends ConsumerWidget {
  const TextTools(this.id, {super.key});

  final String id;

  Caption _new(EditorState state, {double? y}) {
    final project = state.project;
    final total = 1 + project.topBand + project.bottomBand;
    // Text placed on a margin band sits inside it, in the contrasting color.
    final band = y == null
        ? 0.0
        : y < 0.5
        ? project.topBand / total
        : project.bottomBand / total;
    final onBand = band > 0.05;
    final lightBand = Color(project.bandColor).computeLuminance() > 0.5;
    return Caption(
      id: newId(),
      y: onBand ? (y! < 0.5 ? band / 2 : 1 - band / 2) : y ?? 0.5,
      height: onBand ? math.min(band, 1) : 0.2,
      fontFamily: captionFonts.first.family,
      fontSize: 0.11,
      color: onBand && lightBand ? 0xFF000000 : 0xFFFFFFFF,
      outlineWidth: onBand ? 0 : 0.08,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editorProvider(id));
    final controller = ref.read(editorProvider(id).notifier);
    final caption = state.caption;

    void update(Caption next, [String? key]) => controller.execute(
      UpdateCaption(next),
      mergeKey: key == null ? null : '$key${next.id}',
    );

    Widget add(String label, double? y) => OutlinedButton.icon(
      onPressed: () => controller.addCaption(_new(state, y: y)),
      icon: const Icon(Icons.add, size: 18),
      label: Text(label),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            add(context.tr('Top', '위 문구'), 0.12),
            add(context.tr('Bottom', '아래 문구'), 0.88),
            add(context.tr('Free', '자유 문구'), null),
          ],
        ),
        if (caption == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              context.tr(
                'Add text, or tap text on the picture to edit it.',
                '문구를 추가하거나, 그림 위 문구를 눌러 고치세요.',
              ),
            ),
          )
        else ...[
          const SizedBox(height: 8),
          _CaptionField(
            key: ValueKey(caption.id),
            text: caption.text,
            onChanged: (text) => update(caption.copyWith(text: text), 'text'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final font in captionFonts)
                ChoiceChip(
                  label: Text(
                    context.tr(font.en, font.ko),
                    style: TextStyle(fontFamily: font.family),
                  ),
                  selected: caption.fontFamily == font.family,
                  onSelected: (_) =>
                      update(caption.copyWith(fontFamily: font.family)),
                ),
            ],
          ),
          _Slider(
            context.tr('Size', '크기'),
            caption.fontSize,
            0.03,
            0.3,
            (v) => update(caption.copyWith(fontSize: v), 'size'),
            controller.endMerge,
          ),
          _Slider(
            context.tr('Box width', '상자 너비'),
            caption.width,
            0.2,
            1,
            (v) => update(caption.copyWith(width: v), 'width'),
            controller.endMerge,
          ),
          _Slider(
            context.tr('Box height', '상자 높이'),
            caption.height,
            0.05,
            1,
            (v) => update(caption.copyWith(height: v), 'height'),
            controller.endMerge,
          ),
          _Swatches(
            context.tr('Color', '글자색'),
            caption.color,
            (c) => update(caption.copyWith(color: c)),
          ),
          _Swatches(
            context.tr('Outline', '외곽선색'),
            caption.outlineColor,
            (c) => update(caption.copyWith(outlineColor: c)),
          ),
          _Slider(
            context.tr('Outline', '외곽선'),
            caption.outlineWidth,
            0,
            0.25,
            (v) => update(caption.copyWith(outlineWidth: v), 'outline'),
            controller.endMerge,
          ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (align, icon, label) in [
                (
                  CaptionAlign.left,
                  Icons.format_align_left,
                  context.tr('Align left', '왼쪽 정렬'),
                ),
                (
                  CaptionAlign.center,
                  Icons.format_align_center,
                  context.tr('Align center', '가운데 정렬'),
                ),
                (
                  CaptionAlign.right,
                  Icons.format_align_right,
                  context.tr('Align right', '오른쪽 정렬'),
                ),
              ])
                IconButton(
                  tooltip: label,
                  isSelected: caption.align == align,
                  icon: Icon(icon),
                  onPressed: () => update(caption.copyWith(align: align)),
                ),
              FilterChip(
                label: Text(context.tr('CAPS', '영문 대문자')),
                selected: caption.uppercase,
                onSelected: (v) => update(caption.copyWith(uppercase: v)),
              ),
              IconButton(
                tooltip: context.tr('Delete text', '문구 삭제'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => controller.execute(RemoveCaption(caption.id)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CaptionField extends StatefulWidget {
  const _CaptionField({super.key, required this.text, required this.onChanged});

  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_CaptionField> createState() => _CaptionFieldState();
}

class _CaptionFieldState extends State<_CaptionField> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(_CaptionField old) {
    super.didUpdateWidget(old);
    // Undo and redo change the text from outside.
    if (widget.text != _controller.text) _controller.text = widget.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    minLines: 1,
    maxLines: 3,
    decoration: InputDecoration(
      labelText: context.tr('Text', '문구'),
      border: const OutlineInputBorder(),
    ),
    onChanged: widget.onChanged,
  );
}

/// Crop shape and the picture in the selected panel.
class PhotoTools extends ConsumerWidget {
  const PhotoTools(this.id, {super.key, required this.onPick});

  final String id;
  final void Function(int index) onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editorProvider(id));
    final controller = ref.read(editorProvider(id).notifier);
    final index = state.panel;
    final panel = state.project.panels[index];
    final hasImage = state.images.containsKey(panel.image);

    void set(Panel next, String key) =>
        controller.execute(SetPanel(index, next), mergeKey: '$key$index');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr('Crop', '자르기')),
        Wrap(
          spacing: 8,
          children: [
            for (final (aspect, label) in [
              (CanvasAspect.original, context.tr('Original', '원본')),
              (CanvasAspect.square, '1:1'),
              (CanvasAspect.portrait, '4:5'),
              (CanvasAspect.wide, '16:9'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: state.project.aspect == aspect,
                onSelected: (_) => controller.execute(SetAspect(aspect)),
              ),
          ],
        ),
        if (state.project.panels.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < state.project.panels.length; i++)
                  ChoiceChip(
                    label: Text(context.tr('Panel ${i + 1}', '${i + 1}번 칸')),
                    selected: index == i,
                    onSelected: (_) => controller.selectPanel(i),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => onPick(index),
              icon: const Icon(Icons.photo_outlined),
              label: Text(
                hasImage
                    ? context.tr('Replace photo', '사진 바꾸기')
                    : context.tr('Add photo', '사진 넣기'),
              ),
            ),
            if (hasImage)
              TextButton(
                onPressed: () => controller.execute(SetPanel(index, Panel())),
                child: Text(context.tr('Remove photo', '사진 빼기')),
              ),
          ],
        ),
        if (hasImage) ...[
          _Slider(
            context.tr('Zoom', '확대'),
            panel.zoom,
            1,
            5,
            (v) => set(panel.copyWith(zoom: v), 'zoom'),
            controller.endMerge,
          ),
          _Slider(
            context.tr('Left–right', '좌우'),
            panel.focusX,
            0,
            1,
            (v) => set(panel.copyWith(focusX: v), 'fx'),
            controller.endMerge,
          ),
          _Slider(
            context.tr('Up–down', '상하'),
            panel.focusY,
            0,
            1,
            (v) => set(panel.copyWith(focusY: v), 'fy'),
            controller.endMerge,
          ),
        ],
      ],
    );
  }
}

/// Split arrangement, gap and margin bands.
class LayoutTools extends ConsumerWidget {
  const LayoutTools(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(editorProvider(id)).project;
    final controller = ref.read(editorProvider(id).notifier);

    void bands({double? top, double? bottom, String? key}) =>
        controller.execute(
          SetBands(top: top, bottom: bottom),
          mergeKey: key,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr('Panels', '칸 나누기')),
        Wrap(
          spacing: 8,
          children: [
            for (final preset in splitPresets)
              ChoiceChip(
                label: Text(context.tr(preset.en, preset.ko)),
                selected:
                    project.panels.length == preset.count &&
                    (preset.count == 1 || project.layout == preset.layout),
                onSelected: (_) => controller.execute(
                  SetSplit(
                    preset.count,
                    layout: preset.layout,
                    gap: project.panels.length == 1 && preset.count > 1
                        ? 0.015
                        : null,
                  ),
                ),
              ),
          ],
        ),
        if (project.panels.length > 1)
          _Slider(
            context.tr('Gap', '칸 간격'),
            project.gap,
            0,
            0.06,
            (v) => controller.execute(
              SetSplit(project.panels.length, layout: project.layout, gap: v),
              mergeKey: 'gap',
            ),
            controller.endMerge,
          ),
        _Slider(
          context.tr('Top band', '위 여백'),
          project.topBand,
          0,
          0.5,
          (v) => bands(top: v, key: 'top'),
          controller.endMerge,
        ),
        _Slider(
          context.tr('Bottom band', '아래 여백'),
          project.bottomBand,
          0,
          0.5,
          (v) => bands(bottom: v, key: 'bottom'),
          controller.endMerge,
        ),
        _Swatches(
          context.tr('Band color', '여백 색'),
          project.bandColor,
          (c) => controller.execute(SetBands(color: c)),
        ),
      ],
    );
  }
}

class SplitPreset {
  const SplitPreset(this.count, this.layout, this.en, this.ko);

  final int count;
  final SplitLayout layout;
  final String en;
  final String ko;
}

const splitPresets = [
  SplitPreset(1, SplitLayout.columns, 'Single', '한 칸'),
  SplitPreset(2, SplitLayout.columns, '2 side by side', '2칸 좌우'),
  SplitPreset(2, SplitLayout.rows, '2 stacked', '2칸 상하'),
  SplitPreset(3, SplitLayout.columns, '3 side by side', '3칸 좌우'),
  SplitPreset(3, SplitLayout.rows, '3 stacked', '3칸 상하'),
  SplitPreset(4, SplitLayout.grid, '4 grid', '4칸 격자'),
];
