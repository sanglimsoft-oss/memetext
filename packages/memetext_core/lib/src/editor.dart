import 'model.dart';

/// A change to a project. Commands never modify their input.
sealed class EditCommand {
  /// Base constructor.
  const EditCommand();

  /// The project after the change; throws [ArgumentError] if not possible.
  MemeProject apply(MemeProject project);
}

Caption _require(MemeProject project, String id) =>
    project.caption(id) ?? (throw ArgumentError('unknown caption: $id'));

/// Adds a caption in front of the others.
final class AddCaption extends EditCommand {
  /// Creates the command.
  const AddCaption(this.caption);

  /// The new caption.
  final Caption caption;

  @override
  MemeProject apply(MemeProject project) =>
      project.copyWith(captions: [...project.captions, caption]);
}

/// Replaces the caption with the same id (text, style, size).
final class UpdateCaption extends EditCommand {
  /// Creates the command.
  const UpdateCaption(this.caption);

  /// The new version.
  final Caption caption;

  @override
  MemeProject apply(MemeProject project) {
    _require(project, caption.id);
    return project.copyWith(captions: [
      for (final c in project.captions) c.id == caption.id ? caption : c,
    ]);
  }
}

/// Moves a caption; the position is clamped to the image.
final class MoveCaption extends EditCommand {
  /// Creates the command.
  const MoveCaption(this.id, this.x, this.y);

  /// Caption id.
  final String id;

  /// New horizontal center.
  final double x;

  /// New vertical center.
  final double y;

  @override
  MemeProject apply(MemeProject project) => UpdateCaption(_require(project, id)
          .copyWith(x: x.clamp(0.0, 1.0), y: y.clamp(0.0, 1.0)))
      .apply(project);
}

/// Removes a caption.
final class RemoveCaption extends EditCommand {
  /// Creates the command.
  const RemoveCaption(this.id);

  /// Caption id.
  final String id;

  @override
  MemeProject apply(MemeProject project) {
    _require(project, id);
    return project.copyWith(
        captions: project.captions.where((c) => c.id != id));
  }
}

/// Moves a caption to another place in the drawing order.
final class ReorderCaption extends EditCommand {
  /// Creates the command.
  const ReorderCaption(this.id, this.index);

  /// Caption id.
  final String id;

  /// New position, 0 being the back.
  final int index;

  @override
  MemeProject apply(MemeProject project) {
    final caption = _require(project, id);
    final list = project.captions.where((c) => c.id != id).toList();
    list.insert(index.clamp(0, list.length), caption);
    return project.copyWith(captions: list);
  }
}

/// Changes the canvas shape.
final class SetAspect extends EditCommand {
  /// Creates the command.
  const SetAspect(this.aspect);

  /// New shape.
  final CanvasAspect aspect;

  @override
  MemeProject apply(MemeProject project) => project.copyWith(aspect: aspect);
}

/// Changes the margin bands.
final class SetBands extends EditCommand {
  /// Creates the command; null values stay as they are.
  const SetBands({this.top, this.bottom, this.color});

  /// Top band height as a fraction of the picture height.
  final double? top;

  /// Bottom band height.
  final double? bottom;

  /// ARGB color.
  final int? color;

  @override
  MemeProject apply(MemeProject project) =>
      project.copyWith(topBand: top, bottomBand: bottom, bandColor: color);
}

/// Changes the number and arrangement of panels, keeping the existing ones.
final class SetSplit extends EditCommand {
  /// Creates the command.
  const SetSplit(this.count, {this.layout = SplitLayout.columns, this.gap});

  /// 1 to 4.
  final int count;

  /// Arrangement.
  final SplitLayout layout;

  /// New gap, or null to keep it.
  final double? gap;

  @override
  MemeProject apply(MemeProject project) {
    if (count < 1 || count > 4) {
      throw ArgumentError.value(count, 'count', 'must be 1 to 4');
    }
    return project.copyWith(
      panels: [
        for (var i = 0; i < count; i++)
          i < project.panels.length ? project.panels[i] : Panel(),
      ],
      layout: layout,
      gap: gap,
    );
  }
}

/// Changes the picture or cropping of one panel.
final class SetPanel extends EditCommand {
  /// Creates the command.
  const SetPanel(this.index, this.panel);

  /// Panel number from 0.
  final int index;

  /// New settings.
  final Panel panel;

  @override
  MemeProject apply(MemeProject project) {
    RangeError.checkValidIndex(index, project.panels, 'index');
    final panels = [...project.panels];
    panels[index] = panel;
    return project.copyWith(panels: panels);
  }
}

/// Holds the current project with undo and redo.
final class MemeEditor {
  /// Starts editing [initial]; at most [limit] undo steps are kept.
  MemeEditor([MemeProject? initial, this.limit = 100])
      : _current = initial ?? MemeProject() {
    if (limit < 1) throw ArgumentError.value(limit, 'limit', 'must be >= 1');
  }

  /// Maximum number of undo steps.
  final int limit;

  MemeProject _current;
  final _undo = <MemeProject>[];
  final _redo = <MemeProject>[];
  String? _mergeKey;

  /// The current project.
  MemeProject get project => _current;

  /// Whether [undo] would change anything.
  bool get canUndo => _undo.isNotEmpty;

  /// Whether [redo] would change anything.
  bool get canRedo => _redo.isNotEmpty;

  /// Applies [command]. Consecutive calls with the same non-null [mergeKey]
  /// (a drag, a slider, a typing burst) become a single undo step.
  void execute(EditCommand command, {String? mergeKey}) {
    final next = command.apply(_current);
    if (next == _current) return;
    final merge = mergeKey != null && mergeKey == _mergeKey;
    if (!merge) {
      _undo.add(_current);
      if (_undo.length > limit) _undo.removeAt(0);
    }
    _current = next;
    _redo.clear();
    _mergeKey = mergeKey;
    if (merge && _undo.last == next) {
      _undo.removeLast();
      _mergeKey = null;
    }
  }

  /// Ends the current merge group.
  void endMerge() => _mergeKey = null;

  /// Reverts the last step.
  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_current);
    _current = _undo.removeLast();
    _mergeKey = null;
  }

  /// Applies the last reverted step again.
  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_current);
    _current = _redo.removeLast();
    _mergeKey = null;
  }
}
