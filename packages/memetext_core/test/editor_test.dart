import 'package:memetext_core/memetext_core.dart';
import 'package:test/test.dart';

void main() {
  MemeProject base() =>
      MemeProject(captions: [Caption(id: 'a'), Caption(id: 'b')]);
  String order(MemeProject p) => p.captions.map((c) => c.id).join();

  test('caption commands with undo and redo', () {
    final editor = MemeEditor(base())
      ..execute(AddCaption(Caption(id: 'c')))
      ..execute(const ReorderCaption('c', 0))
      ..execute(const RemoveCaption('a'))
      ..execute(UpdateCaption(Caption(id: 'b', text: 'hi')));
    expect(order(editor.project), 'cb');
    expect(editor.project.caption('b')!.text, 'hi');
    for (var i = 0; i < 4; i++) {
      editor.undo();
    }
    expect(editor.project, base());
    expect(editor.canUndo, isFalse);
    editor.redo();
    expect(order(editor.project), 'abc');
  });

  test('a drag is one step and positions are clamped', () {
    final editor = MemeEditor(base())
      ..execute(const MoveCaption('a', 0.2, 0.2), mergeKey: 'drag')
      ..execute(const MoveCaption('a', 1.5, -1), mergeKey: 'drag');
    final moved = editor.project.caption('a')!;
    expect((moved.x, moved.y), (1, 0));
    editor.undo();
    expect(editor.project, base());
    expect(editor.canUndo, isFalse);
  });

  test('split, panels, bands and aspect', () {
    final editor = MemeEditor()
      ..execute(SetPanel(0, Panel(image: 'first')))
      ..execute(const SetSplit(4, layout: SplitLayout.grid, gap: 0.02))
      ..execute(const SetBands(top: 0.2))
      ..execute(const SetAspect(CanvasAspect.square));
    final p = editor.project;
    expect(p.panels.length, 4);
    expect(p.panels.first.image, 'first');
    expect((p.gap, p.topBand, p.bottomBand), (0.02, 0.2, 0));
    expect(p.aspect, CanvasAspect.square);
    editor.execute(const SetSplit(2));
    expect(editor.project.panels.map((x) => x.image), ['first', '']);
  });

  test('no-op and invalid commands leave no step', () {
    final editor = MemeEditor(base())
      ..execute(const SetAspect(CanvasAspect.original));
    for (final command in <EditCommand>[
      const RemoveCaption('z'),
      AddCaption(Caption(id: 'a')),
      const SetSplit(5),
      const SetSplit(2, layout: SplitLayout.grid),
      const SetBands(top: 2),
      SetPanel(1, Panel()),
    ]) {
      expect(() => editor.execute(command), throwsArgumentError);
    }
    expect(editor.canUndo, isFalse);
  });
}
