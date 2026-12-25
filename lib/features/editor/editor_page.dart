import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/l10n.dart';
import '../../data/media.dart';
import 'canvas_view.dart';
import 'controller.dart';
import 'done_page.dart';
import 'tools.dart';

enum _Tab { text, photo, layout }

class EditorPage extends ConsumerStatefulWidget {
  const EditorPage(this.id, {super.key});

  final String id;

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  var _tab = _Tab.text;
  var _busy = false;
  var _leaving = false;

  EditorController get _controller =>
      ref.read(editorProvider(widget.id).notifier);

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick(int index) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _controller.pickImage(index);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      _message(context.tr('Could not open that picture.', '사진을 열지 못했습니다.'));
    }
  }

  void _addText() {
    _controller.addCaption(newCaption(ref.read(editorProvider(widget.id))));
    setState(() => _tab = _Tab.text);
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _controller.close();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_busy || _leaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      final png = await _controller.render();
      final name = 'meme_${DateTime.now().millisecondsSinceEpoch}';
      final saved = await ref.read(mediaProvider).saveToGallery(png, name);
      if (!mounted) return;
      final home = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => DonePage(png: png, name: name, saved: saved),
        ),
      );
      if (home == true) await _leave();
    } on Exception {
      if (mounted) {
        _message(context.tr('Could not make the picture.', '이미지를 만들지 못했습니다.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A drag changes only the project, which the picture and the tools watch
    // themselves; the page around them stays as it is.
    ref.watch(
      editorProvider(widget.id).select(
        (s) => (s.loading, s.failed, s.saveFailed, s.canUndo, s.canRedo),
      ),
    );
    final state = ref.read(editorProvider(widget.id));
    final ready = !state.loading && !state.failed;
    return PopScope(
      canPop: !ready,
      onPopInvokedWithResult: (didPop, _) {
        // Leaving mid-save would pop the finished page instead of the editor.
        if (!didPop && !_busy) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Edit', '편집')),
          actions: [
            IconButton(
              tooltip: context.tr('Undo', '실행 취소'),
              icon: const Icon(Icons.undo),
              onPressed: state.canUndo ? _controller.undo : null,
            ),
            IconButton(
              tooltip: context.tr('Redo', '다시 실행'),
              icon: const Icon(Icons.redo),
              onPressed: state.canRedo ? _controller.redo : null,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: _busy
                ? const LinearProgressIndicator(minHeight: 2)
                : const SizedBox(height: 2),
          ),
        ),
        body: SafeArea(child: _body(context, state)),
        bottomNavigationBar: ActionDock(
          action: ActionDot(
            icon: Icons.save_alt,
            tooltip: context.tr('Save', '저장'),
            onPressed: ready && !_busy ? _save : null,
          ),
          title: context.tr('Save', '저장'),
          caption: 'PNG',
          onTap: ready && !_busy ? _save : null,
          trailing: IconButton(
            tooltip: context.tr('Add text', '글 추가'),
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: ready ? _addText : null,
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, EditorState state) {
    if (state.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.failed) {
      return Center(
        child: Text(
          context.tr('This work could not be opened.', '이 작업을 열 수 없습니다.'),
        ),
      );
    }
    final canvas = Padding(
      padding: const EdgeInsets.all(8),
      child: CanvasView(
        id: widget.id,
        onCaptionTap: () => setState(() => _tab = _Tab.text),
        onPanelTap: (index) {
          _controller.selectPanel(index);
          setState(() => _tab = _Tab.photo);
          final panel = ref
              .read(editorProvider(widget.id))
              .project
              .panels[index];
          final images = ref.read(editorProvider(widget.id)).images;
          if (!images.containsKey(panel.image)) _pick(index);
        },
      ),
    );
    final tools = Column(
      children: [
        if (state.saveFailed)
          Text(
            context.tr(
              'Changes are not being saved. Check free space.',
              '변경 내용이 저장되지 않습니다. 저장 공간을 확인하세요.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: SlGap.m,
            vertical: SlGap.xs,
          ),
          child: Row(
            spacing: SlGap.s,
            children: [
              for (final (tab, label) in [
                (_Tab.text, context.tr('Text', '문구')),
                (_Tab.photo, context.tr('Photo', '사진')),
                (_Tab.layout, context.tr('Layout', '레이아웃')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _tab == tab,
                  onSelected: (_) => setState(() => _tab = tab),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(_tab),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: switch (_tab) {
              _Tab.text => TextTools(widget.id),
              _Tab.photo => PhotoTools(widget.id, onPick: _pick),
              _Tab.layout => LayoutTools(widget.id),
            },
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth > box.maxHeight && box.maxWidth >= 600) {
          return Row(
            children: [
              Expanded(child: canvas),
              SizedBox(width: math.min(360, box.maxWidth / 2), child: tools),
            ],
          );
        }
        // The tools keep a usable height when the keyboard is up.
        final height = math.max(
          box.maxHeight * 0.45,
          math.min(220.0, box.maxHeight * 0.75),
        );
        return Column(
          children: [
            Expanded(child: canvas),
            SizedBox(height: height, child: tools),
          ],
        );
      },
    );
  }
}
