import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memetext_core/memetext_core.dart';

import '../../data/media.dart';
import '../../data/project_store.dart';
import 'painter.dart';

class EditorState {
  const EditorState({
    required this.project,
    this.images = const {},
    this.captionId,
    this.panel = 0,
    this.canUndo = false,
    this.canRedo = false,
    this.loading = true,
    this.failed = false,
    this.saveFailed = false,
  });

  final MemeProject project;
  final Map<String, ui.Image> images;

  /// Selected caption, if any.
  final String? captionId;

  /// Selected panel.
  final int panel;
  final bool canUndo;
  final bool canRedo;
  final bool loading;
  final bool failed;
  final bool saveFailed;

  Caption? get caption =>
      captionId == null ? null : project.caption(captionId!);
}

class EditorController extends Notifier<EditorState> {
  EditorController(this.id);

  final String id;

  late final ProjectStore _store;
  MemeEditor _editor = MemeEditor();
  final _images = <String, ui.Image>{};
  String? _captionId;
  int _panel = 0;
  bool _loading = true;
  bool _failed = false;
  bool _saveFailed = false;
  bool _dirty = false;
  Future<void> _saving = Future.value();

  @override
  EditorState build() {
    _store = ref.read(projectStoreProvider);
    ref.onDispose(() {
      for (final image in _images.values) {
        image.dispose();
      }
      _images.clear();
    });
    _load();
    return EditorState(project: _editor.project);
  }

  Future<void> _load() async {
    try {
      final project = await _store.read(id);
      for (final panel in project.panels) {
        if (panel.image.isEmpty) continue;
        try {
          final image = await decodeImage(
            await _store.readImage(id, panel.image),
          );
          if (!ref.mounted) return image.dispose();
          _images[panel.image] = image;
        } on Exception {
          // A missing picture leaves an empty panel the user can refill.
        }
      }
      _editor = MemeEditor(project);
    } on Exception {
      _failed = true;
    }
    if (!ref.mounted) return;
    _loading = false;
    _emit();
  }

  void _emit() {
    final project = _editor.project;
    if (_captionId != null && project.caption(_captionId!) == null) {
      _captionId = null;
    }
    if (_panel >= project.panels.length) _panel = 0;
    state = EditorState(
      project: project,
      images: Map.of(_images),
      captionId: _captionId,
      panel: _panel,
      canUndo: _editor.canUndo,
      canRedo: _editor.canRedo,
      loading: _loading,
      failed: _failed,
      saveFailed: _saveFailed,
    );
  }

  /// Writes the project after the writes already queued.
  void _persist() {
    if (_dirty) return;
    _dirty = true;
    _saving = _saving.then((_) async {
      _dirty = false;
      var failed = false;
      try {
        await _store.write(id, _editor.project);
      } on Exception {
        failed = true;
      }
      if (ref.mounted && failed != _saveFailed) {
        _saveFailed = failed;
        _emit();
      }
    });
  }

  void execute(EditCommand command, {String? mergeKey}) {
    final before = _editor.project;
    _editor.execute(command, mergeKey: mergeKey);
    if (identical(before, _editor.project)) return;
    _persist();
    _emit();
  }

  void endMerge() => _editor.endMerge();

  void undo() {
    _editor.undo();
    _persist();
    _emit();
  }

  void redo() {
    _editor.redo();
    _persist();
    _emit();
  }

  void selectCaption(String? captionId) {
    _captionId = captionId;
    _editor.endMerge();
    _emit();
  }

  void selectPanel(int index) {
    _panel = index;
    _emit();
  }

  void addCaption(Caption caption) {
    _captionId = caption.id;
    execute(AddCaption(caption));
  }

  /// Puts a picked picture into the selected panel. Returns false when the file
  /// could not be read; cancelling is not a failure.
  Future<bool> pickImage(int index) async {
    try {
      final bytes = await ref.read(mediaProvider).pickImage();
      if (bytes == null) return true;
      final image = await decodeImage(bytes);
      final name = await _store.addImage(id, bytes);
      if (!ref.mounted || index >= _editor.project.panels.length) {
        image.dispose();
        return true;
      }
      _images[name] = image;
      _panel = index;
      execute(SetPanel(index, Panel(image: name)));
      return true;
    } on Exception {
      return false;
    }
  }

  Future<Uint8List> render() => renderPng(_editor.project, _images);

  /// Saves, drops unused pictures and refreshes the thumbnail.
  Future<void> close() async {
    if (_loading || _failed) return;
    final project = _editor.project;
    final store = _store;
    await _saving;
    // Recorded now, so the pictures are still alive.
    final thumbnail = renderPng(project, _images, maxSide: 360);
    try {
      await store.prune(id, project);
      await store.writeThumbnail(id, await thumbnail);
    } on Exception {
      // The list shows a placeholder instead.
    }
  }
}

final editorProvider = NotifierProvider.autoDispose
    .family<EditorController, EditorState, String>(EditorController.new);
